(* Comprehensive benchmark comparing ALL USDT API variants:
   - Regular API (v1): Ocaml_usdt.probe*
   - Fast API (v1): Ocaml_usdt.Fast.*
   - V2 API: Ocaml_usdt.V2.* (direct arguments)
   - V2_closure API: Ocaml_usdt_v2_closure.* (closure arguments)

   Key question: Does V2_closure maintain V2 performance while adding safety?
*)

open Core_bench

(* === Baseline === *)
let bench_baseline () = ()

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

(* === V2 API (direct arguments) === *)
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

(* === V2_closure API (closure arguments) === *)
let v2c_probe0 = Ocaml_usdt.V2_closure.register "bench_v2c_probe0"
let v2c_probe1 = Ocaml_usdt.V2_closure.register "bench_v2c_probe1"
let v2c_probe2 = Ocaml_usdt.V2_closure.register "bench_v2c_probe2"
let v2c_probe_string = Ocaml_usdt.V2_closure.register "bench_v2c_string"

let bench_v2c_probe0 () =
  Ocaml_usdt.V2_closure.fire0 v2c_probe0

let bench_v2c_probe1 () =
  Ocaml_usdt.V2_closure.fire1 v2c_probe1 (fun () -> 42)

let bench_v2c_probe2 () =
  Ocaml_usdt.V2_closure.fire2 v2c_probe2 (fun () -> 42) (fun () -> 1234567890L)

let bench_v2c_probe_string () =
  Ocaml_usdt.V2_closure.fire_string v2c_probe_string (fun () -> "test_string")

(* === Expensive computation tests === *)

(* Simple computation to test closure overhead *)
let expensive_int () =
  let rec fib n = if n <= 1 then n else fib (n-1) + fib (n-2) in
  fib 10  (* ~89 - takes ~1-2 microseconds *)

let expensive_string () =
  String.concat "" (List.init 100 (fun i -> string_of_int i))

(* V2: Always evaluates expensive computation *)
let bench_v2_expensive_int () =
  Ocaml_usdt.V2.fire1 v2_probe1 (expensive_int ())

let bench_v2_expensive_string () =
  Ocaml_usdt.V2.fire_string v2_probe_string (expensive_string ())

(* V2_closure: Only evaluates if probe enabled (it's not, so closure is skipped) *)
let bench_v2c_expensive_int () =
  Ocaml_usdt.V2_closure.fire1 v2c_probe1 expensive_int

let bench_v2c_expensive_string () =
  Ocaml_usdt.V2_closure.fire_string v2c_probe_string expensive_string

let () =
  Command_unix.run (Bench.make_command [
    (* Baseline *)
    Bench.Test.create ~name:"00. Baseline (no-op)" bench_baseline;

    (* Regular API (v1) *)
    Bench.Test.create ~name:"01. Regular: probe0" bench_regular_probe0;
    Bench.Test.create ~name:"02. Regular: probe1" bench_regular_probe1;
    Bench.Test.create ~name:"03. Regular: probe2" bench_regular_probe2;
    Bench.Test.create ~name:"04. Regular: probe_string" bench_regular_probe_string;

    (* Fast API (v1) *)
    Bench.Test.create ~name:"05. Fast: fire0" bench_fast_probe0;
    Bench.Test.create ~name:"06. Fast: fire1" bench_fast_probe1;
    Bench.Test.create ~name:"07. Fast: fire2" bench_fast_probe2;

    (* V2 API (direct) *)
    Bench.Test.create ~name:"08. V2: fire0" bench_v2_probe0;
    Bench.Test.create ~name:"09. V2: fire1" bench_v2_probe1;
    Bench.Test.create ~name:"10. V2: fire2" bench_v2_probe2;
    Bench.Test.create ~name:"11. V2: fire_string" bench_v2_probe_string;

    (* V2_closure API (closures) *)
    Bench.Test.create ~name:"12. V2_closure: fire0" bench_v2c_probe0;
    Bench.Test.create ~name:"13. V2_closure: fire1 (simple)" bench_v2c_probe1;
    Bench.Test.create ~name:"14. V2_closure: fire2 (simple)" bench_v2c_probe2;
    Bench.Test.create ~name:"15. V2_closure: fire_string (simple)" bench_v2c_probe_string;

    (* Expensive computation comparison *)
    Bench.Test.create ~name:"16. V2: fire1 (expensive - ALWAYS runs)" bench_v2_expensive_int;
    Bench.Test.create ~name:"17. V2_closure: fire1 (expensive - skipped!)" bench_v2c_expensive_int;
    Bench.Test.create ~name:"18. V2: fire_string (expensive - ALWAYS runs)" bench_v2_expensive_string;
    Bench.Test.create ~name:"19. V2_closure: fire_string (expensive - skipped!)" bench_v2c_expensive_string;
  ])
