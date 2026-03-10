#!/usr/sbin/dtrace -s

/*
 * ocaml_gc_counters.d - OCaml GC Counter Monitor
 *
 * This script demonstrates the new USDT counter probes added for
 * runtime_event_counters. It tracks detailed GC metrics and heap statistics.
 *
 * Usage:
 *   sudo dtrace -s ocaml_gc_counters.d -c './your_ocaml_program'
 *   sudo dtrace -s ocaml_gc_counters.d -p <pid>
 *
 * This script showcases all 29 new counter probes:
 * - Minor GC: promoted/allocated bytes and words
 * - Force Minor GC: tracking why GC was triggered
 * - Major GC: heap statistics (pool/large words, fragmentation)
 * - Major GC: work counters and slice metrics
 * - Request counters: allocation and speed adjustment
 * - Table reallocation: ref/ephe/custom tables
 */

#pragma D option quiet

dtrace:::BEGIN
{
    printf("Tracing OCaml GC counters... Hit Ctrl-C to end.\n\n");
}

/*
 * Minor GC Counters - track allocation and promotion
 */
ocaml$target:::counter__minor__promoted
{
    @minor_promoted_bytes = sum(arg1);
    @minor_promoted_count = count();
}

ocaml$target:::counter__minor__promoted__words
{
    @minor_promoted_words = sum(arg1);
}

ocaml$target:::counter__minor__allocated
{
    @minor_allocated_bytes = sum(arg1);
    @minor_allocated_count = count();
}

ocaml$target:::counter__minor__allocated__words
{
    @minor_allocated_words = sum(arg1);
}

/*
 * Force Minor GC Counters - understand GC pressure
 */
ocaml$target:::counter__force__minor__alloc__small
{
    @force_minor_alloc_small = count();
    printf("  [%Y] Domain %d: Forced minor GC (alloc_small)\n", walltimestamp, arg0);
}

ocaml$target:::counter__force__minor__make__vect
{
    @force_minor_make_vect = count();
    printf("  [%Y] Domain %d: Forced minor GC (make_vect)\n", walltimestamp, arg0);
}

ocaml$target:::counter__force__minor__set__minor__heap__size
{
    @force_minor_set_heap_size = count();
    printf("  [%Y] Domain %d: Forced minor GC (set_heap_size)\n", walltimestamp, arg0);
}

ocaml$target:::counter__force__minor__memprof
{
    @force_minor_memprof = count();
    printf("  [%Y] Domain %d: Forced minor GC (memprof)\n", walltimestamp, arg0);
}

/*
 * Major GC Heap Statistics - track heap growth and fragmentation
 */
ocaml$target:::counter__major__heap__words
{
    @major_heap_words_avg = avg(arg1);
    @major_heap_words_max = max(arg1);
}

ocaml$target:::counter__major__heap__pool__words
{
    @major_heap_pool_words = avg(arg1);
}

ocaml$target:::counter__major__heap__pool__live__words
{
    @major_heap_pool_live_words = avg(arg1);
}

ocaml$target:::counter__major__heap__large__words
{
    @major_heap_large_words = avg(arg1);
}

ocaml$target:::counter__major__heap__pool__frag__words
{
    @major_heap_pool_frag_words = avg(arg1);
}

ocaml$target:::counter__major__heap__pool__live__blocks
{
    @major_heap_pool_live_blocks = avg(arg1);
}

ocaml$target:::counter__major__heap__large__blocks
{
    @major_heap_large_blocks = avg(arg1);
}

/*
 * Major GC Allocation and Work Counters
 */
ocaml$target:::counter__major__allocated__words
{
    @major_allocated_words = sum(arg1);
}

ocaml$target:::counter__major__allocated__work
{
    @major_allocated_work = sum(arg1);
}

ocaml$target:::counter__major__dependent__work
{
    @major_dependent_work = sum(arg1);
}

ocaml$target:::counter__major__extra__work
{
    @major_extra_work = sum(arg1);
}

ocaml$target:::counter__major__work__counter
{
    @major_work_counter = avg(arg1);
}

ocaml$target:::counter__major__alloc__counter
{
    @major_alloc_counter = avg(arg1);
}

/*
 * Major GC Slice Metrics - track incremental GC behavior
 */
ocaml$target:::counter__major__slice__target
{
    @major_slice_target = avg(arg1);
}

