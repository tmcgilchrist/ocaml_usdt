(* Benchmarks for JSON USDT probes *)

open Core
open Core_bench

(* Define test types of varying complexity *)

(* Small type - single record with primitives *)
type small_record = {
  id: int;
  name: string;
} [@@deriving yojson]

(* Medium type - nested structure *)
type user = {
  user_id: int;
  username: string;
  email: string;
} [@@deriving yojson]

type medium_record = {
  request_id: int;
  timestamp: int64;
  user: user;
  path: string;
  tags: string list;
} [@@deriving yojson]

(* Large type - deeply nested with lists *)
type header = string * string [@@deriving yojson]

type request_body = {
  content_type: string;
  size: int;
  data: string;
} [@@deriving yojson]

type response = {
  status: int;
  headers: header list;
  body: request_body option;
} [@@deriving yojson]

type large_record = {
  request_id: int;
  timestamp: int64;
  user: user;
  path: string;
  method_: string; [@key "method"]
  headers: header list;
  query_params: (string * string) list;
  request_body: request_body option;
  response: response option;
  metadata: (string * string) list;
} [@@deriving yojson]

(* Test data instances *)
let small_data = {
  id = 42;
  name = "test";
}

let medium_data = {
  request_id = 12345;
  timestamp = 1234567890L;
  user = { user_id = 1; username = "alice"; email = "alice@example.com" };
  path = "/api/users";
  tags = ["important"; "urgent"; "api"];
}

let large_data = {
  request_id = 12345;
  timestamp = 1234567890L;
  user = { user_id = 1; username = "alice"; email = "alice@example.com" };
  path = "/api/v1/users/profile/detailed";
  method_ = "POST";
  headers = [
    ("Content-Type", "application/json");
    ("User-Agent", "Mozilla/5.0");
    ("Accept", "application/json");
    ("Authorization", "Bearer token123");
    ("X-Request-ID", "req-123");
  ];
  query_params = [
    ("page", "1");
    ("limit", "20");
    ("sort", "desc");
    ("filter", "active");
  ];
  request_body = Some {
    content_type = "application/json";
    size = 256;
    data = String.make 256 'x';
  };
  response = Some {
    status = 200;
    headers = [
      ("Content-Type", "application/json");
      ("Content-Length", "512");
    ];
    body = Some {
      content_type = "application/json";
      size = 512;
      data = String.make 512 'y';
    };
  };
  metadata = [
    ("region", "us-west-2");
    ("az", "us-west-2a");
    ("instance", "i-1234567");
  ];
}

(* Baseline - just serialization, no probe *)
let bench_serialize_small () =
  ignore (small_record_to_yojson small_data)

let bench_serialize_medium () =
  ignore (medium_record_to_yojson medium_data)

let bench_serialize_large () =
  ignore (large_record_to_yojson large_data)

(* Full probe call (serialization + probe) *)
let bench_probe_small () =
  Usdt_json.probe "bench_small" small_record_to_yojson small_data

let bench_probe_medium () =
  Usdt_json.probe "bench_medium" medium_record_to_yojson medium_data

let bench_probe_large () =
  Usdt_json.probe "bench_large" large_record_to_yojson large_data

(* Pre-serialized JSON string probe *)
let bench_probe_string_small () =
  let json = Yojson.Safe.to_string (small_record_to_yojson small_data) in
  fun () -> Usdt_json.probe_string "bench_string" json

let bench_probe_string_medium () =
  let json = Yojson.Safe.to_string (medium_record_to_yojson medium_data) in
  fun () -> Usdt_json.probe_string "bench_string" json

let bench_probe_string_large () =
  let json = Yojson.Safe.to_string (large_record_to_yojson large_data) in
  fun () -> Usdt_json.probe_string "bench_string" json

(* Reusable probe functions *)
let probe_small_reusable = Usdt_json.make_probe small_record_to_yojson "bench_reuse"
let probe_medium_reusable = Usdt_json.make_probe medium_record_to_yojson "bench_reuse"
let probe_large_reusable = Usdt_json.make_probe large_record_to_yojson "bench_reuse"

let bench_reusable_small () =
  probe_small_reusable small_data

let bench_reusable_medium () =
  probe_medium_reusable medium_data

let bench_reusable_large () =
  probe_large_reusable large_data

(* Lazy evaluation (disabled - should skip serialization) *)
let bench_lazy_small () =
  Usdt_json.Lazy.probe "bench_lazy"
    (fun () -> small_data)
    small_record_to_yojson

let bench_lazy_medium () =
  Usdt_json.Lazy.probe "bench_lazy"
    (fun () -> medium_data)
    medium_record_to_yojson

let bench_lazy_large () =
  Usdt_json.Lazy.probe "bench_lazy"
    (fun () -> large_data)
    large_record_to_yojson

(* Enabled check *)
let bench_is_enabled () =
  ignore (Usdt_json.is_enabled "bench_enabled")

let () =
  Command_unix.run (Bench.make_command [
    (* Serialization-only baselines *)
    Bench.Test.create ~name:"serialize small (baseline)" bench_serialize_small;
    Bench.Test.create ~name:"serialize medium (baseline)" bench_serialize_medium;
    Bench.Test.create ~name:"serialize large (baseline)" bench_serialize_large;

    (* Full probe (serialize + fire) *)
    Bench.Test.create ~name:"probe small (10 bytes JSON)" bench_probe_small;
    Bench.Test.create ~name:"probe medium (150 bytes JSON)" bench_probe_medium;
    Bench.Test.create ~name:"probe large (1500 bytes JSON)" bench_probe_large;

    (* Pre-serialized string probes *)
    Bench.Test.create ~name:"probe_string small" (bench_probe_string_small ());
    Bench.Test.create ~name:"probe_string medium" (bench_probe_string_medium ());
    Bench.Test.create ~name:"probe_string large" (bench_probe_string_large ());

    (* Reusable probes *)
    Bench.Test.create ~name:"reusable small" bench_reusable_small;
    Bench.Test.create ~name:"reusable medium" bench_reusable_medium;
    Bench.Test.create ~name:"reusable large" bench_reusable_large;

    (* Lazy (disabled - should be fast) *)
    Bench.Test.create ~name:"Lazy small (disabled)" bench_lazy_small;
    Bench.Test.create ~name:"Lazy medium (disabled)" bench_lazy_medium;
    Bench.Test.create ~name:"Lazy large (disabled)" bench_lazy_large;

    (* Enabled check *)
    Bench.Test.create ~name:"is_enabled" bench_is_enabled;
  ])
