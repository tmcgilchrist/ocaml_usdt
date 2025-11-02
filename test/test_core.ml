(* Tests for core USDT functionality *)

let test_probe0 () =
  Printf.printf "Test: probe0... ";
  Ocaml_usdt.probe0 "test_probe0";
  Printf.printf "OK\n%!"

let test_probe1 () =
  Printf.printf "Test: probe1... ";
  Ocaml_usdt.probe1 "test_probe1" 42;
  Printf.printf "OK\n%!"

let test_probe2 () =
  Printf.printf "Test: probe2... ";
  Ocaml_usdt.probe2 "test_probe2" 42 12345L;
  Printf.printf "OK\n%!"

let test_probe3 () =
  Printf.printf "Test: probe3... ";
  Ocaml_usdt.probe3 "test_probe3" 1 2 3;
  Printf.printf "OK\n%!"

let test_probe4 () =
  Printf.printf "Test: probe4... ";
  Ocaml_usdt.probe4 "test_probe4" 1 2 3 4;
  Printf.printf "OK\n%!"

let test_probe5 () =
  Printf.printf "Test: probe5... ";
  Ocaml_usdt.probe5 "test_probe5" 1 2 3 4 5;
  Printf.printf "OK\n%!"

let test_probe6 () =
  Printf.printf "Test: probe6... ";
  Ocaml_usdt.probe6 "test_probe6" 1 2 3 4 5 6789L;
  Printf.printf "OK\n%!"

let test_probe_string () =
  Printf.printf "Test: probe_string... ";
  Ocaml_usdt.probe_string "test_string" "hello world";
  Printf.printf "OK\n%!"

let test_probe_string2 () =
  Printf.printf "Test: probe_string2... ";
  Ocaml_usdt.probe_string2 "test_string2" "hello" "world";
  Printf.printf "OK\n%!"

let test_probe_int_string () =
  Printf.printf "Test: probe_int_string... ";
  Ocaml_usdt.probe_int_string "test_int_string" 42 "answer";
  Printf.printf "OK\n%!"

let test_is_enabled () =
  Printf.printf "Test: is_enabled... ";
  let enabled = Ocaml_usdt.is_enabled "test_enabled" in
  Printf.printf "%s\n%!" (if enabled then "ENABLED" else "DISABLED")

let test_lazy_probe1 () =
  Printf.printf "Test: Lazy.probe1... ";
  let computation_ran = ref false in
  Ocaml_usdt.Lazy.probe1 "test_lazy1" (fun () ->
    computation_ran := true;
    42
  );
  if !computation_ran then
    Printf.printf "OK (computation ran - probe enabled)\n%!"
  else
    Printf.printf "OK (computation skipped - probe disabled)\n%!"

let test_lazy_probe2 () =
  Printf.printf "Test: Lazy.probe2... ";
  Ocaml_usdt.Lazy.probe2 "test_lazy2"
    (fun () -> 42)
    (fun () -> 12345L);
  Printf.printf "OK\n%!"

let test_lazy_probe_string () =
  Printf.printf "Test: Lazy.probe_string... ";
  Ocaml_usdt.Lazy.probe_string "test_lazy_string"
    (fun () -> "expensive string");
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

let () =
  Printf.printf "=== Core USDT Tests ===\n";
  Printf.printf "PID: %d\n\n" (Unix.getpid ());

  test_probe0 ();
  test_probe1 ();
  test_probe2 ();
  test_probe3 ();
  test_probe4 ();
  test_probe5 ();
  test_probe6 ();
  test_probe_string ();
  test_probe_string2 ();
  test_probe_int_string ();
  test_is_enabled ();
  test_lazy_probe1 ();
  test_lazy_probe2 ();
  test_lazy_probe_string ();
  test_provider ();

  Printf.printf "\nAll tests passed!\n%!"
