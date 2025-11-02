(** USDT probes for OCaml applications

    This module provides USDT (Userland Statically Defined Tracing) probes
    that can be observed using DTrace, SystemTap, bpftrace, and other
    standard Unix tracing tools.

    Two-tier approach:
    - Core probes (this module): Simple C-compatible types (int, int64, string)
    - JSON probes (Usdt_json): Complex OCaml types via serialization

    Performance:
    - Disabled probe overhead: ~1-2ns (single NOP instruction)
    - FFI call overhead: ~5-10ns (with inlining)
    - Enabled probe overhead: 100-500ns (depends on tracer)

    Example usage:
    {[
      let handle_request req =
        let start = get_time_ns () in
        Ocaml_usdt.probe2 "request_start" req.id start;

        let result = process_request req in

        let duration = Int64.sub (get_time_ns ()) start in
        Ocaml_usdt.probe3 "request_end" req.id duration result.status;
        result
    ]}

    To trace these probes:
    {[
      # List all probes in the binary
      $ sudo bpftrace -l 'usdt:./my_app.exe:ocaml_app:*'

      # Trace request events
      $ sudo bpftrace -e '
        usdt:./my_app.exe:ocaml_app:request__start {
          printf("Request %d started at %ld ns\\n", arg0, arg1);
        }'
    ]}
*)

(** {1 Basic Probes} *)

(** Fire a probe with no arguments *)
val probe0 : string -> unit

(** Fire a probe with 1 integer argument *)
val probe1 : string -> int -> unit

(** Fire a probe with 2 arguments: int and int64 *)
val probe2 : string -> int -> int64 -> unit

(** Fire a probe with 3 integer arguments *)
val probe3 : string -> int -> int -> int -> unit

(** Fire a probe with 4 integer arguments *)
val probe4 : string -> int -> int -> int -> int -> unit

(** Fire a probe with 5 integer arguments *)
val probe5 : string -> int -> int -> int -> int -> int -> unit

(** Fire a probe with 6 arguments: all integers except one int64 *)
val probe6 : string -> int -> int -> int -> int -> int -> int64 -> unit

(** {1 String Probes} *)

(** Fire a probe with a single string argument *)
val probe_string : string -> string -> unit

(** Fire a probe with two string arguments *)
val probe_string2 : string -> string -> string -> unit

(** Fire a probe with an integer and a string *)
val probe_int_string : string -> int -> string -> unit

(** {1 Probe Enablement Checks} *)

(** Check if a probe is enabled by a tracer.
    Returns true if any tracing tool is currently listening to this probe.
    Use this to skip expensive argument computation when not being traced.

    Example:
    {[
      if Ocaml_usdt.is_enabled "expensive_probe" then
        let expensive_data = compute_expensive_data () in
        Ocaml_usdt.probe1 "expensive_probe" expensive_data
    ]}
*)
val is_enabled : string -> bool

(** {1 Lazy Evaluation} *)

(** Conditional probe firing with automatic enabled checks.
    Only evaluates argument functions and fires probes if enabled. *)
module Lazy : sig
  (** Fire probe1 only if enabled *)
  val probe1 : string -> (unit -> int) -> unit

  (** Fire probe2 only if enabled *)
  val probe2 : string -> (unit -> int) -> (unit -> int64) -> unit

  (** Fire probe3 only if enabled *)
  val probe3 : string -> (unit -> int) -> (unit -> int) -> (unit -> int) -> unit

  (** Fire probe_string only if enabled *)
  val probe_string : string -> (unit -> string) -> unit
end

(** {1 Provider Configuration} *)

(** Set the provider name for all probes.
    Default provider is "ocaml_app".
    This must be called before any probes are fired.

    @param provider The provider name (e.g., "myapp", "webserver") *)
val set_provider : string -> unit

(** Get the current provider name *)
val get_provider : unit -> string

(** {1 High-Performance API} *)

(** Optimized probe API with reduced FFI overhead.

    This module provides an alternative API that uses integer probe IDs
    instead of strings, enabling significant performance improvements through
    FFI optimizations.

    Performance comparison (disabled probes):
    - Regular API: ~5-10ns overhead
    - Fast API: ~1-3ns overhead

    Trade-off: Probes must be registered once at startup.

    Example:
    {[
      (* Register once at startup *)
      let request_start = Ocaml_usdt.Fast.register "request_start"

      (* Fire many times in hot path *)
      let handle_request req_id =
        Ocaml_usdt.Fast.fire1 request_start req_id;
        process_request req_id
    ]}
*)
module Fast : sig
  (** Opaque probe identifier *)
  type probe

  (** Register a probe by name, returns an ID for fast firing *)
  val register : string -> probe

  (** Fire probe with no arguments *)
  val fire0 : probe -> unit

  (** Fire probe with 1 integer *)
  val fire1 : probe -> int -> unit

  (** Fire probe with int and int64 *)
  val fire2 : probe -> int -> int64 -> unit

  (** Fire probe with 3 integers *)
  val fire3 : probe -> int -> int -> int -> unit

  (** Fire probe with 4 integers *)
  val fire4 : probe -> int -> int -> int -> int -> unit

  (** Check if probe is enabled *)
  val is_enabled : probe -> bool

  (** Get probe name (for debugging) *)
  val probe_name : probe -> string
end

