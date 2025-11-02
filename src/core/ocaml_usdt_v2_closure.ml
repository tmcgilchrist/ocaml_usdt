(* V2 Closure API - closure-based lazy evaluation

   This API uses closures for all arguments, matching Rust USDT design.
   Key insight: Check probe enablement BEFORE evaluating closures.

   Performance:
   - When disabled (common): ~2ns (just enablement check)
   - When enabled (tracing): ~2ns + closure evaluation + probe firing

   Implementation: Thin wrapper over V2, adds enablement check + closure evaluation.
*)

(* Re-export probe type from V2 *)
type probe = Ocaml_usdt_v2.probe

(* Re-export registration - same as V2 *)
let register = Ocaml_usdt_v2.register

(* Re-export utilities *)
let is_enabled = Ocaml_usdt_v2.is_enabled
let probe_name = Ocaml_usdt_v2.probe_name

(* Closure-based fire functions that check enablement first *)

let[@inline] fire0 probe =
  if is_enabled probe then
    Ocaml_usdt_v2.fire0 probe

let[@inline] fire1 probe arg1_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire1 probe (arg1_fn ())

let[@inline] fire2 probe arg1_fn arg2_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire2 probe (arg1_fn ()) (arg2_fn ())

let[@inline] fire3 probe arg1_fn arg2_fn arg3_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire3 probe (arg1_fn ()) (arg2_fn ()) (arg3_fn ())

let[@inline] fire4 probe arg1_fn arg2_fn arg3_fn arg4_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire4 probe (arg1_fn ()) (arg2_fn ()) (arg3_fn ()) (arg4_fn ())

let[@inline] fire_string probe str_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire_string probe (str_fn ())

let[@inline] fire_int_string probe arg1_fn str_fn =
  if is_enabled probe then
    Ocaml_usdt_v2.fire_int_string probe (arg1_fn ()) (str_fn ())
