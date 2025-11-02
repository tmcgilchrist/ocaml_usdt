(* Simple example demonstrating basic USDT probes *)

let get_time_ns () =
  let t = Unix.gettimeofday () in
  Int64.of_float (t *. 1_000_000_000.)

let () =
  Printf.printf "=== Simple USDT Probe Example ===\n";
  Printf.printf "PID: %d\n%!" (Unix.getpid ());
  Printf.printf "\nWaiting 3 seconds for tracer attachment...\n%!";
  Printf.printf "Run: sudo bpftrace -l 'usdt:./example.exe:ocaml_app:*'\n";
  Printf.printf "Or:  sudo bpftrace -e 'usdt:./example.exe:ocaml_app:* { printf(\"%%s\\\\n\", probe); }' -c ./example.exe\n\n%!";

  Unix.sleep 3;

  Printf.printf "Starting...\n%!";

  (* Fire probe with no arguments *)
  Ocaml_usdt.probe0 "app_start";
  Printf.printf "Fired: app_start\n%!";

  (* Fire probe with single argument *)
  Ocaml_usdt.probe1 "process_id" (Unix.getpid ());
  Printf.printf "Fired: process_id %d\n%!" (Unix.getpid ());

  (* Loop with timing probes *)
  Printf.printf "\nRunning 10 iterations with probes...\n%!";
  for i = 0 to 9 do
    let start = get_time_ns () in

    (* Simulate some work *)
    Unix.sleepf 0.1;

    let duration = Int64.sub (get_time_ns ()) start in

    (* Fire probe with iteration and duration *)
    Ocaml_usdt.probe2 "iteration" i duration;

    Printf.printf "  Iteration %d: %Ld ns\n%!" i duration
  done;

  (* String probe *)
  Ocaml_usdt.probe_string "status" "completed";
  Printf.printf "\nFired: status = \"completed\"\n%!";

  (* Multiple arguments *)
  Ocaml_usdt.probe3 "final_stats" 10 100 200;
  Printf.printf "Fired: final_stats (10, 100, 200)\n%!";

  (* End probe *)
  Ocaml_usdt.probe0 "app_end";
  Printf.printf "\nFired: app_end\n";
  Printf.printf "Done!\n%!"
