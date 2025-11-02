(* HTTP server with JSON USDT probes for complex types *)

open Lwt.Infix

(* Define complex types with JSON serialization *)
type user = {
  id: int;
  name: string;
  email: string;
} [@@deriving yojson]

type request_headers = (string * string) list [@@deriving yojson]

type http_request = {
  request_id: int;
  timestamp: int64;
  user: user option;
  path: string;
  method_: string; [@key "method"]
  headers: request_headers;
  query_params: (string * string) list;
} [@@deriving yojson]

type response = {
  request_id: int;
  status: int;
  duration_ns: int64;
  body_size: int;
  cache_hit: bool;
} [@@deriving yojson]

type error_detail = {
  request_id: int;
  error_type: string;
  message: string;
  path: string;
} [@@deriving yojson]

let get_time_ns () =
  let t = Unix.gettimeofday () in
  Int64.of_float (t *. 1_000_000_000.)

(* Create reusable probe functions *)
let probe_request = Usdt_json.make_probe http_request_to_yojson "http_request"
let probe_response = Usdt_json.make_probe response_to_yojson "http_response"
let probe_error = Usdt_json.make_probe error_detail_to_yojson "http_error"

(* Simulated user database *)
let users = [
  { id = 1; name = "Alice"; email = "alice@example.com" };
  { id = 2; name = "Bob"; email = "bob@example.com" };
  { id = 3; name = "Charlie"; email = "charlie@example.com" };
]

let request_counter = ref 0

let extract_user_from_headers headers =
  match Cohttp.Header.get headers "X-User-ID" with
  | Some id_str ->
      (try
        let id = int_of_string id_str in
        List.find_opt (fun u -> u.id = id) users
      with _ -> None)
  | None -> None

let handle_request _conn req body =
  let req_id = incr request_counter; !request_counter in
  let start = get_time_ns () in
  let uri = Cohttp.Request.uri req in
  let path = Uri.path uri in
  let meth = Cohttp.Request.meth req in
  let headers = Cohttp.Request.headers req in

  (* Extract headers as list *)
  let header_list = Cohttp.Header.to_list headers in
  let query_params = Uri.query uri |> List.map (fun (k, vs) ->
    (k, String.concat "," vs)
  ) in

  (* Build request record *)
  let user = extract_user_from_headers headers in
  let request_record = {
    request_id = req_id;
    timestamp = start;
    user;
    path;
    method_ = Cohttp.Code.string_of_method meth;
    headers = header_list;
    query_params;
  } in

  (* Fire JSON probe with complex request type *)
  probe_request request_record;

  (* Process request *)
  let%lwt response_body, status, cache_hit = match path with
    | "/health" ->
        Lwt.return ("OK", `OK, false)

    | "/api/users" when meth = `GET ->
        let json = Yojson.Safe.to_string (`List (List.map user_to_yojson users)) in
        Lwt.return (json, `OK, true)

    | "/api/users" when meth = `POST ->
        let%lwt body_str = Cohttp_lwt.Body.to_string body in
        (* Fire probe with POST body as JSON *)
        Usdt_json.probe_string "post_body" body_str;
        let new_user = {
          id = List.length users + 1;
          name = "New User";
          email = "new@example.com";
        } in
        Lwt.return (Yojson.Safe.to_string (user_to_yojson new_user), `Created, false)

    | "/api/expensive" ->
        (* Demonstrate lazy evaluation for expensive operation *)
        Usdt_json.Lazy.probe "expensive_operation"
          (fun () ->
            (* Only computed if probe is enabled *)
            let%lwt () = Lwt_unix.sleep 0.2 in
            Lwt.return {
              request_id = req_id;
              timestamp = get_time_ns ();
              user = Some { id = 999; name = "Expensive"; email = "exp@example.com" };
              path;
              method_ = "GET";
              headers = [];
              query_params = [];
            })
          http_request_to_yojson;
        let%lwt () = Lwt_unix.sleep 0.2 in
        Lwt.return ("Expensive computation done", `OK, false)

    | _ ->
        let error = {
          request_id = req_id;
          error_type = "NotFound";
          message = "Endpoint not found";
          path;
        } in
        probe_error error;
        Lwt.return ("Not found", `Not_found, false)
  in

  let duration = Int64.sub (get_time_ns ()) start in
  let status_code = Cohttp.Code.code_of_status status in
  let body_size = String.length response_body in

  (* Fire response probe with complex type *)
  let response_record = {
    request_id = req_id;
    status = status_code;
    duration_ns = duration;
    body_size;
    cache_hit;
  } in
  probe_response response_record;

  (* Log to console *)
  Printf.printf "%s %s -> %d (%Ld ns, %d bytes, cache:%b)\n%!"
    (Cohttp.Code.string_of_method meth) path status_code duration body_size cache_hit;

  Cohttp_lwt_unix.Server.respond_string ~status ~body:response_body ()

let start_server port =
  let callback = handle_request in
  let server = Cohttp_lwt_unix.Server.make ~callback () in

  Printf.printf "=== HTTP Server with JSON USDT Probes ===\n";
  Printf.printf "PID: %d\n" (Unix.getpid ());
  Printf.printf "Server starting on http://localhost:%d\n\n" port;

  Printf.printf "Endpoints:\n";
  Printf.printf "  GET  http://localhost:%d/health\n" port;
  Printf.printf "  GET  http://localhost:%d/api/users\n" port;
  Printf.printf "  POST http://localhost:%d/api/users -d '{\"name\":\"test\"}'\n" port;
  Printf.printf "  GET  http://localhost:%d/api/expensive\n\n" port;

  Printf.printf "Include User-ID header:\n";
  Printf.printf "  curl -H 'X-User-ID: 1' http://localhost:%d/api/users\n\n" port;

  Printf.printf "Trace JSON probes:\n";
  Printf.printf "  sudo bpftrace -e '\n";
  Printf.printf "    usdt:./complex.exe:ocaml_app:probe__json {\n";
  Printf.printf "      printf(\"%%s: %%s\\\\n\", str(arg0), str(arg1));\n";
  Printf.printf "    }' -p %d\n\n" (Unix.getpid ());

  Printf.printf "Or pipe through jq for pretty JSON:\n";
  Printf.printf "  sudo bpftrace -e '\n";
  Printf.printf "    usdt:./complex.exe:ocaml_app:probe__json /str(arg0) == \"http_request\"/ {\n";
  Printf.printf "      printf(\"%%s\\\\n\", str(arg1));\n";
  Printf.printf "    }' -p %d | jq .\n\n%!" (Unix.getpid ());

  (* Fire server start probe with simple type *)
  Ocaml_usdt.probe1 "server_start" port;

  Cohttp_lwt_unix.Server.create ~mode:(`TCP (`Port port)) server

let () =
  let port = 8080 in
  Lwt_main.run (start_server port)