(** V2 API - Proposed unified registration-based USDT probes.

    This is a candidate for the final API design, combining the performance
    of the Fast API with string probe support.

    Example usage:
    {[
      (* Module initialization *)
      let request_probe = Ocaml_usdt.V2.register "http_request"
      let app_start = Ocaml_usdt.V2.register "app_start"

      (* Hot path - zero allocation *)
      let handle_request req_id =
        Ocaml_usdt.V2.fire1 request_probe req_id;
        process_request req_id

      (* Application lifecycle *)
      let startup () =
        Ocaml_usdt.V2.fire0 app_start
    ]}
*)
module V2 : sig
  (** Opaque probe handle *)
  type probe

  (** {1 Registration} *)

  (** Register a probe by name.
      Call once at module initialization for each probe you'll use.

      @param name Probe name (e.g., "request_start")
      @return Opaque probe handle for use with fire* functions *)
  val register : string -> probe

  (** {1 Fire Probes} *)

  (** Fire probe with no arguments *)
  val fire0 : probe -> unit

  (** Fire probe with 1 integer *)
  val fire1 : probe -> int -> unit

  (** Fire probe with int and int64 *)
  val fire2 : probe -> int -> int64 -> unit

  (** Fire probe with 3 integers *)
  val fire3 : probe -> int -> int -> int -> unit

  (** Fire probe with 4 integers *)
  val fire4 : probe -> int -> int -> int -> int -> unit

  (** {1 String Probes} *)

  (** Fire probe with string argument.
      Note: Allocates on each call. Use sparingly. *)
  val fire_string : probe -> string -> unit

  (** Fire probe with int and string.
      Note: Allocates on each call. Use sparingly. *)
  val fire_int_string : probe -> int -> string -> unit

  (** {1 Enablement} *)

  (** Check if probe is enabled by a tracer *)
  val is_enabled : probe -> bool

  (** {1 Lazy Evaluation} *)

  (** Conditional firing - only evaluates if probe is enabled *)
  module Lazy : sig
    (** Fire with lazy integer evaluation *)
    val fire1 : probe -> (unit -> int) -> unit

    (** Fire with lazy int and int64 evaluation *)
    val fire2 : probe -> (unit -> int) -> (unit -> int64) -> unit

    (** Fire with lazy string evaluation *)
    val fire_string : probe -> (unit -> string) -> unit
  end

  (** {1 Debugging} *)

  (** Get probe name (for debugging/logging) *)
  val probe_name : probe -> string
end

(** V2_closure API - Experimental closure-based USDT probes (Rust USDT style).

    Closure-based API matching Rust USDT design philosophy.
    Arguments are closures that are only evaluated if the probe is enabled.

    Design principles:
    - Register probe names once at startup
    - Arguments as closures (only evaluated if probe enabled)
    - Prevents accidental expensive computation
    - Signals that probe arguments may not be evaluated

    Performance: ~2-3ns overhead when disabled (same as V2)
                 Only evaluates closures when actually traced

    Example usage:
    {[
      (* Module initialization *)
      let request_probe = Ocaml_usdt.V2_closure.register "http_request"

      (* Hot path - closure only evaluated if traced *)
      let handle_request req =
        Ocaml_usdt.V2_closure.fire1 request_probe (fun () -> req.id);
        process_request req

      (* Expensive computation - safe! *)
      let debug req =
        Ocaml_usdt.V2_closure.fire1 debug_probe (fun () ->
          expensive_hash_computation req  (* Only runs if traced *)
        )
    ]}

    Key difference from V2:
    - V2: Arguments always evaluated (fast for simple values, risky for expensive ones)
    - V2_closure: Arguments only evaluated if traced (safe, minimal overhead)

    Matches Rust USDT design: my_provider::probe!(|| (arg1), || (arg2))
*)
module V2_closure : sig
  (** Opaque probe handle *)
  type probe

  (** {1 Registration} *)

  (** Register a probe by name.
      Call once at module initialization for each probe you'll use.

      @param name Probe name (e.g., "request_start")
      @return Opaque probe handle for use with fire* functions *)
  val register : string -> probe

  (** {1 Fire Probes} *)

  (** Fire probe with no arguments *)
  val fire0 : probe -> unit

  (** Fire probe with 1 integer (closure only evaluated if enabled) *)
  val fire1 : probe -> (unit -> int) -> unit

  (** Fire probe with int and int64 (closures only evaluated if enabled) *)
  val fire2 : probe -> (unit -> int) -> (unit -> int64) -> unit

  (** Fire probe with 3 integers (closures only evaluated if enabled) *)
  val fire3 : probe -> (unit -> int) -> (unit -> int) -> (unit -> int) -> unit

  (** Fire probe with 4 integers (closures only evaluated if enabled) *)
  val fire4 : probe -> (unit -> int) -> (unit -> int) -> (unit -> int) -> (unit -> int) -> unit

  (** {1 String Probes} *)

  (** Fire probe with string argument (closure only evaluated if enabled).
      Note: String allocation happens only when traced. *)
  val fire_string : probe -> (unit -> string) -> unit

  (** Fire probe with int and string (closures only evaluated if enabled).
      Note: Allocates only when traced. *)
  val fire_int_string : probe -> (unit -> int) -> (unit -> string) -> unit

  (** {1 Enablement} *)

  (** Check if probe is enabled by a tracer *)
  val is_enabled : probe -> bool

  (** {1 Debugging} *)

  (** Get probe name (for debugging/logging) *)
  val probe_name : probe -> string
end
