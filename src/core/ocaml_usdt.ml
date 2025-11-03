(* USDT Probes for OCaml - Production API
 *
 * Unified API with three approaches:
 * 1. Direct - Fast int-only probes (fire, fire1-fire6)
 * 2. Lazy - Variadic GADT for expensive computation
 * 3. JSON - Complex type serialization
 *)

(** {1 Core Types} *)

type probe = int

(* GADT for variadic lazy arguments *)
type arg =
  | I : int -> arg
  | I64 : int64 -> arg
  | S : string -> arg

(** {1 Registration} *)

external register : string -> probe = "ocaml_usdt_register"
external is_enabled : probe -> bool = "ocaml_usdt_is_enabled"

(** {1 Direct API (Fast Path)} *)

external fire0 : probe -> unit =
  "ocaml_usdt_fire0" [@@noalloc]

external fire1_internal : probe -> (int [@untagged]) -> unit =
  "ocaml_usdt_fire1_bytecode" "ocaml_usdt_fire1" [@@noalloc]

external fire3_internal : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fire3_bytecode" "ocaml_usdt_fire3" [@@noalloc]

external fire4_internal : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fire4_bytecode" "ocaml_usdt_fire4" [@@noalloc]

external fire5_internal : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fire5_bytecode" "ocaml_usdt_fire5" [@@noalloc]

external fire6_internal : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fire6_bytecode" "ocaml_usdt_fire6" [@@noalloc]

let fire = fire0
let fire1 = fire1_internal

(* fire2 in the new API is int -> int -> unit, implemented using fire3 with 0 as third arg *)
let[@inline] fire2 probe arg1 arg2 =
  fire3_internal probe arg1 arg2 0

let fire3 = fire3_internal
let fire4 = fire4_internal
let fire5 = fire5_internal
let fire6 = fire6_internal

(** {1 Lazy API (Variadic)} *)

(* External C function for variadic probe *)
external fire_variadic_raw : probe -> arg list -> unit = "ocaml_usdt_fire_variadic"

let[@inline] fire_lazy probe args_fn =
  if is_enabled probe then
    let args = args_fn () in
    fire_variadic_raw probe args

(** {1 Provider Configuration} *)

(* Note: JSON support is provided by the ocaml_usdt.json library *)

external set_provider : string -> unit = "ocaml_usdt_set_provider"
external get_provider : unit -> string = "ocaml_usdt_get_provider"

(** {1 Debugging} *)

external probe_name : probe -> string = "ocaml_usdt_probe_name"
