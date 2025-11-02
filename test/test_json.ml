(* Tests for JSON USDT functionality *)

(* Define test types with JSON serialization *)
type simple_record = {
  id: int;
  name: string;
} [@@deriving yojson]

type nested_record = {
  user: simple_record;
  timestamp: int64;
  tags: string list;
} [@@deriving yojson]

type variant_type =
  | Simple of int
  | Complex of { value: int; label: string }
  | Empty
[@@deriving yojson]

let test_simple_probe () =
  Printf.printf "Test: simple JSON probe... ";
  let record = { id = 42; name = "test" } in
  Usdt_json.probe "test_simple" simple_record_to_yojson record;
  Printf.printf "OK\n%!"

let test_nested_probe () =
  Printf.printf "Test: nested JSON probe... ";
  let record = {
    user = { id = 1; name = "Alice" };
    timestamp = 123456789L;
    tags = ["important"; "urgent"];
  } in
  Usdt_json.probe "test_nested" nested_record_to_yojson record;
  Printf.printf "OK\n%!"

let test_variant_probe () =
  Printf.printf "Test: variant JSON probe... ";
  let v1 = Simple 42 in
  let v2 = Complex { value = 100; label = "test" } in
  let v3 = Empty in
  Usdt_json.probe "test_variant1" variant_type_to_yojson v1;
  Usdt_json.probe "test_variant2" variant_type_to_yojson v2;
  Usdt_json.probe "test_variant3" variant_type_to_yojson v3;
  Printf.printf "OK\n%!"

let test_probe_string () =
  Printf.printf "Test: probe_string (raw JSON)... ";
  let json = {|{"custom": "json", "value": 42}|} in
  Usdt_json.probe_string "test_raw_json" json;
  Printf.printf "OK\n%!"

let test_make_probe () =
  Printf.printf "Test: make_probe (reusable)... ";
  let probe_simple = Usdt_json.make_probe simple_record_to_yojson "test_reusable" in
  probe_simple { id = 1; name = "first" };
  probe_simple { id = 2; name = "second" };
  probe_simple { id = 3; name = "third" };
  Printf.printf "OK (3 probes fired)\n%!"

let test_is_enabled () =
  Printf.printf "Test: is_enabled... ";
  let enabled = Usdt_json.is_enabled "test_enabled" in
  Printf.printf "%s\n%!" (if enabled then "ENABLED" else "DISABLED")

let test_lazy_probe () =
  Printf.printf "Test: Lazy.probe... ";
  let computation_ran = ref false in
  Usdt_json.Lazy.probe "test_lazy"
    (fun () ->
      computation_ran := true;
      { id = 999; name = "expensive" }
    )
    simple_record_to_yojson;

  if !computation_ran then
    Printf.printf "OK (computation ran - probe enabled)\n%!"
  else
    Printf.printf "OK (computation skipped - probe disabled)\n%!"

let test_serialization_error () =
  Printf.printf "Test: serialization error handling... ";
  (* Create a custom serializer that fails *)
  let bad_serializer _x = failwith "intentional serialization error" in
  Usdt_json.probe "test_error" bad_serializer { id = 1; name = "test" };
  Printf.printf "OK (error handled gracefully)\n%!"

let test_inline_serializer () =
  Printf.printf "Test: inline serializer... ";
  let value = { id = 42; name = "inline" } in
  Usdt_json.probe "test_inline"
    (fun r -> `Assoc [
      ("id", `Int r.id);
      ("name", `String r.name);
      ("custom_field", `String "added inline")
    ])
    value;
  Printf.printf "OK\n%!"

let () =
  Printf.printf "=== JSON USDT Tests ===\n";
  Printf.printf "PID: %d\n\n" (Unix.getpid ());

  test_simple_probe ();
  test_nested_probe ();
  test_variant_probe ();
  test_probe_string ();
  test_make_probe ();
  test_is_enabled ();
  test_lazy_probe ();
  test_serialization_error ();
  test_inline_serializer ();

  Printf.printf "\nAll tests passed!\n%!"
