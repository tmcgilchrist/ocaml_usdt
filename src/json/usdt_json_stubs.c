#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <sys/sdt.h>
#include <string.h>

/* Compatibility layer for macOS */
#ifndef DTRACE_PROBE2
#define DTRACE_PROBE2(provider, name, arg1, arg2) do {} while (0)
#define DTRACE_PROBE2_ENABLED(provider, name) (0)
#endif

/*
 * JSON probe support for OCaml USDT
 *
 * Provides a generic JSON probe that accepts:
 *  - probe name (string) - identifies what event is being traced
 *  - JSON payload (string) - serialized OCaml value
 *
 * This allows passing arbitrary OCaml types through USDT by serializing
 * to JSON at runtime.
 *
 * Probe format:
 *   provider: ocaml_app (configurable)
 *   probe: probe__json
 *   arg0: probe name (string)
 *   arg1: JSON payload (string)
 */

/* Generic JSON probe macro */
#define OCAML_APP_PROBE_JSON(name, json_payload) \
    DTRACE_PROBE2(ocaml_app, probe__json, name, json_payload)

/* Check if JSON probe is enabled */
#define OCAML_APP_PROBE_JSON_ENABLED() \
    DTRACE_PROBE2_ENABLED(ocaml_app, probe__json)

/* Fire JSON probe with name and payload */
CAMLprim value ocaml_usdt_probe_json(value v_name, value v_json) {
    CAMLparam2(v_name, v_json);

    const char* name = String_val(v_name);
    const char* json = String_val(v_json);

    /* Fire the probe - this becomes a NOP when not being traced */
    OCAML_APP_PROBE_JSON(name, json);

    CAMLreturn(Val_unit);
}

/* Check if JSON probe is enabled (for conditional logic) */
CAMLprim value ocaml_usdt_probe_json_enabled(value v_name) {
    CAMLparam1(v_name);

    /* Check if probe is being traced
     * Note: We ignore the name parameter here since all JSON probes
     * use the same USDT probe point. Filtering by name happens in
     * the tracing script (e.g., bpftrace can filter on arg0) */
    int enabled = OCAML_APP_PROBE_JSON_ENABLED();

    CAMLreturn(Val_bool(enabled));
}
