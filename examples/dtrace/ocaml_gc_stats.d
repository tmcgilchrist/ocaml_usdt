#!/usr/sbin/dtrace -s

/*
 * ocaml_gc_stats.d - OCaml GC Statistics Monitor using USDT probes
 *
 * This DTrace script replicates the functionality of `olly gc-stats`
 * using USDT probes instead of the runtime_events ring buffer.
 *
 * Usage:
 *   sudo dtrace -s ocaml_gc_stats.d -c './your_ocaml_program'
 *   sudo dtrace -s ocaml_gc_stats.d -p <pid>
 *
 * The script tracks:
 * - GC latency (minor and major GC cycles)
 * - Per-domain GC time and CPU time
 * - GC overhead percentage
 * - Minor/Major GC counters (promoted bytes, allocated bytes, heap stats)
 *
 * Based on the same runtime events as runtime_events_tools/olly gc-stats
 */

#pragma D option quiet
#pragma D option switchrate=10hz

/* Global variables for timing */
dtrace:::BEGIN
{
    printf("Tracing OCaml GC activity... Hit Ctrl-C to end.\n");
    start_time = timestamp;
}

/* Per-domain tracking */
self int gc_start[int];        /* GC start timestamp per domain */
self int major_start[int];     /* Major GC start timestamp */
self int minor_start[int];     /* Minor GC start timestamp */

/* Aggregations for statistics */
@gc_count = count();
@minor_gc_count = count();
@major_gc_count = count();

/* Track domain spawn/terminate for CPU time calculation */
ocaml$target:::domain__spawn
{
    domain_spawn_time[arg0] = timestamp;
}

ocaml$target:::domain__terminate
{
    this->elapsed = timestamp - domain_spawn_time[arg0];
    @domain_cpu_time[arg0] = sum(this->elapsed);
}

/* Track runtime start/stop for wall time */
ocaml$target:::runtime__begin
{
    runtime_start = timestamp;
}

ocaml$target:::runtime__end
{
    runtime_end = timestamp;
}

/*
 * Minor GC tracking - measures latency and counts events
 */
ocaml$target:::gc__minor__begin
{
    self->minor_start[arg0] = timestamp;
    @minor_gc_count = count();
}

ocaml$target:::gc__minor__end
/self->minor_start[arg0]/
{
    this->domain_id = arg0;
    this->promoted_words = arg1;
    this->allocated_words = arg2;
    this->latency_ns = timestamp - self->minor_start[this->domain_id];

    /* Record latency in nanoseconds */
    @minor_gc_latency = quantize(this->latency_ns);
    @gc_latency_all = quantize(this->latency_ns);

    /* Track GC time per domain */
    @domain_gc_time[this->domain_id] = sum(this->latency_ns);

    /* Track promoted and allocated words */
    @total_promoted_words = sum(this->promoted_words);
    @total_allocated_words = sum(this->allocated_words);

    self->minor_start[this->domain_id] = 0;
}

/*
 * Major GC tracking - measures latency of major GC cycles
 */
ocaml$target:::gc__major__begin
{
    self->major_start[arg0] = timestamp;
    @major_gc_count = count();
}

ocaml$target:::gc__major__end
/self->major_start[arg0]/
{
    this->domain_id = arg0;
    this->latency_ns = timestamp - self->major_start[this->domain_id];

    /* Record latency */
    @major_gc_latency = quantize(this->latency_ns);
    @gc_latency_all = quantize(this->latency_ns);

    /* Track GC time per domain */
    @domain_gc_time[this->domain_id] = sum(this->latency_ns);

    self->major_start[this->domain_id] = 0;
}

/*
 * Major GC slice tracking - for incremental major GC
 */
ocaml$target:::gc__major__slice__begin
{
    self->slice_start[arg0] = timestamp;
}

ocaml$target:::gc__major__slice__end
/self->slice_start[arg0]/
{
    this->domain_id = arg0;
    this->marked_words = arg1;
    this->latency_ns = timestamp - self->slice_start[this->domain_id];

    @major_slice_latency = quantize(this->latency_ns);
    @domain_gc_time[this->domain_id] = sum(this->latency_ns);
    @total_marked_words = sum(this->marked_words);

    self->slice_start[this->domain_id] = 0;
}

/*
 * Track runtime event counters - these provide detailed GC metrics
 */

