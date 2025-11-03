(** USDT Probes for OCaml - Production API

    Three APIs for different use cases:

    1. {b Direct} - Fast path for simple int arguments, always evaluated, [@untagged]
    2. {b Lazy} - Expensive computation, only evaluated if traced, variadic
    3. {b JSON} - Complex types, serialized only if traced

    {1 Quick Start}

    {[
      (* Module initialization *)
      let request_probe = Ocaml_usdt.register "http_request"

      (* Direct - simple field access, ~1-3ns overhead *)
      Ocaml_usdt.fire1 request_probe req.id

      (* Lazy - any expensive computation, only runs if traced *)
      Ocaml_usdt.fire_lazy debug_probe (fun () ->
        [ I (expensive_hash data)
        ; I64 (Int64.of_float (Unix.gettimeofday () *. 1e9))
        ; S (compute_checksum data) ]
      )

      (* JSON - complex types *)
      type error = { code: int; msg: string } [@@deriving yojson]

      Ocaml_usdt.Json.fire error_probe (fun () ->
        error_to_yojson err
      )
    ]}

    {1 Performance Characteristics}

    When probes are {b disabled}:
    - Direct: ~1-3ns ([@untagged] FFI, no allocation)
    - Lazy: ~5ns (enablement check + skipped closure)
    - JSON: ~5ns (enablement check + skipped serialization)

    When probes are {b enabled}:
    - Direct: ~100-500ns (tracer overhead)
    - Lazy: ~100-500ns + argument evaluation
    - JSON: ~100-5000ns (serialization + tracer)

    {1 When to Use Each API}

    {2 Direct API}

    Use when:
    - Simple field access: [req.id], [conn.port]
    - Literals: [42], [0]
    - Already-computed int values

    {b ONLY supports int arguments} (63-bit on 64-bit platforms).

    For string/int64/complex types, use Lazy or JSON API.

    {b DO NOT use for}:
    - Hash/checksum computation
    - Any arithmetic
    - List operations
    - ANY non-trivial computation

    {b Why}: Arguments are {b always evaluated}, even when probe disabled!

    Performance: ~1-3ns overhead (with [@untagged])

    {2 Lazy API (Variadic)}

    Use when:
    - Computing hash/checksum
    - String formatting ([Printf.sprintf], [Format.asprintf])
    - List/array operations
    - Arithmetic: [Int64.of_float (Unix.gettimeofday () *. 1e9)]
    - Database queries
    - ANY expensive computation
    - Need int64 or string arguments

    {b Why}: Closure only evaluated when probe is traced.

    Performance: ~5ns when disabled, computation only if traced.

    Variadic design supports any combination of int/int64/string.

    {2 JSON API}

    Use for:
    - Records, variants, lists
    - Nested data structures
    - Any type with [[@@deriving yojson]]

    {b Why}: Human-readable traces, works with any OCaml type.

    Performance: Serialization only happens when traced.

    {1 GC Safety}

    All APIs are GC-safe:
    - Primitives are copied (not referenced)
    - Strings are copied to C buffer
    - JSON is serialized then copied

    DTrace reads probe arguments {b asynchronously}. By the time DTrace processes
    the probe, OCaml GC may have moved/collected objects. All values must be
    {b copied or serialized} at fire time.

    We {b never} pass OCaml heap pointers to DTrace.
*)

(** {1 Core Types} *)

(** Opaque probe handle *)
type probe

(** Probe argument types for lazy evaluation *)
type arg =
  | I : int -> arg        (** Integer (63-bit on 64-bit platforms) *)
  | I64 : int64 -> arg    (** Explicit 64-bit integer *)
  | S : string -> arg     (** String (copied to C buffer) *)

(** {1 Registration} *)

(** Register a probe by name.

    Call once at module initialization. Registered probes have optimized
    firing paths.

    @param name Probe name (e.g., "http_request", "gc_major", "alloc")
    @return Opaque probe handle

    Example:
    {[
      let request_probe = Ocaml_usdt.register "http_request"
      let gc_probe = Ocaml_usdt.register "gc_major"
    ]}
*)
val register : string -> probe

(** Check if probe is enabled by a tracer.

    Returns [true] if any tracing tool is listening.

    Performance: ~1-2ns (single memory read)

    {b Note}: Lazy API does this automatically.

    Example:
    {[
      if Ocaml_usdt.is_enabled expensive_probe then
        perform_expensive_telemetry ()
    ]}
*)
val is_enabled : probe -> bool

(** {1 Direct API (Fast Path)}

    Maximum performance for simple int arguments.

    All functions use [@untagged] for zero FFI overhead (~1-3ns).

    {b Arguments always evaluated} - use only for trivial values!

    For string/int64/computation, use {!fire_lazy} instead.
*)

