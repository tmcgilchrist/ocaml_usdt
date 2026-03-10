#!/usr/sbin/dtrace -s

/*
 * ocaml_gc_simple.d - Simple OCaml GC Monitor
 *
 * This script prints a message for each GC cycle showing the type,
 * duration, and key statistics. Similar to the BCC ugc tool.
 *
 * Usage:
 *   sudo dtrace -s ocaml_gc_simple.d -c './your_ocaml_program'
 *   sudo dtrace -s ocaml_gc_simple.d -p <pid>
 *
 * Example output:
 *   TIME(ms)    DOMAIN  TYPE      DURATION(ms)  PROMOTED(KB)  ALLOCATED(KB)
 *   1234.567    0       Minor     0.123         128           256
 *   2345.678    0       Major     45.678        -             -
 */

#pragma D option quiet
#pragma D option switchrate=10hz

dtrace:::BEGIN
{
    printf("%-12s %-7s %-10s %-13s %-13s %-13s\n",
           "TIME(ms)", "DOMAIN", "TYPE", "DURATION(ms)", "PROMOTED(KB)", "ALLOCATED(KB)");
    start_time = timestamp;
}

/* Track Minor GC start */
ocaml$target:::gc__minor__begin
{
    self->minor_start[arg0] = timestamp;
}

/* Track Minor GC end and print stats */
ocaml$target:::gc__minor__end
/self->minor_start[arg0]/
{
    this->domain_id = arg0;
    this->promoted_words = arg1;
    this->allocated_words = arg2;

    this->duration_ns = timestamp - self->minor_start[this->domain_id];
    this->duration_ms = this->duration_ns / 1000000;

    this->time_ms = (timestamp - start_time) / 1000000;

    /* Convert words to KB (word = 8 bytes on 64-bit) */
    this->promoted_kb = (this->promoted_words * 8) / 1024;
    this->allocated_kb = (this->allocated_words * 8) / 1024;

    printf("%-12d %-7d %-10s %-13d %-13d %-13d\n",
           this->time_ms,
           this->domain_id,
           "Minor",
           this->duration_ms,
           this->promoted_kb,
           this->allocated_kb);

    self->minor_start[this->domain_id] = 0;
}

/* Track Major GC start */
ocaml$target:::gc__major__begin
{
    self->major_start[arg0] = timestamp;
}

/* Track Major GC end and print stats */
ocaml$target:::gc__major__end
/self->major_start[arg0]/
{
    this->domain_id = arg0;
    this->duration_ns = timestamp - self->major_start[this->domain_id];
    this->duration_ms = this->duration_ns / 1000000;
    this->time_ms = (timestamp - start_time) / 1000000;

    printf("%-12d %-7d %-10s %-13d %-13s %-13s\n",
           this->time_ms,
           this->domain_id,
           "Major",
           this->duration_ms,
           "-",
           "-");

    self->major_start[this->domain_id] = 0;
}

/* Track Major GC slice */
ocaml$target:::gc__major__slice__end
{
    this->domain_id = arg0;
    this->marked_words = arg1;
    this->marked_kb = (this->marked_words * 8) / 1024;

    printf("%-12d %-7d %-10s %-13s %-13d %-13s\n",
           (timestamp - start_time) / 1000000,
           this->domain_id,
           "MajorSlice",
           "-",
           this->marked_kb,
           "-");
}

/* Track compaction events */
ocaml$target:::gc__compact__begin
{
    self->compact_start[arg0] = timestamp;
}

ocaml$target:::gc__compact__end
/self->compact_start[arg0]/
{
    this->domain_id = arg0;
    this->duration_ns = timestamp - self->compact_start[this->domain_id];
    this->duration_ms = this->duration_ns / 1000000;
    this->time_ms = (timestamp - start_time) / 1000000;

    printf("%-12d %-7d %-10s %-13d %-13s %-13s\n",
           this->time_ms,
           this->domain_id,
           "Compact",
           this->duration_ms,
           "-",
           "-");

    self->compact_start[this->domain_id] = 0;
}