/* Minor GC counters */
ocaml$target:::counter__minor__promoted
{
    @minor_promoted_bytes = sum(arg1);
}

ocaml$target:::counter__minor__allocated
{
    @minor_allocated_bytes = sum(arg1);
}

/* Force minor GC reasons - track why GC was triggered */
ocaml$target:::counter__force__minor__alloc__small
{
    @force_minor_alloc_small = count();
}

ocaml$target:::counter__force__minor__make__vect
{
    @force_minor_make_vect = count();
}

ocaml$target:::counter__force__minor__memprof
{
    @force_minor_memprof = count();
}

/* Major GC heap statistics */
ocaml$target:::counter__major__heap__words
{
    @major_heap_words = avg(arg1);
    @major_heap_words_max = max(arg1);
}

ocaml$target:::counter__major__heap__pool__words
{
    @major_heap_pool_words = avg(arg1);
}

ocaml$target:::counter__major__heap__large__words
{
    @major_heap_large_words = avg(arg1);
}

ocaml$target:::counter__major__heap__pool__live__words
{
    @major_heap_pool_live_words = avg(arg1);
}

ocaml$target:::counter__major__allocated__words
{
    @major_allocated_words = sum(arg1);
}

/* Major GC work counters */
ocaml$target:::counter__major__slice__budget
{
    @major_slice_budget = avg(arg1);
}

ocaml$target:::counter__major__slice__target
{
    @major_slice_target = avg(arg1);
}

/*
 * Stop-the-World event tracking
 */
ocaml$target:::stw__begin
{
    self->stw_start[arg0] = timestamp;
}

ocaml$target:::stw__end
/self->stw_start[arg0]/
{
    this->domain_id = arg0;
    this->duration_ns = arg1;

    @stw_latency = quantize(this->duration_ns);
    @domain_gc_time[this->domain_id] = sum(this->duration_ns);

    self->stw_start[this->domain_id] = 0;
}

/*
 * Print summary statistics on exit
 */
dtrace:::END
{
    printf("\n");
    printf("========================================\n");
    printf("OCaml GC Statistics Summary\n");
    printf("========================================\n");
    printf("\n");

    /* Calculate wall time */
    this->wall_time_ns = timestamp - start_time;
    this->wall_time_s = this->wall_time_ns / 1000000000;

    printf("Execution times:\n");
    printf("  Wall time (s): %d.%03d\n",
           this->wall_time_s,
           (this->wall_time_ns % 1000000000) / 1000000);

    printf("\n");
    printf("GC event counts:\n");
    printa("  Minor GCs: %@u\n", @minor_gc_count);
    printa("  Major GCs: %@u\n", @major_gc_count);

    printf("\n");
    printf("Force Minor GC reasons:\n");
    printa("  Alloc small: %@u\n", @force_minor_alloc_small);
    printa("  Make vect: %@u\n", @force_minor_make_vect);
    printa("  Memprof: %@u\n", @force_minor_memprof);

    printf("\n");
    printf("Memory statistics:\n");
    printa("  Total promoted bytes: %@u\n", @minor_promoted_bytes);
    printa("  Total allocated bytes: %@u\n", @minor_allocated_bytes);
    printa("  Avg major heap words: %@u\n", @major_heap_words);
    printa("  Max major heap words: %@u\n", @major_heap_words_max);
    printa("  Total major allocated words: %@u\n", @major_allocated_words);

    printf("\n");
    printf("Per-domain GC time (nanoseconds):\n");
    printa("  Domain %d: %@u ns\n", @domain_gc_time);

    printf("\n");
    printf("========================================\n");
    printf("GC Latency Distribution (All GC events)\n");
    printf("========================================\n");
    printa(@gc_latency_all);

    printf("\n");
    printf("========================================\n");
    printf("Minor GC Latency Distribution\n");
    printf("========================================\n");
    printa(@minor_gc_latency);

    printf("\n");
    printf("========================================\n");
    printf("Major GC Latency Distribution\n");
    printf("========================================\n");
    printa(@major_gc_latency);

    printf("\n");
    printf("========================================\n");
    printf("Major GC Slice Latency Distribution\n");
    printf("========================================\n");
    printa(@major_slice_latency);

    printf("\n");
    printf("========================================\n");
    printf("Stop-the-World Latency Distribution\n");
    printf("========================================\n");
    printa(@stw_latency);
}
