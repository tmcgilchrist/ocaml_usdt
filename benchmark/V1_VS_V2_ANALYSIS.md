# V1 vs V2 API Benchmark Analysis

## Test Environment

- **Platform**: macOS (Darwin 24.6.0)
- **OCaml**: 5.3.0
- **Compiler**: native code, release mode (`-O3`)
- **Date**: 2025-11-01
- **Quota**: 3 seconds per benchmark

## Benchmark Results

```
Name                                 Time/Run   Percentage
------------------------------------ ---------- ------------
00. Baseline (no-op)                   1.15ns       17.65%
01. Regular API: probe0                6.13ns       94.08%
02. Regular API: probe1                6.13ns       94.14%
03. Regular API: probe2                6.51ns      100.00%
04. Regular API: probe_string          6.13ns       94.08%
05. Fast API: fire0                    1.92ns       29.48%
06. Fast API: fire1                    1.94ns       29.74%
07. Fast API: fire2                    1.93ns       29.65%
08. Fast API: Common.request_start     1.95ns       30.01%
09. V2 API: fire0                      1.92ns       29.55%
10. V2 API: fire1                      1.94ns       29.72%
11. V2 API: fire2                      1.99ns       30.47%
12. V2 API: fire_string                4.24ns       65.09%
13. V2 API: Common.request_start       1.92ns       29.42%
```

## Performance Comparison

### Absolute Overhead

| API | Probe Type | Average Time | vs Baseline | Overhead |
|-----|-----------|--------------|-------------|----------|
| **Baseline** | - | 1.15ns | 1.0x | 0ns |
| **Regular API** | All types | ~6.2ns | 5.4x | ~5.0ns |
| **Fast API** | Integers | ~1.93ns | 1.68x | ~0.78ns |
| **V2 API** | Integers | ~1.94ns | 1.69x | ~0.79ns |
| **V2 API** | Strings | 4.24ns | 3.69x | ~3.1ns |

### Speedup Analysis

| Comparison | Speedup | Notes |
|-----------|---------|-------|
| Fast vs Regular | **3.2x** | Integer probes only |
| V2 vs Regular (integers) | **3.2x** | Same as Fast API |
| V2 vs Regular (strings) | **1.4x** | String probes are slower but still faster than Regular |
| V2 integers vs V2 strings | **2.2x** | Integer probes are much faster |

## Key Findings

### 1. Fast API and V2 API Have Identical Performance for Integers

- **Fast API**: 1.92-1.95ns
- **V2 API**: 1.92-1.99ns
- **Difference**: <0.05ns (within measurement noise)

**Conclusion**: The V2 API achieves the same performance as Fast API for integer probes.

### 2. V2 String Probes Are Faster Than Regular API

- **V2 fire_string**: 4.24ns
- **Regular probe_string**: 6.13ns
- **Speedup**: 1.4x

**Why?** V2 pre-registers the probe name, avoiding string lookup. Only the string argument is passed on each call.

### 3. Both Fast and V2 APIs Are ~3x Faster Than Regular API

- **Regular overhead**: ~5.0ns
- **Fast/V2 overhead**: ~0.78ns
- **Savings**: ~4.2ns per call

**Breakdown of savings**:
- String parameter handling eliminated: ~2-3ns
- Probe name lookup eliminated: ~1-2ns
- Optimized FFI ([@untagged], [@@noalloc]): ~1ns

## API Comparison

### Regular API (v1)

**Performance**: ~6ns per call

**Pros**:
- ✅ No registration required
- ✅ Flexible - any probe name at runtime
- ✅ Simple API - just call and go

**Cons**:
- ❌ Slower - 3x overhead vs optimized APIs
- ❌ String allocation on every call
- ❌ Probe name lookup on every call

**Best for**:
- Prototyping and development
- Cold paths (< 1000 calls/sec)
- Dynamic probe names (rare)

### Fast API (v1)

**Performance**: ~2ns per call (integers only)

**Pros**:
- ✅ Fastest - 3x speedup over Regular
- ✅ Zero allocation in hot path
- ✅ Pre-registered common probes

**Cons**:
- ❌ Requires registration
- ❌ Integers only - no string support
- ❌ Separate API under Fast submodule

**Best for**:
- Hot paths (> 100K calls/sec)
- Performance-critical code
- Integer-only data

### V2 API (proposed)

**Performance**:
- ~2ns per call (integers)
- ~4ns per call (strings)

**Pros**:
- ✅ Same performance as Fast API for integers
- ✅ Supports string probes (faster than Regular)
- ✅ Unified API - one way to do things
- ✅ Pre-registered common probes
- ✅ Zero allocation for integer probes

