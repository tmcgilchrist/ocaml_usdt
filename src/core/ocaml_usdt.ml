(* External C functions for USDT probes *)

(* Basic probes *)
external probe0_raw : string -> unit = "ocaml_usdt_probe0"
external probe1_raw : string -> int -> unit = "ocaml_usdt_probe1"
external probe2_raw : string -> int -> int64 -> unit = "ocaml_usdt_probe2"
external probe3_raw : string -> int -> int -> int -> unit = "ocaml_usdt_probe3"
external probe4_raw : string -> int -> int -> int -> int -> unit = "ocaml_usdt_probe4"
external probe5_raw : string -> int -> int -> int -> int -> int -> unit = "ocaml_usdt_probe5_bytecode" "ocaml_usdt_probe5"
external probe6_raw : string -> int -> int -> int -> int -> int -> int64 -> unit = "ocaml_usdt_probe6_bytecode" "ocaml_usdt_probe6"

(* String probes *)
external probe_string_raw : string -> string -> unit = "ocaml_usdt_probe_string"
external probe_string2_raw : string -> string -> string -> unit = "ocaml_usdt_probe_string2"
external probe_int_string_raw : string -> int -> string -> unit = "ocaml_usdt_probe_int_string"

(* Enabled checks *)
external is_enabled_raw : string -> bool = "ocaml_usdt_is_enabled"

(* Provider management *)
external set_provider_raw : string -> unit = "ocaml_usdt_set_provider"
external get_provider_raw : unit -> string = "ocaml_usdt_get_provider"

(* Inline wrappers for minimal overhead *)
let[@inline] probe0 name = probe0_raw name
let[@inline] probe1 name arg1 = probe1_raw name arg1
let[@inline] probe2 name arg1 arg2 = probe2_raw name arg1 arg2
let[@inline] probe3 name arg1 arg2 arg3 = probe3_raw name arg1 arg2 arg3
let[@inline] probe4 name arg1 arg2 arg3 arg4 = probe4_raw name arg1 arg2 arg3 arg4
let[@inline] probe5 name arg1 arg2 arg3 arg4 arg5 = probe5_raw name arg1 arg2 arg3 arg4 arg5
let[@inline] probe6 name arg1 arg2 arg3 arg4 arg5 arg6 = probe6_raw name arg1 arg2 arg3 arg4 arg5 arg6

let[@inline] probe_string name str = probe_string_raw name str
let[@inline] probe_string2 name str1 str2 = probe_string2_raw name str1 str2
let[@inline] probe_int_string name i str = probe_int_string_raw name i str

let[@inline] is_enabled name = is_enabled_raw name

let[@inline] set_provider name = set_provider_raw name
let[@inline] get_provider () = get_provider_raw ()

(* Lazy evaluation module for expensive argument computation *)
module Lazy = struct
  let[@inline] probe1 name arg1_fn =
    if is_enabled_raw name then
      probe1_raw name (arg1_fn ())

  let[@inline] probe2 name arg1_fn arg2_fn =
    if is_enabled_raw name then
      probe2_raw name (arg1_fn ()) (arg2_fn ())

  let[@inline] probe3 name arg1_fn arg2_fn arg3_fn =
    if is_enabled_raw name then
      probe3_raw name (arg1_fn ()) (arg2_fn ()) (arg3_fn ())

  let[@inline] probe_string name str_fn =
    if is_enabled_raw name then
      probe_string_raw name (str_fn ())
end

(* High-performance API with reduced FFI overhead *)
module Fast = Ocaml_usdt_fast

(* V2 API - proposed unified registration-based API *)
module V2 = Ocaml_usdt_v2

(* V2_closure API - experimental closure-based lazy evaluation *)
module V2_closure = Ocaml_usdt_v2_closure
