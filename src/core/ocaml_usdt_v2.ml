(* V2 API - Unified registration-based USDT probes *)

type probe = int

(* Probe registration - allocates once *)
external register : string -> probe = "ocaml_usdt_v2_register"

(* Fast probe firing - zero allocation *)
external fire0 : probe -> unit =
  "ocaml_usdt_v2_fire0" [@@noalloc]

external fire1 : probe -> (int [@untagged]) -> unit =
  "ocaml_usdt_v2_fire1_bytecode" "ocaml_usdt_v2_fire1" [@@noalloc]

external fire2 : probe -> (int [@untagged]) -> (int64 [@unboxed]) -> unit =
  "ocaml_usdt_v2_fire2_bytecode" "ocaml_usdt_v2_fire2" [@@noalloc]

external fire3 : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_v2_fire3_bytecode" "ocaml_usdt_v2_fire3" [@@noalloc]

external fire4 : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_v2_fire4_bytecode" "ocaml_usdt_v2_fire4" [@@noalloc]

(* String probes - allocate on each call *)
external fire_string : probe -> string -> unit = "ocaml_usdt_v2_fire_string"
external fire_int_string : probe -> int -> string -> unit = "ocaml_usdt_v2_fire_int_string"

(* Enablement check *)
external is_enabled : probe -> bool = "ocaml_usdt_v2_is_enabled"

(* Lazy evaluation module *)
module Lazy = struct
  let[@inline] fire1 probe arg1_fn =
    if is_enabled probe then
      fire1 probe (arg1_fn ())

  let[@inline] fire2 probe arg1_fn arg2_fn =
    if is_enabled probe then
      fire2 probe (arg1_fn ()) (arg2_fn ())

  let[@inline] fire_string probe str_fn =
    if is_enabled probe then
      fire_string probe (str_fn ())
end

(* Debugging *)
external probe_name : probe -> string = "ocaml_usdt_v2_probe_name"
