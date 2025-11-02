(* Comprehensive benchmark comparing all three API approaches:
   - Regular API (v1): ocaml_usdt.probe*
   - Fast API (v1): ocaml_usdt.Fast.*
   - V2 API (proposed): ocaml_usdt_v2.*
*)

open Core_bench

(* === Regular API (v1) === *)
let bench_regular_probe0 () =
  Ocaml_usdt.probe0 "bench_regular_probe0"

let bench_regular_probe1 () =
  Ocaml_usdt.probe1 "bench_regular_probe1" 42

let bench_regular_probe2 () =
  Ocaml_usdt.probe2 "bench_regular_probe2" 42 1234567890L

let bench_regular_probe_string () =
  Ocaml_usdt.probe_string "bench_regular_string" "test_string"

(* === Fast API (v1) === *)
let fast_probe0 = Ocaml_usdt.Fast.register "bench_fast_probe0"
let fast_probe1 = Ocaml_usdt.Fast.register "bench_fast_probe1"
let fast_probe2 = Ocaml_usdt.Fast.register "bench_fast_probe2"

let bench_fast_probe0 () =
  Ocaml_usdt.Fast.fire0 fast_probe0

let bench_fast_probe1 () =
  Ocaml_usdt.Fast.fire1 fast_probe1 42

let bench_fast_probe2 () =
  Ocaml_usdt.Fast.fire2 fast_probe2 42 1234567890L

(* === V2 API (proposed) === *)
let v2_probe0 = Ocaml_usdt.V2.register "bench_v2_probe0"
let v2_probe1 = Ocaml_usdt.V2.register "bench_v2_probe1"
let v2_probe2 = Ocaml_usdt.V2.register "bench_v2_probe2"
let v2_probe_string = Ocaml_usdt.V2.register "bench_v2_string"

let bench_v2_probe0 () =
  Ocaml_usdt.V2.fire0 v2_probe0

let bench_v2_probe1 () =
  Ocaml_usdt.V2.fire1 v2_probe1 42

let bench_v2_probe2 () =
  Ocaml_usdt.V2.fire2 v2_probe2 42 1234567890L

let bench_v2_probe_string () =
  Ocaml_usdt.V2.fire_string v2_probe_string "test_string"

(* === Additional registered probes === *)
let fast_request_start = Ocaml_usdt.Fast.register "request_start"
let v2_request_start = Ocaml_usdt.V2.register "request_start"

let bench_fast_request_start () =
  Ocaml_usdt.Fast.fire1 fast_request_start 42

let bench_v2_request_start () =
  Ocaml_usdt.V2.fire1 v2_request_start 42

(* === Baseline === *)
let bench_baseline () = ()

let () =
  Command_unix.run (Bench.make_command [
    (* Baseline *)
    Bench.Test.create ~name:"00. Baseline (no-op)" bench_baseline;

    (* Regular API (v1) *)
    Bench.Test.create ~name:"01. Regular API: probe0" bench_regular_probe0;
    Bench.Test.create ~name:"02. Regular API: probe1" bench_regular_probe1;
    Bench.Test.create ~name:"03. Regular API: probe2" bench_regular_probe2;
    Bench.Test.create ~name:"04. Regular API: probe_string" bench_regular_probe_string;

    (* Fast API (v1) *)
    Bench.Test.create ~name:"05. Fast API: fire0" bench_fast_probe0;
    Bench.Test.create ~name:"06. Fast API: fire1" bench_fast_probe1;
    Bench.Test.create ~name:"07. Fast API: fire2" bench_fast_probe2;
    Bench.Test.create ~name:"08. Fast API: request_start" bench_fast_request_start;

    (* V2 API (proposed) *)
    Bench.Test.create ~name:"09. V2 API: fire0" bench_v2_probe0;
    Bench.Test.create ~name:"10. V2 API: fire1" bench_v2_probe1;
    Bench.Test.create ~name:"11. V2 API: fire2" bench_v2_probe2;
    Bench.Test.create ~name:"12. V2 API: fire_string" bench_v2_probe_string;
    Bench.Test.create ~name:"13. V2 API: request_start" bench_v2_request_start;
  ])
