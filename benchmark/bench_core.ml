(* Benchmarks for new unified USDT API *)

open Core
open Core_bench

(* Register probes once *)
let probe0 = Ocaml_usdt.register "bench_probe0"
let probe1 = Ocaml_usdt.register "bench_probe1"
let probe2 = Ocaml_usdt.register "bench_probe2"
let probe3 = Ocaml_usdt.register "bench_probe3"
let probe4 = Ocaml_usdt.register "bench_probe4"
let probe5 = Ocaml_usdt.register "bench_probe5"
let probe6 = Ocaml_usdt.register "bench_probe6"
let lazy_probe1 = Ocaml_usdt.register "bench_lazy1"
let lazy_probe_variadic = Ocaml_usdt.register "bench_lazy_variadic"
let enabled_probe = Ocaml_usdt.register "bench_enabled"

(* Baseline - no probe *)
let bench_baseline () =
  ()

(* Direct API - simple int probes *)
let bench_fire () =
  Ocaml_usdt.fire probe0

let bench_fire1 () =
  Ocaml_usdt.fire1 probe1 42

let bench_fire2 () =
  Ocaml_usdt.fire2 probe2 42 123

let bench_fire3 () =
  Ocaml_usdt.fire3 probe3 1 2 3

let bench_fire4 () =
  Ocaml_usdt.fire4 probe4 1 2 3 4

let bench_fire5 () =
  Ocaml_usdt.fire5 probe5 1 2 3 4 5

let bench_fire6 () =
  Ocaml_usdt.fire6 probe6 1 2 3 4 5 6

(* Lazy API - disabled probes (common case) *)
let bench_fire_lazy_int_disabled () =
  Ocaml_usdt.fire_lazy lazy_probe1 (fun () -> [Ocaml_usdt.I 42])

let bench_fire_lazy_variadic_disabled () =
  Ocaml_usdt.fire_lazy lazy_probe_variadic (fun () ->
    [ Ocaml_usdt.I 42
    ; Ocaml_usdt.I64 1234567890L
    ; Ocaml_usdt.S "hello"
    ])

let bench_fire_lazy_string_disabled () =
  Ocaml_usdt.fire_lazy lazy_probe1 (fun () -> [Ocaml_usdt.S "hello world"])

(* Expensive computation with Direct vs Lazy (when disabled) *)
let expensive_computation () =
  let sum = ref 0 in
  for i = 0 to 99 do
    sum := !sum + i
  done;
  !sum

let bench_direct_expensive () =
  Ocaml_usdt.fire1 probe1 (expensive_computation ())

let bench_lazy_expensive () =
  Ocaml_usdt.fire_lazy lazy_probe1 (fun () -> [Ocaml_usdt.I (expensive_computation ())])

(* Enabled checks *)
let bench_is_enabled () =
  ignore (Ocaml_usdt.is_enabled enabled_probe)

(* Provider configuration *)
let bench_set_provider () =
  Ocaml_usdt.set_provider "bench"

let bench_get_provider () =
  ignore (Ocaml_usdt.get_provider ())

let bench_probe_name () =
  ignore (Ocaml_usdt.probe_name probe1)

let () =
  Command_unix.run (Bench.make_command [
    Bench.Test.create ~name:"baseline (no-op)" bench_baseline;
    Bench.Test.create_group ~name:"Direct API (int only)" [
      Bench.Test.create ~name:"fire (0 args)" bench_fire;
      Bench.Test.create ~name:"fire1 (1 int)" bench_fire1;
      Bench.Test.create ~name:"fire2 (2 ints)" bench_fire2;
      Bench.Test.create ~name:"fire3 (3 ints)" bench_fire3;
      Bench.Test.create ~name:"fire4 (4 ints)" bench_fire4;
      Bench.Test.create ~name:"fire5 (5 ints)" bench_fire5;
      Bench.Test.create ~name:"fire6 (6 ints)" bench_fire6;
    ];
    Bench.Test.create_group ~name:"Lazy API (disabled - common case)" [
      Bench.Test.create ~name:"fire_lazy (1 int)" bench_fire_lazy_int_disabled;
      Bench.Test.create ~name:"fire_lazy (variadic 3 args)" bench_fire_lazy_variadic_disabled;
      Bench.Test.create ~name:"fire_lazy (1 string)" bench_fire_lazy_string_disabled;
    ];
    Bench.Test.create_group ~name:"Direct vs Lazy (expensive arg)" [
      Bench.Test.create ~name:"Direct (always computes)" bench_direct_expensive;
      Bench.Test.create ~name:"Lazy (skips when disabled)" bench_lazy_expensive;
    ];
    Bench.Test.create_group ~name:"Utilities" [
      Bench.Test.create ~name:"is_enabled" bench_is_enabled;
      Bench.Test.create ~name:"probe_name" bench_probe_name;
      Bench.Test.create ~name:"set_provider" bench_set_provider;
      Bench.Test.create ~name:"get_provider" bench_get_provider;
    ];
  ])
