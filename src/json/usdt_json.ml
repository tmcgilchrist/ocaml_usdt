(* External C functions for JSON probes *)
external probe_json_raw : string -> string -> unit = "ocaml_usdt_probe_json"
external probe_json_enabled : string -> bool = "ocaml_usdt_probe_json_enabled"

(* Core probe function with explicit serializer *)
let probe (name : string) (to_json : 'a -> Yojson.Safe.t) (value : 'a) : unit =
  try
    let json = to_json value in
    let json_str = Yojson.Safe.to_string json in
    probe_json_raw name json_str
  with e ->
    (* If serialization fails, send error JSON instead of crashing *)
    let error_json = `Assoc [
      ("error", `String (Printexc.to_string e));
      ("probe", `String name);
      ("type", `String "serialization_error");
    ] in
    let error_str = Yojson.Safe.to_string error_json in
    probe_json_raw name error_str

(* Probe with pre-serialized JSON string *)
let probe_string (name : string) (json_str : string) : unit =
  probe_json_raw name json_str

(* Create reusable probe function (partial application) *)
let make_probe (to_json : 'a -> Yojson.Safe.t) (name : string) : ('a -> unit) =
  fun value -> probe name to_json value

(* Check if probe is enabled *)
let is_enabled (name : string) : bool =
  probe_json_enabled name

(* Lazy evaluation module *)
module Lazy = struct
  let probe (name : string) (value_fn : unit -> 'a) (to_json : 'a -> Yojson.Safe.t) : unit =
    if probe_json_enabled name then
      try
        let value = value_fn () in
        let json = to_json value in
        let json_str = Yojson.Safe.to_string json in
        probe_json_raw name json_str
      with e ->
        let error_json = `Assoc [
          ("error", `String (Printexc.to_string e));
          ("probe", `String name);
          ("type", `String "lazy_evaluation_error");
        ] in
        let error_str = Yojson.Safe.to_string error_json in
        probe_json_raw name error_str
end
