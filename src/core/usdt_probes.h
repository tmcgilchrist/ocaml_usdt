#ifndef OCAML_USDT_PROBES_H
#define OCAML_USDT_PROBES_H

#include <sys/sdt.h>

/* Compatibility layer: macOS sys/sdt.h doesn't define DTRACE_PROBE* macros
 * We provide no-op fallbacks when they're not available */
#ifndef DTRACE_PROBE
#define DTRACE_PROBE(provider, name) do {} while (0)
#define DTRACE_PROBE1(provider, name, arg1) do {} while (0)
#define DTRACE_PROBE2(provider, name, arg1, arg2) do {} while (0)
#define DTRACE_PROBE3(provider, name, arg1, arg2, arg3) do {} while (0)
#define DTRACE_PROBE4(provider, name, arg1, arg2, arg3, arg4) do {} while (0)
#define DTRACE_PROBE5(provider, name, arg1, arg2, arg3, arg4, arg5) do {} while (0)
#define DTRACE_PROBE6(provider, name, arg1, arg2, arg3, arg4, arg5, arg6) do {} while (0)
#define DTRACE_PROBE7(provider, name, arg1, arg2, arg3, arg4, arg5, arg6, arg7) do {} while (0)
#endif

/* DTRACE_PROBE_ENABLED macros are not provided by Linux sys/sdt.h
 * For runtime enabled checks, we would need semaphore support
 * For now, we provide fallback definitions that always return 0 */
#ifndef DTRACE_PROBE_ENABLED
#define DTRACE_PROBE_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE1_ENABLED
#define DTRACE_PROBE1_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE2_ENABLED
#define DTRACE_PROBE2_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE3_ENABLED
#define DTRACE_PROBE3_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE4_ENABLED
#define DTRACE_PROBE4_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE5_ENABLED
#define DTRACE_PROBE5_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE6_ENABLED
#define DTRACE_PROBE6_ENABLED(provider, name) (0)
#endif

#ifndef DTRACE_PROBE7_ENABLED
#define DTRACE_PROBE7_ENABLED(provider, name) (0)
#endif

/*
 * USDT probe definitions for OCaml user applications
 *
 * These probes use the SystemTap SDT (Statically Defined Tracing) mechanism,
 * which is compatible with DTrace, SystemTap, bpftrace, and other standard
 * Unix tracing tools.
 *
 * Provider name is configurable (default: "ocaml_app")
 */

/* Global provider name (can be changed via set_provider) */
extern const char *ocaml_usdt_provider_name;

/* Helper macros for probe definitions
 * These use the DTRACE_PROBE macros from sys/sdt.h
 * The probe names use double underscores to convert to valid C identifiers
 * (e.g., "request_start" becomes "request__start" in the probe)
 */

/* Probes with 0-6 arguments
 * DTRACE_PROBE expands to a NOP when disabled, so overhead is minimal
 */
#define OCAML_USDT_PROBE0(provider, name) \
    DTRACE_PROBE(provider, name)

#define OCAML_USDT_PROBE1(provider, name, arg1) \
    DTRACE_PROBE1(provider, name, arg1)

#define OCAML_USDT_PROBE2(provider, name, arg1, arg2) \
    DTRACE_PROBE2(provider, name, arg1, arg2)

#define OCAML_USDT_PROBE3(provider, name, arg1, arg2, arg3) \
    DTRACE_PROBE3(provider, name, arg1, arg2, arg3)

#define OCAML_USDT_PROBE4(provider, name, arg1, arg2, arg3, arg4) \
    DTRACE_PROBE4(provider, name, arg1, arg2, arg3, arg4)

#define OCAML_USDT_PROBE5(provider, name, arg1, arg2, arg3, arg4, arg5) \
    DTRACE_PROBE5(provider, name, arg1, arg2, arg3, arg4, arg5)

#define OCAML_USDT_PROBE6(provider, name, arg1, arg2, arg3, arg4, arg5, arg6) \
    DTRACE_PROBE6(provider, name, arg1, arg2, arg3, arg4, arg5, arg6)

/* Check if a probe is enabled
 * Returns non-zero if any tracer is listening to this probe
 * Use for conditional logic to skip expensive argument computation
 */
#define OCAML_USDT_IS_ENABLED(provider, name) \
    DTRACE_PROBE_ENABLED(provider, name)

/* Helper function to convert OCaml probe name to C identifier
 * Replaces '-' with '_' and ensures valid C identifier
 * This is done at runtime in the C stubs
 */
const char* ocaml_usdt_normalize_probe_name(const char* name);

#endif /* OCAML_USDT_PROBES_H */
