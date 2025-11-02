(* Realistic HTTP server with USDT probes using Cohttp *)

open Lwt.Infix

let get_time_ns () =
  let t = Unix.gettimeofday () in
  Int64.of_float (t *. 1_000_000_000.)

(* Request counter for unique IDs *)
let request_counter = ref 0

let handle_request _conn req body =
  let req_id = incr request_counter; !request_counter in
  let start = get_time_ns () in
  let path = Cohttp.Request.uri req |> Uri.path in
  let meth = Cohttp.Request.meth req in

  (* Fire request start probe *)
  Ocaml_usdt.probe_int_string "request_start" req_id path;

  (* Process request based on path *)
  let%lwt response_body, status = match path with
    | "/health" ->
        Lwt.return ("OK", `OK)
    | "/api/users" when meth = `GET ->
        let json = {|{"users": [{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}]}|} in
        Lwt.return (json, `OK)
    | "/api/users" when meth = `POST ->
        let%lwt body_str = Cohttp_lwt.Body.to_string body in
        Ocaml_usdt.probe_string "post_body" body_str;
        Lwt.return ({|{"status": "created", "id": 3}|}, `Created)
    | "/slow" ->
        (* Simulate slow endpoint *)
        let%lwt () = Lwt_unix.sleep 0.5 in
        Lwt.return ("Slow response", `OK)
    | _ ->
        Ocaml_usdt.probe_int_string "not_found" req_id path;
        Lwt.return ("Not found", `Not_found)
  in

  let duration = Int64.sub (get_time_ns ()) start in
  let status_code = Cohttp.Code.code_of_status status in

  (* Fire request end probe *)
  Ocaml_usdt.probe3 "request_end" req_id (Int64.to_int duration) status_code;

  (* Log request *)
  Printf.printf "%s %s -> %d (%Ld ns)\n%!"
    (Cohttp.Code.string_of_method meth) path status_code duration;

  (* Fire error probe if 4xx or 5xx *)
  if status_code >= 400 then begin
    Ocaml_usdt.probe_int_string "http_error" req_id
      (Printf.sprintf "%d %s" status_code path)
  end;

  Cohttp_lwt_unix.Server.respond_string ~status ~body:response_body ()

let start_server port =
  let callback = handle_request in
  let server = Cohttp_lwt_unix.Server.make ~callback () in

  Printf.printf "=== HTTP Server with USDT Probes ===\n";
  Printf.printf "PID: %d\n" (Unix.getpid ());
  Printf.printf "Server starting on http://localhost:%d\n\n" port;
  Printf.printf "Endpoints:\n";
  Printf.printf "  GET  http://localhost:%d/health\n" port;
  Printf.printf "  GET  http://localhost:%d/api/users\n" port;
  Printf.printf "  POST http://localhost:%d/api/users\n" port;
  Printf.printf "  GET  http://localhost:%d/slow\n\n" port;
  Printf.printf "Trace with:\n";
  Printf.printf "  sudo bpftrace -e '\n";
  Printf.printf "    usdt:./server.exe:ocaml_app:request__* {\n";
  Printf.printf "      printf(\"%%s\\\\n\", probe);\n";
  Printf.printf "    }' -p %d\n\n%!" (Unix.getpid ());

  (* Fire server start probe *)
  Ocaml_usdt.probe1 "server_start" port;

  Cohttp_lwt_unix.Server.create ~mode:(`TCP (`Port port)) server

let () =
  let port = 8080 in
  Lwt_main.run (start_server port)
