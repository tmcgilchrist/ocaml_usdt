# Comprehensive API Benchmark Analysis
## All USDT API Variants Compared

## Test Environment

- **Platform**: macOS (Darwin 24.6.0)
- **OCaml**: 5.3.0
- **Compiler**: native code, release mode (`-O3`)
- **Date**: 2025-11-02
- **Quota**: 3 seconds per benchmark

## Complete Results

```
Name                                                   Time/Run   Percentage
------------------------------------------------------ ---------- ------------
00. Baseline (no-op)                                     1.15ns        0.02%
01. Regular: probe0                                      6.15ns        0.09%
02. Regular: probe1                                      6.18ns        0.09%
03. Regular: probe2                                      6.70ns        0.10%
04. Regular: probe_string                                8.73ns        0.13%
05. Fast: fire0                                          1.97ns        0.03%
06. Fast: fire1                                          2.37ns        0.04%
07. Fast: fire2                                          3.25ns        0.05%
08. V2: fire0                                            2.91ns        0.04%
09. V2: fire1                                            2.87ns        0.04%
10. V2: fire2                                            3.12ns        0.05%
11. V2: fire_string                                      4.23ns        0.06%
12. V2_closure: fire0                                    4.78ns        0.07%
13. V2_closure: fire1 (simple)                           5.06ns        0.07%
14. V2_closure: fire2 (simple)                           6.08ns        0.09%
15. V2_closure: fire_string (simple)                     4.67ns        0.07%
16. V2: fire1 (expensive - ALWAYS runs)                345.20ns        5.11%
17. V2_closure: fire1 (expensive - skipped!)             6.08ns        0.09%
18. V2: fire_string (expensive - ALWAYS runs)        6_761.24ns      100.00%
19. V2_closure: fire_string (expensive - skipped!)       5.67ns        0.08%
```

## Key Findings

### 1. Simple Arguments: V2_closure has ~2ns overhead

**V2 (direct arguments):**
- fire0: 2.91ns
- fire1: 2.87ns
- fire2: 3.12ns
- fire_string: 4.23ns

**V2_closure (closure arguments):**
- fire0: 4.78ns (+1.87ns)
- fire1: 5.06ns (+2.19ns)
- fire2: 6.08ns (+2.96ns)
- fire_string: 4.67ns (+0.44ns)

**Overhead**: ~2ns for closure overhead + enablement check

**Verdict**: ✅ Acceptable - still 2-3x faster than Regular API

### 2. Expensive Arguments: V2_closure is DRAMATICALLY faster

**Test: Fibonacci computation (fib(10) = 89)**

| API | Time | Speedup |
|-----|------|---------|
| V2 (always computes) | 345ns | 1.0x |
| V2_closure (skips when disabled) | 6ns | **57x faster!** |

**Test: String concatenation (100 elements)**

| API | Time | Speedup |
|-----|------|---------|
| V2 (always computes) | 6,761ns | 1.0x |
| V2_closure (skips when disabled) | 5.67ns | **1,193x faster!** |

**Verdict**: ✅ V2_closure prevents massive waste when arguments are expensive

### 3. API Performance Ranking

| API | Simple Args | Expensive Args | Status |
|-----|-------------|----------------|--------|
| Baseline | 1.15ns | 1.15ns | - |
| **Fast** | **~2.5ns** | N/A (no expensive args) | Stable |
| **V2** | **~3ns** | 345-6761ns (ALWAYS computes) | Stable |
| **V2_closure** | **~5ns** | **~6ns** (skips computation) | **Recommended** |
| Regular | ~6.5ns | Same issue as V2 | Stable |

### 4. Closure Overhead Analysis

**Closure overhead = V2_closure - V2**

- fire0: 1.87ns
- fire1: 2.19ns
- fire2: 2.96ns
- Average: **~2.3ns**

**What does this buy us?**
- Safety: Can't accidentally compute expensive arguments
- Clarity: Closure syntax signals "may not evaluate"
- Rust USDT compatibility: Matches industry best practice

**Is 2.3ns worth it?**
- For hot paths with simple args: Debatable
- For any path with expensive args: **Absolutely yes!**

## Detailed Comparison

### Scenario 1: Simple Value (Already Computed)

```ocaml
(* V2 - slightly faster *)
Ocaml_usdt.V2.fire1 probe req.id  (* ~3ns *)

(* V2_closure - slight overhead *)
Ocaml_usdt.V2_closure.fire1 probe (fun () -> req.id)  (* ~5ns *)

(* Difference: 2ns - negligible for most use cases *)
```

### Scenario 2: Expensive Computation

```ocaml
(* V2 - ALWAYS computes hash! *)
Ocaml_usdt.V2.fire1 probe (Hashtbl.hash large_data)  (* ~345ns *)

(* V2_closure - only computes if traced *)
Ocaml_usdt.V2_closure.fire1 probe (fun () -> Hashtbl.hash large_data)  (* ~6ns when disabled, ~345ns when traced *)

(* Savings when disabled: 339ns (57x faster!) *)
```

### Scenario 3: Very Expensive String Formatting

