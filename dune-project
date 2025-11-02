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
 (depends
  (ocaml (>= 4.14))
  (dune (>= 3.15))
  (yojson (>= 2.0))
  (odoc :with-doc))
 (depopts
  (ppx_deriving_yojson (>= 3.7))
  (core_bench :with-test))
 (tags (tracing performance observability dtrace systemtap ebpf bpftrace usdt probes instrumentation)))