ocaml$target:::counter__major__slice__budget
{
    @major_slice_budget = avg(arg1);
}

/*
 * Request Counters - track allocation pressure and GC triggers
 */
ocaml$target:::counter__request__major__alloc__shr
{
    @request_major_alloc_shr = count();
}

ocaml$target:::counter__request__major__adjust__gc__speed
{
    @request_major_adjust_gc_speed = count();
}

/*
 * Table Reallocation Counters - track internal table growth
 */
ocaml$target:::counter__request__minor__realloc__ref__table
{
    @realloc_ref_table = count();
    printf("  [%Y] Domain %d: Reallocating ref_table\n", walltimestamp, arg0);
}

ocaml$target:::counter__request__minor__realloc__ephe__ref__table
{
    @realloc_ephe_ref_table = count();
    printf("  [%Y] Domain %d: Reallocating ephe_ref_table\n", walltimestamp, arg0);
}

ocaml$target:::counter__request__minor__realloc__custom__table
{
    @realloc_custom_table = count();
    printf("  [%Y] Domain %d: Reallocating custom_table\n", walltimestamp, arg0);
}

/*
 * Print summary on exit
 */
dtrace:::END
{
    printf("\n");
    printf("================================================================================\n");
    printf("OCaml GC Counter Summary\n");
    printf("================================================================================\n");

    printf("\n--- Minor GC Counters ---\n");
    printa("  Total promoted (bytes):     %@u\n", @minor_promoted_bytes);
    printa("  Total promoted (words):     %@u\n", @minor_promoted_words);
    printa("  Total allocated (bytes):    %@u\n", @minor_allocated_bytes);
    printa("  Total allocated (words):    %@u\n", @minor_allocated_words);
    printa("  Promotion events:           %@u\n", @minor_promoted_count);
    printa("  Allocation events:          %@u\n", @minor_allocated_count);

    printf("\n--- Force Minor GC Reasons ---\n");
    printa("  Alloc small:                %@u\n", @force_minor_alloc_small);
    printa("  Make vect:                  %@u\n", @force_minor_make_vect);
    printa("  Set heap size:              %@u\n", @force_minor_set_heap_size);
    printa("  Memprof:                    %@u\n", @force_minor_memprof);

    printf("\n--- Major GC Heap Statistics (avg in words) ---\n");
    printa("  Total heap words (avg):     %@u\n", @major_heap_words_avg);
    printa("  Total heap words (max):     %@u\n", @major_heap_words_max);
    printa("  Pool words:                 %@u\n", @major_heap_pool_words);
    printa("  Pool live words:            %@u\n", @major_heap_pool_live_words);
    printa("  Large words:                %@u\n", @major_heap_large_words);
    printa("  Pool fragmentation words:   %@u\n", @major_heap_pool_frag_words);
    printa("  Pool live blocks:           %@u\n", @major_heap_pool_live_blocks);
    printa("  Large blocks:               %@u\n", @major_heap_large_blocks);

    printf("\n--- Major GC Work Counters ---\n");
    printa("  Total allocated words:      %@u\n", @major_allocated_words);
    printa("  Total allocated work:       %@u\n", @major_allocated_work);
    printa("  Total dependent work:       %@u\n", @major_dependent_work);
    printa("  Total extra work:           %@u\n", @major_extra_work);
    printa("  Avg work counter:           %@u\n", @major_work_counter);
    printa("  Avg alloc counter:          %@u\n", @major_alloc_counter);

    printf("\n--- Major GC Slice Metrics (avg) ---\n");
    printa("  Avg slice target:           %@u\n", @major_slice_target);
    printa("  Avg slice budget:           %@u\n", @major_slice_budget);

    printf("\n--- Request Counters ---\n");
    printa("  Major alloc requests:       %@u\n", @request_major_alloc_shr);
    printa("  GC speed adjustments:       %@u\n", @request_major_adjust_gc_speed);

    printf("\n--- Table Reallocation Events ---\n");
    printa("  Ref table reallocations:    %@u\n", @realloc_ref_table);
    printa("  Ephe ref table reallocations: %@u\n", @realloc_ephe_ref_table);
    printa("  Custom table reallocations: %@u\n", @realloc_custom_table);

    printf("\n");
    printf("================================================================================\n");
}
