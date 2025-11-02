(** USDT probes - V2 Closure API (experimental)

    Closure-based API matching Rust USDT design philosophy.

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
      let request_probe = Ocaml_usdt_v2_closure.register "http_request"

      (* Hot path - closure only evaluated if traced *)
      let handle_request req =
        Ocaml_usdt_v2_closure.fire1 request_probe (fun () -> req.id);
        process_request req

      (* Expensive computation - safe! *)
      let debug req =
        Ocaml_usdt_v2_closure.fire1 debug_probe (fun () ->
          expensive_hash_computation req  (* Only runs if traced *)
        )
    ]}

    Key difference from V2:
    - V2: Arguments always evaluated (fast for simple values, risky for expensive ones)
    - V2_closure: Arguments only evaluated if traced (safe, minimal overhead)

    Matches Rust USDT design: my_provider::probe!(|| (arg1), || (arg2))
*)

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
