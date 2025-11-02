(* Benchmarks for core USDT probes *)

open Core
open Core_bench

(* Baseline - no probe *)
let bench_baseline () =
  ()

(* Simple probes *)
let bench_probe0 () =
  Ocaml_usdt.probe0 "bench_probe0"

let bench_probe1 () =
  Ocaml_usdt.probe1 "bench_probe1" 42

let bench_probe2 () =
  Ocaml_usdt.probe2 "bench_probe2" 42 1234567890L

let bench_probe3 () =
  Ocaml_usdt.probe3 "bench_probe3" 1 2 3

let bench_probe4 () =
  Ocaml_usdt.probe4 "bench_probe4" 1 2 3 4

let bench_probe5 () =
  Ocaml_usdt.probe5 "bench_probe5" 1 2 3 4 5

let bench_probe6 () =
  Ocaml_usdt.probe6 "bench_probe6" 1 2 3 4 5 6789L

(* String probes *)
let bench_probe_string_short () =
  Ocaml_usdt.probe_string "bench_string" "hello"

let bench_probe_string_medium () =
  let str = String.make 100 'x' in
  fun () -> Ocaml_usdt.probe_string "bench_string" str

let bench_probe_string_long () =
  let str = String.make 1000 'x' in
  fun () -> Ocaml_usdt.probe_string "bench_string" str

let bench_probe_string2 () =
  Ocaml_usdt.probe_string2 "bench_string2" "hello" "world"

let bench_probe_int_string () =
  Ocaml_usdt.probe_int_string "bench_int_string" 42 "answer"

(* Enabled checks *)
let bench_is_enabled () =
  ignore (Ocaml_usdt.is_enabled "bench_enabled")

(* Lazy evaluation *)
let bench_lazy_probe1_disabled () =
  Ocaml_usdt.Lazy.probe1 "bench_lazy1" (fun () -> 42)

let bench_lazy_probe2_disabled () =
  Ocaml_usdt.Lazy.probe2 "bench_lazy2"
    (fun () -> 42)
    (fun () -> 1234567890L)

(* Provider configuration *)
let bench_set_provider () =
  Ocaml_usdt.set_provider "bench"

let bench_get_provider () =
  ignore (Ocaml_usdt.get_provider ())

let () =
  Command_unix.run (Bench.make_command [
    Bench.Test.create ~name:"baseline (no-op)" bench_baseline;

    Bench.Test.create ~name:"probe0" bench_probe0;
    Bench.Test.create ~name:"probe1 (int)" bench_probe1;
    Bench.Test.create ~name:"probe2 (int,int64)" bench_probe2;
    Bench.Test.create ~name:"probe3 (3×int)" bench_probe3;
    Bench.Test.create ~name:"probe4 (4×int)" bench_probe4;
    Bench.Test.create ~name:"probe5 (5×int)" bench_probe5;
    Bench.Test.create ~name:"probe6 (5×int,int64)" bench_probe6;

    Bench.Test.create ~name:"probe_string (5 chars)" bench_probe_string_short;
    Bench.Test.create ~name:"probe_string (100 chars)" (bench_probe_string_medium ());
    Bench.Test.create ~name:"probe_string (1000 chars)" (bench_probe_string_long ());
    Bench.Test.create ~name:"probe_string2 (2 strings)" bench_probe_string2;
    Bench.Test.create ~name:"probe_int_string" bench_probe_int_string;

    Bench.Test.create ~name:"is_enabled" bench_is_enabled;

    Bench.Test.create ~name:"Lazy.probe1 (disabled)" bench_lazy_probe1_disabled;
    Bench.Test.create ~name:"Lazy.probe2 (disabled)" bench_lazy_probe2_disabled;

    Bench.Test.create ~name:"set_provider" bench_set_provider;
    Bench.Test.create ~name:"get_provider" bench_get_provider;
  ])