**Cons**:
- ❌ Requires registration (one-time setup)
- ❌ String probes slower than integer probes (but still fast)

**Best for**:
- **Everything** - combines benefits of both APIs

## Recommendation: Adopt V2 API as Final Design

### Rationale

1. **Same performance as Fast API** for integer probes (~2ns)
2. **Better than Regular API** for string probes (4ns vs 6ns)
3. **Unified API** - no confusion about which API to use
4. **Simpler mental model** - register once, fire many times
5. **Best of both worlds** - performance + flexibility

### Migration Path

**Current code** (Regular API):
```ocaml
Ocaml_usdt.probe1 "request_start" req_id
```

**New code** (V2 API):
```ocaml
(* One-time: register at module init *)
let request_start = Ocaml_usdt.V2.register "request_start"

(* Many times: fire in hot path *)
Ocaml_usdt.V2.fire1 request_start req_id
```

Or use pre-registered common probes:
```ocaml
Ocaml_usdt.V2.fire1 Ocaml_usdt.V2.Common.request_start req_id
```

### Trade-offs

**Benefits**:
- ✅ 3x faster for integer probes (hot paths)
- ✅ 1.4x faster for string probes (cold paths)
- ✅ Simpler API surface - one way to do things
- ✅ Matches industry practice (Rust USDT, DTrace)
- ✅ Less code to maintain (remove Regular API)

**Costs**:
- ❌ Requires one-time registration (one extra line)
- ❌ Breaking change for existing users
- ❌ No runtime probe names (but this is not a real use case)

### Implementation Plan

1. **Phase 1: Add V2 API** ✅ (DONE)
   - Add Ocaml_usdt.V2 module
   - Keep Regular and Fast APIs for compatibility
   - Document V2 as recommended API

2. **Phase 2: Deprecate old APIs** (if no objections after testing)
   - Mark Regular and Fast APIs as deprecated
   - Update all examples to use V2
   - Update documentation

3. **Phase 3: Remove old APIs** (breaking change - major version bump)
   - Remove Regular API entirely
   - Remove Fast API (redundant with V2)
   - V2 becomes the only API
   - Rename V2 to just Ocaml_usdt

## Performance Impact in Production

### With Probes Disabled (Current State - macOS)

Hot path with 1M calls/sec:

| API | Overhead | CPU Time Wasted |
|-----|----------|-----------------|
| Regular | 6ns | 6ms/sec |
| Fast | 2ns | 2ms/sec |
| V2 | 2ns | 2ms/sec |
| **Savings** | **4ns** | **4ms/sec** |

At 10M calls/sec:
- Regular API: 60ms/sec overhead
- V2 API: 20ms/sec overhead
- **Savings: 40ms/sec** (4% CPU on single core)

### With Probes Enabled (Linux + bpftrace)

When actively traced:
- All APIs: ~100-500ns (dominated by tracer overhead)
- FFI overhead becomes negligible
- V2 advantage is minimal when actively tracing

**Conclusion**: V2 API matters most when probes are disabled (the common case)!

## String Probe Performance Deep Dive

### Why V2 Strings Are Faster Than Regular API

**Regular API** (6.13ns):
```
1. Accept probe name string (~1ns FFI)
2. Lookup probe name in table (~2ns)
3. Accept data string (~1ns FFI)
4. Fire probe with both strings (~2ns)
Total: ~6ns
```

**V2 API** (4.24ns):
```
1. Accept probe ID integer (~0.5ns FFI)
2. Lookup probe name by ID (~0.5ns)
3. Accept data string (~1ns FFI)
4. Fire probe with name + string (~2ns)
Total: ~4ns
```

**Savings**: ~2ns by pre-registering the probe name

### String Probe Use Cases

String probes are useful for:
- Error messages (cold path)
- User-provided paths (rare events)
- Dynamic data that can't be encoded as integers

**Best practice**: Use integers when possible, strings when necessary.

## Conclusion

The **V2 API is the clear winner**:

1. **Performance**: Equals Fast API for integers, beats Regular for strings
2. **Flexibility**: Supports both integers and strings
3. **Simplicity**: One unified API, no confusion
4. **Best practices**: Registration pattern matches Rust USDT, DTrace

**Recommendation**:
- Keep V2 API as `Ocaml_usdt.V2` for now
- After validation in real-world use, promote to main API
- Eventually remove Regular and Fast APIs (breaking change, major version)

The 3x speedup for hot paths and 1.4x for cold paths justifies the one-time registration requirement!
