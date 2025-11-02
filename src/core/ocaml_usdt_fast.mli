(** High-performance USDT probes with zero-allocation FFI

    This module provides optimized probe functions that use integer probe IDs
    instead of strings, enabling [@@noalloc] and [@@untagged] optimizations.

    Performance comparison (disabled probes):
    - Regular API: ~5-10ns (string + FFI overhead)
    - Fast API: ~0.5-2ns (just FFI overhead)

    Trade-off: Probes must be registered once at startup.

    Example usage:
    {[
      (* Startup: register probes once *)
      let request_start = Ocaml_usdt_fast.register "request_start"
      let request_end = Ocaml_usdt_fast.register "request_end"

      (* Hot path: fire with ID *)
      let handle_request req_id =
        Ocaml_usdt_fast.fire1 request_start req_id;
        (* ... process ... *)
        Ocaml_usdt_fast.fire2 request_end req_id duration
    ]}
*)

(** Opaque probe identifier *)
type probe

(** Register a probe by name, returns an ID for fast firing.
    Call once at startup for each probe you'll use.

    @param name Probe name (e.g., "request_start")
    @return Probe handle for use with fire* functions *)
val register : string -> probe

(** {1 Fast Probe Functions} *)

(** Fire probe with no arguments.
    Zero allocation, ~0.5-1ns overhead when disabled. *)
val fire0 : probe -> unit

(** Fire probe with 1 integer.
    Zero allocation, ~1-2ns overhead when disabled. *)
val fire1 : probe -> int -> unit

(** Fire probe with int and int64.
    Zero allocation, ~1-2ns overhead when disabled. *)
val fire2 : probe -> int -> int64 -> unit

(** Fire probe with 3 integers *)
val fire3 : probe -> int -> int -> int -> unit

(** Fire probe with 4 integers *)
val fire4 : probe -> int -> int -> int -> int -> unit

(** {1 Compatibility} *)

(** Check if probe is enabled.
    Note: This allocates to check the probe ID, use sparingly. *)
val is_enabled : probe -> bool

(** Get probe name (for debugging) *)
val probe_name : probe -> string
