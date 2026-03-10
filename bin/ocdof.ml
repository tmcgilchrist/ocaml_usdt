(** ocdof - OCaml tool to display DOF (DTrace Object Format) sections

    Similar to readelf -n on Linux ELF systems or Rust's dusty tool,
    this displays DTrace probe information embedded in binaries. *)

open Object
open Cmdliner

let extract_dof_section buffer =
  let _header, commands = Macho.read buffer in
  let rec find_dof_in_commands = function
    | [] -> None
    | Macho.LC_SEGMENT_32 seg_lazy :: rest
    | Macho.LC_SEGMENT_64 seg_lazy :: rest -> (
        let seg = Lazy.force seg_lazy in
        let sections = seg.Macho.seg_sections in
        let dof_sec =
          Array.find_opt
            (fun sec ->
              (sec.Macho.sec_segname = "__DATA"
              || sec.Macho.sec_segname = "__DTRACE"
              || sec.Macho.sec_segname = "__TEXT")
              && (sec.Macho.sec_sectname = "__dof"
                 || sec.Macho.sec_sectname = "__dof_ocaml"))
            sections
        in
        match dof_sec with
        | Some sec -> Some (Macho.section_body buffer sec)
        | None -> find_dof_in_commands rest)
    | _ :: rest -> find_dof_in_commands rest
  in
  find_dof_in_commands commands

let list_probes dof =
  (* Find all probe sections and strtab sections *)
  let open Dof in
  let probe_secs = find_sections_by_type dof Sect_type.Probes in
  let strtab_secs = find_sections_by_type dof Sect_type.Strtab in

  (* Use first strtab if available *)
  let strtab_idx =
    match strtab_secs with
    | [] -> -1
    | _ ->
        (* Find index of first strtab in sections array *)
        let rec find_idx i =
          if i >= Array.length dof.sections then -1
          else if dof.sections.(i).sect_type = Sect_type.Strtab then i
          else find_idx (i + 1)
        in
        find_idx 0
  in

  let get_string off = get_string dof ~strtab_idx ~offset:off in

  (* Process each PROBES section *)
  List.iter
    (fun probes_sec ->
      let entsize = Unsigned.UInt32.to_int probes_sec.entsize in
      if entsize > 0 then
        let n =
          Unsigned.UInt64.to_int64 probes_sec.size |> Int64.to_int |> fun s ->
          s / entsize
        in
        let cur = Buffer.cursor dof.buffer in
        let is_64 = is_64bit dof.header in
        for i = 0 to n - 1 do
          let off =
            (Unsigned.UInt64.to_int64 probes_sec.offset |> Int64.to_int)
            + (i * entsize)
          in
          Buffer.seek cur off;
          let probe = Dof.parse_probe ~is_64 cur in
          let probe_name = get_string (Unsigned.UInt32.to_int probe.name) in
          Printf.printf "ocaml:%s\n" probe_name
        done)
    probe_secs

let json_output dof file =
  let open Dof in
  let open Yojson.Basic in

  (* Find all probe sections and strtab sections directly *)
  let probe_secs = find_sections_by_type dof Sect_type.Probes in
  let strtab_secs = find_sections_by_type dof Sect_type.Strtab in

  (* Use first strtab if available *)
  let strtab_idx =
    match strtab_secs with
    | [] -> -1
    | _ ->
        let rec find_idx i =
          if i >= Array.length dof.sections then -1
          else if dof.sections.(i).sect_type = Sect_type.Strtab then i
          else find_idx (i + 1)
        in
        find_idx 0
  in

  let get_string off = get_string dof ~strtab_idx ~offset:off in

  (* Extract all probes directly from PROBES sections *)
  let all_probes =
    List.concat_map
      (fun probes_sec ->
        let entsize = Unsigned.UInt32.to_int probes_sec.entsize in
        if entsize = 0 then []
        else
          let n =
            Unsigned.UInt64.to_int64 probes_sec.size |> Int64.to_int |> fun s ->
            s / entsize
          in
          let cur = Buffer.cursor dof.buffer in
          let is_64 = is_64bit dof.header in
          List.init n (fun i ->
              let off =
                (Unsigned.UInt64.to_int64 probes_sec.offset |> Int64.to_int)
                + (i * entsize)
              in
              Buffer.seek cur off;
              let probe = parse_probe ~is_64 cur in
              let func_name = get_string (Unsigned.UInt32.to_int probe.func) in
              let probe_name = get_string (Unsigned.UInt32.to_int probe.name) in
              `Assoc
                [
                  ("name", `String probe_name);
                  ("function", `String func_name);
                  ("address",
                   `String
                     (Printf.sprintf "0x%Lx" (Unsigned.UInt64.to_int64 probe.addr)));
                  ("nargc", `Int probe.nargc);
                  ("xargc", `Int probe.xargc);
                  ("noffs", `Int probe.noffs);
                ]))
      probe_secs
  in

  let providers_json =
    [
      `Assoc
        [
          ("name", `String "ocaml");
          ("probes", `List all_probes);
        ];
    ]
  in

  let json =
    `Assoc
      [
        ("file", `String file);
        ("dof_version", `Int (version dof.header));
        ("model", `String (Model.to_string (model dof.header)));
        ("encoding", `String (Encoding.to_string (encoding dof.header)));
        ("providers", `List providers_json);
      ]
  in

  print_endline (to_string json)

