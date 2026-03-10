(* test_gc.ml - Simple program to trigger GC events for testing USDT probes *)

let rec create_garbage n =
  if n <= 0 then ()
  else begin
    (* Allocate in minor heap *)
    let _ = Array.make 100 0 in
    let _ = List.init 50 (fun i -> i * 2) in
    create_garbage (n - 1)
  end

let create_large_array () =
  (* This will allocate in major heap and potentially trigger GC *)
  let arr = Array.make 100000 0.0 in
  Array.fill arr 0 (Array.length arr) 1.0;
  arr

let () =
  Printf.printf "Starting GC stress test...\n%!";

  (* Trigger minor GCs *)
  Printf.printf "Phase 1: Creating garbage to trigger minor GCs\n%!";
  for i = 1 to 10 do
    create_garbage 1000;
    if i mod 3 = 0 then begin
      Printf.printf "  Iteration %d: Forcing GC...\n%!" i;
      Gc.minor ()
    end
  done;

  (* Trigger major GC *)
  Printf.printf "\nPhase 2: Creating large objects to trigger major GC\n%!";
  let large_arrays = ref [] in
  for i = 1 to 5 do
    large_arrays := create_large_array () :: !large_arrays;
    Printf.printf "  Created large array %d\n%!" i;
  done;

  (* Force a major GC *)
  Printf.printf "\nPhase 3: Forcing major GC\n%!";
  Gc.major ();

  (* Create more garbage to see counters *)
  Printf.printf "\nPhase 4: Final allocation burst\n%!";
  create_garbage 5000;

  Printf.printf "\nTest complete!\n%!";
  Printf.printf "Heap stats:\n%!";
  let stats = Gc.stat () in
  Printf.printf "  Minor words: %f\n" stats.minor_words;
  Printf.printf "  Promoted words: %f\n" stats.promoted_words;
  Printf.printf "  Major words: %f\n" stats.major_words;
  Printf.printf "  Minor collections: %d\n" stats.minor_collections;
  Printf.printf "  Major collections: %d\n" stats.major_collections
