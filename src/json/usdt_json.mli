(** USDT probes with JSON serialization for complex OCaml types

    This module enables tracing arbitrary OCaml types through USDT probes
    by serializing them to JSON. It works with ppx_deriving_yojson to provide
    type-safe, compile-time checked serialization.

    Design philosophy:
    - Explicit serializers (no magic PPX lookup)
    - Compile-time type safety
    - Works with any serialization function
    - JSON is human-readable in traces

    Performance characteristics:
    - Serialization: ~100-5000ns depending on type complexity
    - Only happens when probe is enabled (if using Lazy module)
    - Probe firing: additional ~100-500ns when enabled

    Example usage:
    {[
      type request = {
        id: int;
        path: string;
        user: string;
      } [@@deriving yojson]
      (* Generates: request_to_yojson : request -> Yojson.Safe.t *)

      let handle_request req =
        (* Fire probe with explicit serializer *)
        Usdt_json.probe "http_request" request_to_yojson req;

        (* Or create reusable probe function *)
        let probe_request = Usdt_json.make_probe request_to_yojson "request" in
        probe_request req;

        process_request req
    ]}

    Tracing:
    {[
      # Trace JSON probes
      $ sudo bpftrace -e '
        usdt:./my_app.exe:ocaml_app:probe__json {
          printf("Probe %s: %s\\n", str(arg0), str(arg1));
        }'

      # Parse JSON in bpftrace (requires jq post-processing)
      $ sudo bpftrace -e '
        usdt:./my_app.exe:ocaml_app:probe__json {
          printf("%s\\n", str(arg1));
        }' | jq .
    ]}
*)

(** {1 Core API} *)

(** Fire probe with explicit serializer.

    @param probe_name Name of the probe (e.g., "http_request")
    @param serializer Function to convert 'a to Yojson.Safe.t
    @param value The value to serialize and probe

    Example:
    {[
      type user = { id: int; name: string } [@@deriving yojson]

      let my_user = { id = 42; name = "Alice" } in
      Usdt_json.probe "user_event" user_to_yojson my_user
    ]}
*)
val probe : string -> ('a -> Yojson.Safe.t) -> 'a -> unit

(** Fire probe with pre-serialized JSON string.
    Useful when you already have JSON or want custom serialization.

    @param probe_name Name of the probe
    @param json_string The JSON payload as a string

    Example:
    {[
      let json = "{\"id\": 42, \"name\": \"Alice\"}" in
      Usdt_json.probe_string "user_event" json
    ]}
*)
val probe_string : string -> string -> unit

(** Create a reusable probe function.

    This partially applies the serializer and probe name, creating
    a function that just takes the value to probe.

    @param serializer Serialization function
    @param probe_name Name of the probe
    @return Function that takes a value and fires the probe

    Example:
    {[
      type request = { id: int; path: string } [@@deriving yojson]

      let probe_request = Usdt_json.make_probe request_to_yojson "request" in

      (* Reuse many times *)
      probe_request req1;
      probe_request req2;
    ]}
*)
val make_probe : ('a -> Yojson.Safe.t) -> string -> ('a -> unit)

(** {1 Enablement Checks} *)

(** Check if JSON probe is enabled.
    Returns true if any tracer is listening to JSON probes.
    Use this to avoid expensive computation/serialization.

    Example:
    {[
      if Usdt_json.is_enabled "expensive_trace" then
        let expensive_data = compute_expensive () in
        Usdt_json.probe "expensive_trace" data_to_yojson expensive_data
    ]}
*)
val is_enabled : string -> bool

(** {1 Lazy Evaluation} *)

(** Conditional probe firing (only if enabled).
    Only serializes and fires if probe is actively being traced. *)
module Lazy : sig
  (** Only serialize and fire if probe is enabled.

      @param probe_name Name of the probe
      @param value_fn Function that computes the value (only called if enabled)
      @param serializer Function to serialize the value

      Example:
      {[
        Usdt_json.Lazy.probe "expensive_event"
          (fun () -> compute_expensive_data ())
          data_to_yojson
      ]}
  *)
  val probe : string -> (unit -> 'a) -> ('a -> Yojson.Safe.t) -> unit
end