type output_mode = Pretty | List | Json

let process_file mode file =
  let buffer = Buffer.parse file in
  if Macho.is_fat buffer then
    let fat_header = Macho.read_fat buffer in
    let arch_to_use =
      if Array.length fat_header.fat_archs > 0 then
        Some fat_header.fat_archs.(0)
      else None
    in
    match arch_to_use with
    | None ->
        Printf.eprintf "No architectures found in fat binary\n";
        `Error (false, "No architectures in fat binary")
    | Some arch -> (
        let arch_buffer = Macho.extract_arch buffer arch in
        match extract_dof_section arch_buffer with
        | None ->
            Printf.printf "No DOF section found in %s\n" file;
            `Ok ()
        | Some dof_buf -> (
            match Dof.of_buffer dof_buf with
            | Error msg ->
                Printf.eprintf "Error parsing DOF: %s\n" msg;
                `Error (false, msg)
            | Ok dof ->
                (match mode with
                | List -> list_probes dof
                | Json -> json_output dof file
                | Pretty ->
                    Printf.printf "\nDisplaying DOF section from %s:\n\n" file;
                    Dof.dump dof);
                `Ok ()))
  else
    match extract_dof_section buffer with
    | None ->
        Printf.printf "No DOF section found in %s\n" file;
        `Ok ()
    | Some dof_buf -> (
        match Dof.of_buffer dof_buf with
        | Error msg ->
            Printf.eprintf "Error parsing DOF: %s\n" msg;
            `Error (false, msg)
        | Ok dof ->
            (match mode with
            | List -> list_probes dof
            | Json -> json_output dof file
            | Pretty ->
                Printf.printf "\nDisplaying DOF section from %s:\n\n" file;
                Dof.dump dof);
            `Ok ())

let file =
  let doc = "Mach-O or ELF binary file to analyze" in
  Arg.(required & pos 0 (some string) None & info [] ~docv:"FILE" ~doc)

let list_probes_flag =
  let doc = "List probe names only (one per line, format: provider:probe)" in
  Arg.(value & flag & info [ "l"; "list-probes" ] ~doc)

let json_flag =
  let doc = "Output in JSON format" in
  Arg.(value & flag & info [ "j"; "json" ] ~doc)

let output_mode list_probes json =
  match (list_probes, json) with
  | (true, true) ->
      `Error (false, "Cannot use both --list-probes and --json")
  | (true, false) -> `Ok List
  | (false, true) -> `Ok Json
  | (false, false) -> `Ok Pretty

let ocdof_t =
  Term.(
    ret
      (const (fun mode file ->
           match mode with
           | `Ok m -> process_file m file
           | `Error _ as e -> e)
      $ (const output_mode $ list_probes_flag $ json_flag)
      $ file))

let info =
  let doc =
    "display DOF (DTrace Object Format) sections from Mach-O binaries"
  in
  let man =
    [
      `S Manpage.s_description;
      `P
        "Display DTrace probe information from Mach-O binaries. Similar to \
         'readelf -n' for Linux ELF files or Rust's 'dusty' tool.";
      `P
        "DOF sections contain DTrace USDT (Userland Statically Defined \
         Tracing) probe definitions.";
      `S Manpage.s_options;
      `S Manpage.s_examples;
      `P "Display all probe information (pretty-printed):";
      `Pre "  $(b,ocdof) my_binary";
      `P "List probe names only:";
      `Pre "  $(b,ocdof) --list-probes my_binary";
      `P "Output in JSON format:";
      `Pre "  $(b,ocdof) --json my_binary";
      `P "Extract specific probe names with jq:";
      `Pre "  $(b,ocdof) --json my_binary | jq '.providers[].probes[].name'";
    ]
  in
  Cmd.info "ocdof" ~version:"0.1.0" ~doc ~man

let () = exit (Cmd.eval (Cmd.v info ocdof_t))
