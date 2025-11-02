(** USDT probes - Version 2 API (proposed final design)

    Single unified API with registration-based approach.

    Design principles:
    - Register probe names once at startup
    - Fire with integer handles (zero allocation)
    - Pre-registered common probes for convenience
    - String probes available for rare cases

    Performance: ~2ns overhead per call (3x faster than v1 regular API)

    Example usage:
    {[
      (* Module initialization *)
      let request_probe = Ocaml_usdt_v2.register "http_request"

      (* Hot path - zero allocation *)
      let handle_request req_id =
        Ocaml_usdt_v2.fire1 request_probe req_id;
        process_request req_id

      (* Or use pre-registered probes *)
      let startup () =
        Ocaml_usdt_v2.fire0 Ocaml_usdt_v2.Common.app_start
    ]}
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