(** Fire probe with no arguments

    Example:
    {[
      Ocaml_usdt.fire app_start_probe
    ]}
*)
val fire : probe -> unit

(** Fire probe with 1 int argument.

    Uses [@untagged] for zero FFI overhead.

    Example:
    {[
      Ocaml_usdt.fire1 request_probe req.id  (* GOOD *)
      Ocaml_usdt.fire1 hash_probe (hash data)  (* BAD - always computes! *)
    ]}
*)
val fire1 : probe -> int -> unit

(** Fire probe with 2 int arguments.

    Example:
    {[
      Ocaml_usdt.fire2 event_probe thread_id event_type
    ]}
*)
val fire2 : probe -> int -> int -> unit

(** Fire probe with 3 int arguments.

    Example:
    {[
      Ocaml_usdt.fire3 metrics_probe count_a count_b count_c
    ]}
*)
val fire3 : probe -> int -> int -> int -> unit

(** Fire probe with 4 int arguments *)
val fire4 : probe -> int -> int -> int -> int -> unit

(** Fire probe with 5 int arguments *)
val fire5 : probe -> int -> int -> int -> int -> int -> unit

(** Fire probe with 6 int arguments (DTrace maximum) *)
val fire6 : probe -> int -> int -> int -> int -> int -> int -> unit

(** {1 Lazy API (Recommended for Non-Trivial Values)}

    Variadic closure-based API. Closure only evaluated if probe is traced.

    {b Use this} for:
    - Any computation
    - int64 or string arguments
    - Hash/checksum: [Hashtbl.hash], [Digest.string]
    - Formatting: [Printf.sprintf], [Format.asprintf]
    - Timestamps: [Int64.of_float (Unix.gettimeofday () *. 1e9)]
    - List ops: [List.length], [List.fold_left]
    - Any expensive operation

    Performance: ~5ns when disabled (vs 100-6000ns for eager evaluation).
*)

(** Fire probe with lazy argument evaluation.

    Arguments are a heterogeneous list, evaluated only if probe is traced.

    @param probe Registered probe handle
    @param args_fn Closure returning list of arguments (only called if traced)

    Example:
    {[
      (* Single argument - computed only if traced *)
      Ocaml_usdt.fire_lazy debug_probe (fun () ->
        [ I (Hashtbl.hash large_table) ]
      )

      (* Multiple arguments - any combination *)
      Ocaml_usdt.fire_lazy metrics_probe (fun () ->
        [ I (List.length items)
        ; I64 (compute_total_bytes items)
        ; S (compute_checksum items) ]
      )

      (* Timestamp - int64 conversion only if traced *)
      Ocaml_usdt.fire_lazy latency_probe (fun () ->
        let duration = Unix.gettimeofday () -. start_time in
        [ I req.id
        ; I64 (Int64.of_float (duration *. 1e9)) ]
      )

      (* String formatting - only formats if traced *)
      Ocaml_usdt.fire_lazy error_probe (fun () ->
        [ I err.code
        ; S (Format.asprintf "Error in %s: %a" module_name pp_error err) ]
      )

      (* Complex computation - all skipped if not traced *)
      Ocaml_usdt.fire_lazy analysis_probe (fun () ->
        let histogram = compute_histogram data in
        let mean = calculate_mean histogram in
        let stddev = calculate_stddev histogram mean in
        [ I64 mean; I64 stddev ]
      )
    ]}

    {b Type safety}: The [arg] GADT ensures only supported types (int, int64, string).

    {b Performance}: Benchmark shows 57x-1193x speedup for expensive args vs direct API.

    {b Variadic}: Supports 0-6 arguments of any type combination.
*)
val fire_lazy : probe -> (unit -> arg list) -> unit

(** {1 Provider Configuration}

    {b Note on JSON Support}: For JSON serialization of complex types, use the
    separate [ocaml_usdt.json] library which provides [Ocaml_usdt_json] module.
    See the library documentation for details.
*)

(** Set provider name for all probes.

    Default is ["ocaml_app"].

    {b Must be called before registering probes.}

    @param provider Provider name (e.g., "myapp", "db_server")

    Example:
    {[
      let () = Ocaml_usdt.set_provider "myapp"
      (* Probes appear as usdt:myapp:* instead of usdt:ocaml_app:* *)
    ]}
*)
val set_provider : string -> unit

(** Get current provider name *)
val get_provider : unit -> string

(** {1 Debugging} *)

(** Get probe name from handle.

    Example:
    {[
      let name = Ocaml_usdt.probe_name request_probe in
      Printf.printf "Firing: %s\n" name
    ]}
*)
val probe_name : probe -> string
