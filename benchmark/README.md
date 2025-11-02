# USDT Probe Benchmarks

Comprehensive benchmarks measuring the overhead of USDT probes in various scenarios.

## Running Benchmarks

### Quick Run (2 second quota)

```bash
# Run all benchmarks
dune exec --release benchmark/runbench

# Run only core probes
dune exec --release benchmark/bench_core.exe -- -ascii -quota 2

# Run only JSON probes
dune exec --release benchmark/bench_json.exe -- -ascii -quota 2
```

### Detailed Run (10 second quota)

```bash
dune exec --release benchmark/bench_core.exe -- -ascii -quota 10
dune exec --release benchmark/bench_json.exe -- -ascii -quota 10
```

### Save Results

```bash
dune exec --release benchmark/bench_core.exe -- -ascii -quota 5 > results_core_$(uname -s).txt
dune exec --release benchmark/bench_json.exe -- -ascii -quota 5 > results_json_$(uname -s).txt
```

## Benchmark Categories

### Core Probes (`bench_core.exe`)

Measures overhead of basic USDT probes with simple types:

- **probe0-6**: Simple integer probes with 0-6 arguments
- **string probes**: String argument probes (short, medium, long)
- **lazy evaluation**: Conditional probe firing
- **provider config**: Provider name get/set operations

### JSON Probes (`bench_json.exe`)

Measures overhead of JSON-serialized complex types:

- **Small types** (~10 bytes JSON): Simple records with 2-3 fields
- **Medium types** (~150 bytes JSON): Nested structures with lists
- **Large types** (~1500 bytes JSON): Deeply nested with options, lists, maps

Each category tests:
1. Serialization only (baseline)
2. Full probe (serialize + fire)
3. Pre-serialized string probes
4. Reusable probe functions
5. Lazy evaluation (disabled)

## CI Integration

Add to your CI pipeline:

```yaml
# GitHub Actions example
- name: Run USDT benchmarks
  run: |
    dune exec --release benchmark/runbench
    dune exec --release benchmark/bench_core.exe -- -ascii -quota 5 > bench_core.txt
    dune exec --release benchmark/bench_json.exe -- -ascii -quota 5 > bench_json.txt

- name: Upload benchmark results
  uses: actions/upload-artifact@v3
  with:
    name: benchmark-results-${{ matrix.os }}
    path: |
      bench_core.txt
      bench_json.txt
```

## Expected Results

### Disabled Probes (Current State)

On modern hardware (macOS or Linux):

| Probe Type | Expected Overhead | Notes |
|------------|------------------|-------|
| probe0-6 (no-op) | ~1-3ns | Single function call |
| string probes | ~1-3ns | String copying optimized away |
| JSON small | ~50-200ns | Serialization cost |
| JSON medium | ~200-800ns | More fields to serialize |
| JSON large | ~800-3000ns | Deep nesting + options |
| Lazy (disabled) | ~1-3ns | Enabled check only |

### Enabled Probes (With Active Tracer)

**Note**: Currently probes are no-op on macOS. Linux with SystemTap SDT:

| Probe Type | Expected Overhead |
|------------|------------------|
| Simple probe | ~100-500ns |
| String probe | ~150-600ns |
| JSON small | ~500-1000ns |
| JSON medium | ~1000-3000ns |
| JSON large | ~3000-8000ns |

## Interpreting Results

### core_bench Output

```
┌───────────────────────────┬──────────┬─────────┬──────────┐
│ Name                      │ Time/Run │   mWd/Run │ Percentage │
├───────────────────────────┼──────────┼─────────┼──────────┤
│ baseline (no-op)          │   1.23ns │           │      1.00% │
│ probe1 (int)              │   2.45ns │           │      2.00% │
│ probe_string (100 chars)  │   3.67ns │           │      3.00% │
└───────────────────────────┴──────────┴─────────┴──────────┘
```

- **Time/Run**: Nanoseconds per operation
- **mWd/Run**: Minor words allocated (should be 0 for probes)
- **Percentage**: Relative to fastest benchmark

### Key Metrics

1. **Absolute Overhead**: Compare probe to baseline
   - probe1 overhead = 2.45ns - 1.23ns = 1.22ns

2. **Relative Overhead**: Percentage difference
   - (2.45 - 1.23) / 1.23 = 99% overhead

3. **Allocation**: Should be zero for disabled probes

## Platform-Specific Notes

### macOS (Current)

- Probes compile to no-ops (DTRACE_PROBE* macros undefined)
- Overhead is minimal (1-3ns)
- Actual DTrace support requires .d file generation (future work)

### Linux

- With systemtap-sdt-dev: Probes compile to NOP instructions
- Overhead when disabled: ~1-3ns
- Overhead when enabled (bpftrace): ~100-500ns

## Updating Documentation

After running benchmarks on both platforms:

1. Run benchmarks and save results:
```bash
dune exec --release benchmark/bench_core.exe -- -ascii -quota 10 > results_core.txt
dune exec --release benchmark/bench_json.exe -- -ascii -quota 10 > results_json.txt
```

2. Extract median times for each category

3. Update `README.md` and `DESIGN.md` performance tables

4. Commit results to `benchmark/results/` directory

## Continuous Benchmarking

For tracking performance over time:

1. Run benchmarks on each commit
2. Store results with git sha
3. Plot trends over time
4. Alert on regressions >10%

Tools:
- [GitHub Actions benchmarking](https://github.com/benchmark-action/github-action-benchmark)
- [Continuous benchmarking with codspeed](https://codspeed.io/)
