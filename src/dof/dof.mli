(** DTrace Object Format (DOF) parsing library.

    This module provides facilities for parsing DOF sections from compiled
    binaries. DOF is the binary format used by DTrace to encode USDT probe
    information.

    {1 Overview}

    DOF sections are embedded in binaries by the DTrace toolchain:
    - On macOS/FreeBSD: stored in [__dof] or [__dof_ocaml] sections
    - On Linux: stored in [.note.stapsdt] ELF notes (SystemTap format)

    This library handles the DTrace-style DOF format used on macOS/FreeBSD.

    {1 Example}

    {[
      let buffer = Buffer.parse "my_binary" in
      (* Extract DOF section using Macho or Elf module *)
      let dof_buffer = Macho.get_section_contents buffer "__dof_ocaml" in
      match dof_buffer with
      | Some buf ->
          (match Dof.of_buffer buf with
          | Ok dof ->
              let provs = Dof.providers dof in
              List.iter (fun (name, prov, _) ->
                let probes = Dof.probes_for_provider dof (name, prov, ()) in
                Printf.printf "Provider: %s (%d probes)\\n" name (List.length probes)
              ) provs
          | Error msg -> Printf.eprintf "Error: %s\\n" msg)
      | None -> Printf.eprintf "No DOF section found\\n"
    ]}
*)

(** {1 Types} *)

(** DOF header containing metadata about the DOF section *)
type header = {
  ident : string;  (** 16-byte identification string *)
  flags : Unsigned.UInt32.t;
  hdrsize : Unsigned.UInt32.t;
  secsize : Unsigned.UInt32.t;
  secnum : Unsigned.UInt32.t;
  secoff : Unsigned.UInt64.t;
  loadsz : Unsigned.UInt64.t;
  filesz : Unsigned.UInt64.t;
  pad : Unsigned.UInt64.t;
}

(** DOF section descriptor *)
type section = {
  sect_type : Sect_type.t;
  align : Unsigned.UInt32.t;
  flags : Unsigned.UInt32.t;
  entsize : Unsigned.UInt32.t;
  offset : Unsigned.UInt64.t;
  size : Unsigned.UInt64.t;
}

(** Provider descriptor *)
type provider = {
  strtab : Unsigned.UInt32.t;  (** String table section index *)
  probes : Unsigned.UInt32.t;  (** Probes section index *)
  prargs : Unsigned.UInt32.t;  (** Probe arguments section index *)
  proffs : Unsigned.UInt32.t;  (** Probe offsets section index *)
  name : Unsigned.UInt32.t;    (** Offset of provider name in strtab *)
  provattr : Unsigned.UInt32.t;
  modattr : Unsigned.UInt32.t;
  funcattr : Unsigned.UInt32.t;
  nameattr : Unsigned.UInt32.t;
  argsattr : Unsigned.UInt32.t;
  prenoffs : Unsigned.UInt32.t;
}

(** Probe descriptor *)
type probe = {
  addr : Unsigned.UInt64.t;     (** Probe address *)
  func : Unsigned.UInt32.t;     (** Function name offset in strtab *)
  name : Unsigned.UInt32.t;     (** Probe name offset in strtab *)
  nargv : Unsigned.UInt32.t;
  xargv : Unsigned.UInt32.t;
  argidx : Unsigned.UInt32.t;
  offidx : Unsigned.UInt32.t;
  nargc : int;                  (** Number of native arguments *)
  xargc : int;                  (** Number of translated arguments *)
  noffs : int;                  (** Number of offsets *)
  enoffidx : Unsigned.UInt32.t;
  nenoffs : int;
}

(** Parsed DOF section *)
type t = {
  buffer : Buffer.t;
  header : header;
  sections : section array;
}

(** {1 DOF Format Constants} *)

module Magic : sig
  val mag0 : int
  (** 0x7F *)

  val mag1 : int
  (** 'D' *)

  val mag2 : int
  (** 'O' *)

  val mag3 : int
  (** 'F' *)
end

module Ident : sig
  val model : int
  (** Offset of model field in ident *)

  val encoding : int
  (** Offset of encoding field in ident *)

  val version : int
  (** Offset of version field in ident *)

  val difvers : int
  (** Offset of DIF version field in ident *)
end

module Model : sig
  val ilp32 : int
  val lp64 : int
  val to_string : int -> string
  val is_64bit : int -> bool
end

module Encoding : sig
  val lsb : int
  val msb : int
  val to_string : int -> string
  val is_little_endian : int -> bool
end

module Sect_type : sig
  type t =
    | None
    | Comments
    | Source
    | Ecbdesc
    | Probedesc
    | Actdesc
    | Difohdr
    | Dif
    | Strtab
    | Vartab
    | Reltab
    | Typtab
    | Urelhdr
    | Krelhdr
    | Optdesc
    | Provider
    | Probes
    | Prargs
    | Proffs
    | Inttab
    | Utsname
    | Xltab
    | Xlmembers
    | Xlimport
    | Xlexport
    | Prexport
    | Prenoffs
    | Unknown of int

  val of_int : int -> t
  val to_string : t -> string
end

module Sect_flags : sig
  val load : int
end

(** {1 Parsing} *)

val of_buffer : Buffer.t -> (t, string) result
(** [of_buffer buf] parses a DOF section from a buffer. Returns [Ok dof] on
    success or [Error msg] if the buffer doesn't contain valid DOF data. *)

(** {1 Accessors} *)

val model : header -> int
(** Get the data model (32-bit or 64-bit) *)

val encoding : header -> int
(** Get the encoding (endianness) *)

val version : header -> int
(** Get the DOF format version *)

val difvers : header -> int
(** Get the DIF (DTrace Intermediate Format) version *)

val is_64bit : header -> bool
(** Check if DOF is for 64-bit architecture *)

val is_little_endian : header -> bool
(** Check if DOF uses little-endian encoding *)

val get_string : t -> strtab_idx:int -> offset:int -> string
(** [get_string dof ~strtab_idx ~offset] retrieves a null-terminated string
    from the specified string table at the given offset. *)

val find_sections_by_type : t -> Sect_type.t -> section list
(** Find all sections of a specific type *)

val providers : t -> (string * provider * section) list
(** Get all providers in the DOF section. Returns list of
    (provider_name, provider_descriptor, provider_section) tuples. *)

val probes_for_provider : t -> (string * provider * 'a) -> probe list
(** [probes_for_provider dof (name, prov, _)] returns all probes defined by
    the given provider. *)

val parse_probe : is_64:bool -> Buffer.Read.cursor -> probe
(** [parse_probe ~is_64 cur] parses a probe descriptor from a buffer cursor.
    Used internally but exposed for custom DOF section parsing. *)

(** {1 Pretty Printing} *)

val pp_header : Format.formatter -> header -> unit
(** Pretty-print a DOF header *)

val pp_section : Format.formatter -> section -> unit
(** Pretty-print a DOF section descriptor *)

val pp_probe : get_string:(int -> string) -> Format.formatter -> probe -> unit
(** Pretty-print a probe descriptor *)

val pp : Format.formatter -> t -> unit
(** Pretty-print entire DOF section with header, sections, and probes *)

val dump : t -> unit
(** Dump DOF section to stdout using {!pp} *)
