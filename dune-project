(lang dune 3.15)
(name ocaml_usdt)
(version 0.1.0)

(generate_opam_files true)

(source (github tmcgilchrist/ocaml-dtrace))
(license MIT)
(authors "Tim McGilchrist <timmcgil@gmail.com>")
(maintainers "Tim McGilchrist <timmcgil@gmail.com>")
(homepage "https://github.com/tmcgilchrist/ocaml-dtrace")
(bug_reports "https://github.com/tmcgilchrist/ocaml-dtrace/issues")
(documentation "https://tmcgilchrist.github.io/ocaml-dtrace/")

(package
 (name ocaml_usdt)
 (synopsis "USDT probe support for OCaml applications")
 (description "\
Userland Statically Defined Tracing (USDT) probes for OCaml, compatible
with DTrace, SystemTap, bpftrace, and other standard Unix tracing tools.
")
 (tags (tracing performance observability dtrace systemtap ebpf bpftrace usdt probes instrumentation))
 (depends
  (ocaml (>= 4.14))
  (dune (>= 3.15))
  (yojson (>= 2.0))
  (object (>= 0.1.0))
  (cmdliner (>= 1.2.0))
  (odoc :with-doc))
 (depopts
  (ppx_deriving_yojson (>= 3.7))
  (core_bench :with-test)))

(package
 (name ocaml_usdt_dof)
 (synopsis "DTrace Object Format (DOF) parsing library")
 (description "\
Library for parsing DTrace Object Format (DOF) sections from compiled binaries.
DOF sections contain USDT probe definitions embedded by the DTrace toolchain.
Works with both Mach-O (macOS/FreeBSD) and ELF (Linux) binaries.

Includes the ocdof command-line tool for inspecting USDT probes, similar to
readelf -n on Linux or Rust's dusty tool.
")
 (tags (dtrace dof usdt probes tracing mach-o elf))
 (depends
  (ocaml (>= 4.14))
  (dune (>= 3.15))
  (object (>= 0.1.0))
  (cmdliner (>= 1.2.0))
  (yojson (>= 2.0))
  (odoc :with-doc)))
