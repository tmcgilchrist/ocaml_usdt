(* High-performance USDT probes with optimized FFI *)

type probe = int

(* Probe registration - allocates once *)
external register : string -> probe = "ocaml_usdt_fast_register"

(* Fast probe firing - zero allocation *)
external fire0 : probe -> unit =
  "ocaml_usdt_fast_fire0" [@@noalloc]

external fire1 : probe -> (int [@untagged]) -> unit =
  "ocaml_usdt_fast_fire1_bytecode" "ocaml_usdt_fast_fire1" [@@noalloc]

external fire2 : probe -> (int [@untagged]) -> (int64 [@unboxed]) -> unit =
  "ocaml_usdt_fast_fire2_bytecode" "ocaml_usdt_fast_fire2" [@@noalloc]

external fire3 : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fast_fire3_bytecode" "ocaml_usdt_fast_fire3" [@@noalloc]

external fire4 : probe -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> (int [@untagged]) -> unit =
  "ocaml_usdt_fast_fire4_bytecode" "ocaml_usdt_fast_fire4" [@@noalloc]

(* Compatibility functions *)
external is_enabled : probe -> bool = "ocaml_usdt_fast_is_enabled"
external probe_name : probe -> string = "ocaml_usdt_fast_probe_name"

