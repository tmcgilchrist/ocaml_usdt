#!/usr/sbin/dtrace -s
/*
 * ocaml_stw_sync_analysis.d - Analyze STW synchronization delays
 *
 * This script tracks how long it takes for each domain to respond to
 * STW interrupt requests. It identifies slow domains and measures the
 * latency between the first and last domain entering the STW section.
 *
 * USAGE: sudo dtrace -s ocaml_stw_sync_analysis.d -p <pid>
 *
 * NOTE: This script requires additional USDT probes that need to be added:
 *   - stw__interrupt__sent(leader_id, target_domain_id)
 *   - stw__handler__enter(domain_id)
 *
 * The current implementation uses stw__begin as a proxy, but this doesn't
 * give per-domain interrupt timing.
 */

#pragma D option quiet
#pragma D option dynvarsize=64m

dtrace:::BEGIN
{
    printf("Tracing OCaml STW synchronization delays...\n");
    printf("Press Ctrl-C to see report\n\n");
    stw_count = 0;
}

/*
 * Track when STW leader begins and sends interrupts
 * Reason codes: 0=API_BARRIER, 1=HANDLER, 2=LEADER
 */
ocaml*:::stw__begin
/arg1 == 2/  /* reason == LEADER */
{
    /* Leader starting STW section */
    leader_id = arg0;
    stw_start[stw_count] = timestamp;
    stw_leader[stw_count] = leader_id;
    stw_domains_seen[stw_count] = 0;

    /* Track the leader's own entry time */
    domain_enter_time[stw_count, leader_id] = timestamp;
    stw_domains_seen[stw_count]++;

    printf("[STW %d] Leader domain %d initiating STW section at %d ns\n",
           stw_count, leader_id, timestamp);
}

/*
 * Track when each domain enters STW handler
 * Reason codes: 0=API_BARRIER, 1=HANDLER, 2=LEADER
 */
ocaml*:::stw__begin
/arg1 == 1/  /* reason == HANDLER */
{
    this->domain_id = arg0;
    this->stw_id = stw_count;

    /* Record when this domain entered */
    domain_enter_time[this->stw_id, this->domain_id] = timestamp;
    stw_domains_seen[this->stw_id]++;

    /* Calculate delay since leader started */
    this->delay = timestamp - stw_start[this->stw_id];

    printf("  [STW %d] Domain %d entered handler after %d ns\n",
           this->stw_id, this->domain_id, this->delay);

    /* Track histogram of response times */
    @response_time = quantize(this->delay);
    @response_time_by_domain[this->domain_id] = quantize(this->delay);
}

/*
 * Track when STW section ends for each domain
 */
ocaml*:::stw__end
{
    this->domain_id = arg0;
    this->stw_id = stw_count;
    this->end_time = timestamp;

    /* Calculate how long this domain spent in STW */
    this->start_time = domain_enter_time[this->stw_id, this->domain_id];
    this->duration = this->start_time > 0 ?
                     (this->end_time - this->start_time) : 0;

    @stw_duration_by_domain[this->domain_id] = quantize(this->duration);
}

/*
 * When the leader completes, calculate statistics for this STW
 */
ocaml*:::stw__end
/stw_leader[stw_count] == arg0/
{
    this->stw_id = stw_count;
    this->leader_id = arg0;
    this->num_domains = stw_domains_seen[this->stw_id];

    /* Find the slowest domain */
    this->slowest_domain = -1;
    this->slowest_time = 0;
    this->first_time = timestamp;  /* impossibly late */
    this->first_domain = -1;

    /* Iterate through seen domains to find first and slowest
       Note: DTrace doesn't support dynamic iteration well,
       so we check a fixed range */
    this->i = 0;
}

ocaml*:::stw__end
/stw_leader[stw_count] == arg0 && this->i < 64/
{
    this->entry_time = domain_enter_time[this->stw_id, this->i];

    /* Check if this domain participated */
    this->entry_time > 0 ? (
        /* Track slowest domain */
        this->entry_time > this->slowest_time ? (
            this->slowest_time = this->entry_time,
            this->slowest_domain = this->i
        ) : 1,

        /* Track first domain */
        this->entry_time < this->first_time ? (
            this->first_time = this->entry_time,
            this->first_domain = this->i
        ) : 1
    ) : 1;

    this->i++;
}

ocaml*:::stw__end
/stw_leader[stw_count] == arg0 && this->i >= 64/
{
    /* Calculate sync spread */
    this->sync_spread = this->slowest_time - this->first_time;

    printf("[STW %d] Completed: %d domains, sync spread: %d ns\n",
           this->stw_id, this->num_domains, this->sync_spread);
    printf("  First: domain %d, Slowest: domain %d (delta: %d ns)\n\n",
           this->first_domain, this->slowest_domain, this->sync_spread);

    @sync_spread = quantize(this->sync_spread);
    @slowest_domain_histogram = lquantize(this->slowest_domain, 0, 64, 1);

    /* Move to next STW section */
    stw_count++;
}

dtrace:::END
{
    printf("\n=== OCaml STW Synchronization Analysis ===\n\n");

    printf("Response time from interrupt (all domains):\n");
    printa(@response_time);

    printf("\nResponse time by domain:\n");
    printa("Domain %d:\n%@d\n", @response_time_by_domain);

    printf("\nSTW duration by domain:\n");
    printa("Domain %d:\n%@d\n", @stw_duration_by_domain);

    printf("\nSync spread (slowest - fastest domain):\n");
    printa(@sync_spread);

    printf("\nSlowest domain distribution:\n");
    printa(@slowest_domain_histogram);

    printf("\nTotal STW sections observed: %d\n", stw_count);
}
