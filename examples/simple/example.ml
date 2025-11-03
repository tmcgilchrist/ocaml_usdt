(* Simple example demonstrating new unified USDT API *)

(* Register probes once at module initialization *)
let app_start_probe = Ocaml_usdt.register "app_start"
let process_id_probe = Ocaml_usdt.register "process_id"
let iteration_probe = Ocaml_usdt.register "iteration"
let status_probe = Ocaml_usdt.register "status"
let final_stats_probe = Ocaml_usdt.register "final_stats"
let app_end_probe = Ocaml_usdt.register "app_end"

let get_time_ns () =
  let t = Unix.gettimeofday () in
  Int64.of_float (t *. 1_000_000_000.)

let () =
  Printf.printf "=== Simple USDT Probe Example (New API) ===\n";
  Printf.printf "PID: %d\n%!" (Unix.getpid ());
  Printf.printf "\nWaiting 3 seconds for tracer attachment...\n%!";
  Printf.printf "Run: sudo bpftrace -l 'usdt:./example.exe:ocaml_app:*'\n";
  Printf.printf "Or:  sudo bpftrace -e 'usdt:./example.exe:ocaml_app:* { printf(\"%%s\\\\n\", probe); }' -c ./example.exe\n\n%!";

  Unix.sleep 3;

  Printf.printf "Starting...\n%!";

  (* Fire probe with no arguments *)
  Ocaml_usdt.fire app_start_probe;
  Printf.printf "Fired: app_start\n%!";

  (* Fire probe with single argument *)
  Ocaml_usdt.fire1 process_id_probe (Unix.getpid ());
  Printf.printf "Fired: process_id %d\n%!" (Unix.getpid ());

  (* Loop with timing probes - using fire_lazy for int64 *)
  Printf.printf "\nRunning 10 iterations with probes...\n%!";
  for i = 0 to 9 do
    let start = get_time_ns () in

    (* Simulate some work *)
    Unix.sleepf 0.1;

    let duration = Int64.sub (get_time_ns ()) start in

    (* Fire probe with iteration (int) and duration (int64) using lazy API *)
    Ocaml_usdt.fire_lazy iteration_probe (fun () ->
      [Ocaml_usdt.I i; Ocaml_usdt.I64 duration]
    );

    Printf.printf "  Iteration %d: %Ld ns\n%!" i duration
  done;

  (* String probe using lazy API *)
  Ocaml_usdt.fire_lazy status_probe (fun () ->
    [Ocaml_usdt.S "completed"]
  );
  Printf.printf "\nFired: status = \"completed\"\n%!";

  (* Multiple int arguments - using Direct API *)
  Ocaml_usdt.fire3 final_stats_probe 10 100 200;
  Printf.printf "Fired: final_stats (10, 100, 200)\n%!";

  (* End probe *)
  Ocaml_usdt.fire app_end_probe;
  Printf.printf "\nFired: app_end\n";
  Printf.printf "Done!\n%!"