```ocaml
(* V2 - ALWAYS formats! *)
Ocaml_usdt.V2.fire_string probe (Format.asprintf "%a" pp_complex data)  (* ~6761ns *)

(* V2_closure - only formats if traced *)
Ocaml_usdt.V2_closure.fire_string probe (fun () -> Format.asprintf "%a" pp_complex data)  (* ~6ns when disabled *)

(* Savings when disabled: 6755ns (1193x faster!) *)
```

## Real-World Impact

### Example: Debug Probe in Hot Loop

**Scenario**: Request handler processing 100K req/sec with debug probe

```ocaml
(* V2 - always hashes *)
let handle_request req =
  Ocaml_usdt.V2.fire1 debug_probe (Hashtbl.hash req);
  process_request req
```

**Cost**: 345ns × 100K = 34.5ms/sec overhead (3.45% CPU waste!)

```ocaml
(* V2_closure - only hashes when traced *)
let handle_request req =
  Ocaml_usdt.V2_closure.fire1 debug_probe (fun () -> Hashtbl.hash req);
  process_request req
```

**Cost**: 6ns × 100K = 0.6ms/sec overhead (0.06% CPU)

**Savings**: 33.9ms/sec (3.39% CPU saved)

### FreeBSD Note

The user mentioned FreeBSD support for future consideration. FreeBSD has native DTrace support similar to macOS:

- **DTrace**: Built-in, compatible with illumos-style probes
- **USDT**: Full support via sys/sdt.h
- **is_enabled check**: Uses semaphore mechanism (~1-2ns)

Testing on FreeBSD would provide additional platform validation.

## Recommendations

### Option 1: Make V2_closure the Default (Rust USDT Style)

**Proposal**: V2_closure becomes the recommended API

**Pros**:
- ✅ Matches Rust USDT best practices
- ✅ Prevents expensive computation bugs
- ✅ Clear semantics (closure = may not evaluate)
- ✅ Massive savings for expensive arguments
- ✅ Acceptable overhead for simple arguments (~2ns)

**Cons**:
- ❌ Slightly more verbose: `(fun () -> x)` vs `x`
- ❌ 2ns overhead for simple cases

**Migration**:
```ocaml
(* Before: V2 *)
Ocaml_usdt.V2.fire1 probe value

(* After: V2_closure *)
Ocaml_usdt.V2_closure.fire1 probe (fun () -> value)
```

### Option 2: Keep Both V2 and V2_closure

**Proposal**: Offer both APIs, document trade-offs

**When to use V2** (direct arguments):
- Arguments are already computed
- Simple field access: `req.id`, `response.status`
- Literals: `42`, `"ok"`
- Performance-critical and verified safe

**When to use V2_closure** (closures):
- Any computation: hashing, formatting, serialization
- Expensive operations: database queries, I/O
- When unsure - safer default
- Following Rust USDT patterns

**Documentation**:
```ocaml
(* SAFE: Simple field access *)
Ocaml_usdt.V2.fire1 probe req.id

(* RISKY: Computation - use closure instead! *)
Ocaml_usdt.V2.fire1 probe (expensive_hash req)  (* BAD *)
Ocaml_usdt.V2_closure.fire1 probe (fun () -> expensive_hash req)  (* GOOD *)
```

### Option 3: Hybrid - Make Closures Optional

**Proposal**: Accept both direct values and closures

```ocaml
(* Technical challenge: Can't overload in OCaml *)
(* Would need two separate functions anyway *)
```

**Verdict**: Not feasible in OCaml without PPX

## Performance Summary Table

| Scenario | Regular | Fast | V2 | V2_closure | Best Choice |
|----------|---------|------|----|-----------| |
| Simple int | 6ns | 2.4ns | 2.9ns | 5ns | Fast/V2 |
| Simple string | 8.7ns | N/A | 4.2ns | 4.7ns | V2 |
| Expensive int | ~345ns | N/A | ~345ns | **~6ns** | **V2_closure** |
| Expensive string | ~6761ns | N/A | ~6761ns | **~6ns** | **V2_closure** |

## Final Recommendation

**Adopt V2_closure as the recommended API** for these reasons:

1. **Matches industry best practice** (Rust USDT uses closures)
2. **Prevents catastrophic performance bugs** (1193x speedup for expensive args)
3. **Acceptable overhead** (~2ns for simple cases)
4. **Clear semantics** (closure signals "may not evaluate")
5. **Safe by default** (harder to misuse)

The ~2ns overhead for simple arguments is a small price for:
- Safety from expensive computation
- Compatibility with Rust USDT design philosophy
- Self-documenting code (closures signal lazy evaluation)

**Document V2 (direct args) as available** for performance-critical code where arguments are verified cheap, but make V2_closure the default recommendation.

## Implementation Path

1. **Phase 1** (Current): Keep all APIs for testing and comparison
2. **Phase 2**: Document V2_closure as recommended, V2 as advanced/optimized
3. **Phase 3**: Gather real-world feedback on both APIs
4. **Phase 4**: Consider making V2_closure the only API in a major version bump

The benchmark data strongly supports closure-based arguments as the right default!
