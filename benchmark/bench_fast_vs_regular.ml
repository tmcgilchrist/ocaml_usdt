(* Benchmark comparing regular vs fast (optimized) USDT API *)

open Core_bench

(* Regular API benchmarks *)
let bench_regular_probe0 () =
  Ocaml_usdt.probe0 "bench_probe0"

let bench_regular_probe1 () =
  Ocaml_usdt.probe1 "bench_probe1" 42

let bench_regular_probe2 () =
  Ocaml_usdt.probe2 "bench_probe2" 42 1234567890L

let bench_regular_probe3 () =
  Ocaml_usdt.probe3 "bench_probe3" 1 2 3

(* Fast API benchmarks - register once *)
let fast_probe0 = Ocaml_usdt.Fast.register "bench_fast_probe0"
let fast_probe1 = Ocaml_usdt.Fast.register "bench_fast_probe1"
let fast_probe2 = Ocaml_usdt.Fast.register "bench_fast_probe2"
let fast_probe3 = Ocaml_usdt.Fast.register "bench_fast_probe3"

let bench_fast_probe0 () =
  Ocaml_usdt.Fast.fire0 fast_probe0

let bench_fast_probe1 () =
  Ocaml_usdt.Fast.fire1 fast_probe1 42

let bench_fast_probe2 () =
  Ocaml_usdt.Fast.fire2 fast_probe2 42 1234567890L

let bench_fast_probe3 () =
  Ocaml_usdt.Fast.fire3 fast_probe3 1 2 3

(* Additional registered probes *)
let request_start_probe = Ocaml_usdt.Fast.register "request_start"
let request_end_probe = Ocaml_usdt.Fast.register "request_end"

let bench_fast_request_start () =
  Ocaml_usdt.Fast.fire1 request_start_probe 42

let bench_fast_request_end () =
  Ocaml_usdt.Fast.fire2 request_end_probe 42 1234567890L

(* Baseline - absolute minimum *)
let bench_baseline () = ()

let () =
  Command_unix.run (Bench.make_command [
    (* Baseline *)
    Bench.Test.create ~name:"00. baseline (no-op)" bench_baseline;

    (* Regular API *)
    Bench.Test.create ~name:"01. Regular API: probe0" bench_regular_probe0;
    Bench.Test.create ~name:"02. Regular API: probe1" bench_regular_probe1;
    Bench.Test.create ~name:"03. Regular API: probe2" bench_regular_probe2;
    Bench.Test.create ~name:"04. Regular API: probe3" bench_regular_probe3;

    (* Fast API *)
    Bench.Test.create ~name:"05. Fast API: fire0 [@@noalloc]" bench_fast_probe0;
    Bench.Test.create ~name:"06. Fast API: fire1 [@untagged]" bench_fast_probe1;
    Bench.Test.create ~name:"07. Fast API: fire2 [@untagged][@unboxed]" bench_fast_probe2;
    Bench.Test.create ~name:"08. Fast API: fire3 [@untagged]" bench_fast_probe3;

    (* Additional registered probes *)
    Bench.Test.create ~name:"09. Fast API: request_start" bench_fast_request_start;
    Bench.Test.create ~name:"10. Fast API: request_end" bench_fast_request_end;
  ])
