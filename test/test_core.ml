(* Tests for new unified USDT API *)

(* Register probes once at module initialization *)
let probe0 = Ocaml_usdt.register "test_probe0"
let probe1 = Ocaml_usdt.register "test_probe1"
let probe2 = Ocaml_usdt.register "test_probe2"
let probe3 = Ocaml_usdt.register "test_probe3"
let probe4 = Ocaml_usdt.register "test_probe4"
let probe5 = Ocaml_usdt.register "test_probe5"
let probe6 = Ocaml_usdt.register "test_probe6"
let lazy_probe1 = Ocaml_usdt.register "test_lazy1"
let lazy_probe_variadic = Ocaml_usdt.register "test_lazy_variadic"
let enabled_probe = Ocaml_usdt.register "test_enabled"

let test_fire () =
  Printf.printf "Test: fire (no args)... ";
  Ocaml_usdt.fire probe0;
  Printf.printf "OK\n%!"

let test_fire1 () =
  Printf.printf "Test: fire1... ";
  Ocaml_usdt.fire1 probe1 42;
  Printf.printf "OK\n%!"

let test_fire2 () =
  Printf.printf "Test: fire2... ";
  Ocaml_usdt.fire2 probe2 42 123;
  Printf.printf "OK\n%!"

let test_fire3 () =
  Printf.printf "Test: fire3... ";
  Ocaml_usdt.fire3 probe3 1 2 3;
  Printf.printf "OK\n%!"

let test_fire4 () =
  Printf.printf "Test: fire4... ";
  Ocaml_usdt.fire4 probe4 1 2 3 4;
  Printf.printf "OK\n%!"

let test_fire5 () =
  Printf.printf "Test: fire5... ";
  Ocaml_usdt.fire5 probe5 1 2 3 4 5;
  Printf.printf "OK\n%!"

let test_fire6 () =
  Printf.printf "Test: fire6... ";
  Ocaml_usdt.fire6 probe6 1 2 3 4 5 6;
  Printf.printf "OK\n%!"

let test_is_enabled () =
  Printf.printf "Test: is_enabled... ";
  let enabled = Ocaml_usdt.is_enabled enabled_probe in
  Printf.printf "%s\n%!" (if enabled then "ENABLED" else "DISABLED")

let test_fire_lazy_int () =
  Printf.printf "Test: fire_lazy (single int)... ";
  let computation_ran = ref false in
  Ocaml_usdt.fire_lazy lazy_probe1 (fun () ->
    computation_ran := true;
    [Ocaml_usdt.I 42]
  );
  if !computation_ran then
    Printf.printf "OK (computation ran - probe enabled)\n%!"
  else
    Printf.printf "OK (computation skipped - probe disabled)\n%!"

let test_fire_lazy_variadic () =
  Printf.printf "Test: fire_lazy (variadic)... ";
  Ocaml_usdt.fire_lazy lazy_probe_variadic (fun () ->
    [ Ocaml_usdt.I 42
    ; Ocaml_usdt.I64 12345L
    ; Ocaml_usdt.S "hello world"
    ]
  );
  Printf.printf "OK\n%!"

let test_fire_lazy_string () =
  Printf.printf "Test: fire_lazy (string)... ";
  let string_probe = Ocaml_usdt.register "test_lazy_string" in
  Ocaml_usdt.fire_lazy string_probe (fun () ->
    [Ocaml_usdt.S "expensive string"]
  );
  Printf.printf "OK\n%!"

let test_fire_lazy_int64 () =
  Printf.printf "Test: fire_lazy (int64)... ";
  let int64_probe = Ocaml_usdt.register "test_lazy_int64" in
  Ocaml_usdt.fire_lazy int64_probe (fun () ->
    [Ocaml_usdt.I64 (Int64.of_float (Unix.gettimeofday () *. 1e9))]
  );
  Printf.printf "OK\n%!"

let test_provider () =
  Printf.printf "Test: provider configuration... ";
  let default_provider = Ocaml_usdt.get_provider () in
  Printf.printf "default=%s, " default_provider;

  Ocaml_usdt.set_provider "test_provider";
  let new_provider = Ocaml_usdt.get_provider () in
  Printf.printf "after set=%s, " new_provider;

  Ocaml_usdt.set_provider "ocaml_app";
  Printf.printf "OK\n%!"

let test_probe_name () =
  Printf.printf "Test: probe_name... ";
  let name = Ocaml_usdt.probe_name probe1 in
  Printf.printf "name=%s " name;
  Printf.printf "OK\n%!"

let () =
  Printf.printf "=== New Unified USDT API Tests ===\n";
  Printf.printf "PID: %d\n\n" (Unix.getpid ());

  test_fire ();
  test_fire1 ();
  test_fire2 ();
  test_fire3 ();
  test_fire4 ();
  test_fire5 ();
  test_fire6 ();
  test_is_enabled ();
  test_fire_lazy_int ();
  test_fire_lazy_variadic ();
  test_fire_lazy_string ();
  test_fire_lazy_int64 ();
  test_provider ();
  test_probe_name ();

  Printf.printf "\nAll tests passed!\n%!"
