#!/usr/sbin/dtrace -s
/*
 * ocaml_stw_sync_detailed.d - Detailed STW Synchronization Analysis
 *
 * This script uses granular USDT probes to measure the exact time it takes
 * for each domain to respond to STW interrupt requests. It tracks:
 *
 * - Per-domain interrupt response latency (interrupt sent -> handler enter)
 * - Which domain is slowest to respond in each STW section
 * - Synchronization spread (time between first and last domain entering)
 * - Histogram of response times overall and per-domain
 * - Barrier arrival times
 *
 * USAGE: sudo dtrace -s ocaml_stw_sync_detailed.d -p <pid>
 *
 * Press Ctrl-C to see summary statistics.
 */

#pragma D option quiet
#pragma D option dynvarsize=64m

dtrace:::BEGIN
{
    printf("=== OCaml STW Synchronization Detailed Analysis ===\n");
    printf("Tracking interrupt response latency per domain...\n");
    printf("Press Ctrl-C to see report\n\n");

    stw_count = 0;
    total_interrupts = 0;
}

/*
 * Track when STW leader begins and records the leader for this STW
 */
ocaml*:::stw__begin
/arg1 == 2/  /* reason == LEADER */
{
    stw_id = stw_count;
    stw_leader[stw_id] = arg0;
    stw_start_time[stw_id] = timestamp;
    stw_first_enter[stw_id] = 0;
    stw_last_enter[stw_id] = 0;
    stw_domain_count[stw_id] = 0;

    printf("[STW %d] Leader domain %d starting at %d ns\n",
           stw_id, arg0, timestamp);
}

/*
 * Track when leader sends interrupt to each domain
 */
ocaml*:::stw__interrupt__sent
{
    this->stw_id = stw_count;
    this->leader = arg0;
    this->target = arg1;
    this->send_time = timestamp;

    /* Store the send time for this domain in this STW */
    interrupt_sent[this->stw_id, this->target] = this->send_time;
    total_interrupts++;

    printf("  [STW %d] Leader %d -> Domain %d: interrupt sent at %d ns\n",
           this->stw_id, this->leader, this->target, this->send_time);
}

/*
 * Track when each domain enters STW handler (responding to interrupt)
 */
ocaml*:::stw__handler__enter
{
    this->domain = arg0;
    this->stw_id = stw_count;
    this->enter_time = timestamp;

    /* Look up when interrupt was sent to this domain */
    this->sent_time = interrupt_sent[this->stw_id, this->domain];

    /* Calculate response latency */
    this->latency = this->sent_time > 0 ?
                    (this->enter_time - this->sent_time) : -1;

    /* Track first and last domain to enter */
    stw_first_enter[this->stw_id] == 0 ||
        this->enter_time < stw_first_enter[this->stw_id] ?
        (stw_first_enter[this->stw_id] = this->enter_time,
         stw_first_domain[this->stw_id] = this->domain) : 1;

    this->enter_time > stw_last_enter[this->stw_id] ?
        (stw_last_enter[this->stw_id] = this->enter_time,
         stw_last_domain[this->stw_id] = this->domain) : 1;

    stw_domain_count[this->stw_id]++;

    printf("  [STW %d] Domain %d: handler entered (latency: %d ns)\n",
           this->stw_id, this->domain, this->latency);

    /* Record histograms */
    this->latency > 0 ? (
        @interrupt_response_latency = quantize(this->latency),
        @latency_by_domain[this->domain] = quantize(this->latency)
    ) : 1;
}

/*
 * Track barrier arrivals
 */
ocaml*:::stw__barrier__enter
{
    this->domain = arg0;
    this->barrier_id = arg1;
    this->stw_id = stw_count;

    printf("  [STW %d] Domain %d: arrived at barrier %d\n",
           this->stw_id, this->domain, this->barrier_id);
}

/*
 * When leader completes STW, calculate and report statistics
 */
ocaml*:::stw__end
/stw_leader[stw_count] == arg0/
{
    this->stw_id = stw_count;
    this->leader = arg0;
    this->num_domains = stw_domain_count[this->stw_id];
    this->first_time = stw_first_enter[this->stw_id];
    this->last_time = stw_last_enter[this->stw_id];
    this->sync_spread = this->last_time - this->first_time;
    this->first_dom = stw_first_domain[this->stw_id];
    this->last_dom = stw_last_domain[this->stw_id];

    printf("[STW %d] Completed:\n", this->stw_id);
    printf("  Domains: %d\n", this->num_domains);
    printf("  First to enter: domain %d at offset %d ns\n",
           this->first_dom, this->first_time - stw_start_time[this->stw_id]);
    printf("  Last to enter: domain %d at offset %d ns\n",
           this->last_dom, this->last_time - stw_start_time[this->stw_id]);
    printf("  Sync spread: %d ns (%.2f us)\n",
           this->sync_spread, this->sync_spread / 1000.0);

    /* Record sync spread statistics */
    @sync_spread = quantize(this->sync_spread);
    @sync_spread_us = lquantize(this->sync_spread / 1000, 0, 10000, 100);
    @slowest_domain_id = lquantize(this->last_dom, 0, 64, 1);

    /* Calculate average response time for this STW */
    this->num_domains > 1 ? (
        this->avg_response = this->sync_spread / (this->num_domains - 1),
        @avg_response_per_stw = quantize(this->avg_response)
    ) : 1;

    printf("\n");

    /* Move to next STW */
    stw_count++;
}

dtrace:::END
{
    printf("\n");
    printf("=============================================================\n");
    printf("=== STW Synchronization Analysis Summary ===\n");
    printf("=============================================================\n\n");

    printf("Total STW sections observed: %d\n", stw_count);
    printf("Total interrupts sent: %d\n\n", total_interrupts);

    printf("--- Interrupt Response Latency (all domains) ---\n");
    printf("Distribution of time from interrupt sent to handler entry:\n");
    printa(@interrupt_response_latency);

    printf("\n--- Interrupt Response Latency by Domain ---\n");
    printa("Domain %d:\n%@d\n", @latency_by_domain);

    printf("\n--- Synchronization Spread ---\n");
    printf("Time between first and last domain entering STW handler:\n");
    printa(@sync_spread);

    printf("\n--- Synchronization Spread (microseconds) ---\n");
    printa(@sync_spread_us);

    printf("\n--- Average Response Time per STW ---\n");
    printf("Average of all domain response times within each STW:\n");
    printa(@avg_response_per_stw);

    printf("\n--- Slowest Domain Distribution ---\n");
    printf("Which domain was last to enter the handler:\n");
    printa(@slowest_domain_id);

    printf("\n=============================================================\n");
}
