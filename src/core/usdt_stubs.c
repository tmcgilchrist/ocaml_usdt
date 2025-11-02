#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <string.h>
#include <ctype.h>
#include <sys/sdt.h>
#include "usdt_probes.h"

/* Global provider name (configurable) */
static char provider_name[64] = "ocaml_app";

/* Set provider name */
CAMLprim value ocaml_usdt_set_provider(value v_name) {
    CAMLparam1(v_name);
    const char *name = String_val(v_name);
    size_t len = strlen(name);
    if (len >= sizeof(provider_name)) {
        caml_invalid_argument("Provider name too long (max 63 chars)");
    }
    strncpy(provider_name, name, sizeof(provider_name) - 1);
    provider_name[sizeof(provider_name) - 1] = '\0';
    CAMLreturn(Val_unit);
}

/* Get provider name */
CAMLprim value ocaml_usdt_get_provider(value v_unit) {
    CAMLparam1(v_unit);
    CAMLlocal1(v_result);
    v_result = caml_copy_string(provider_name);
    CAMLreturn(v_result);
}

/* Normalize probe name: replace '-' with '_' for valid C identifier */
static char normalized_name[128];
static const char* normalize_probe_name(const char* name) {
    size_t i;
    size_t len = strlen(name);
    if (len >= sizeof(normalized_name)) {
        return name; /* Fallback to original if too long */
    }
    for (i = 0; i < len; i++) {
        normalized_name[i] = (name[i] == '-') ? '_' : name[i];
    }
    normalized_name[len] = '\0';
    return normalized_name;
}

/* Probe with 0 arguments */
CAMLprim value ocaml_usdt_probe0(value v_name) {
    CAMLparam1(v_name);
    const char *name = normalize_probe_name(String_val(v_name));

    /* We can't use OCAML_USDT_PROBE0 directly as it requires compile-time constant
     * Instead, we use a generic approach with DTRACE_PROBE macro
     * Note: This is less optimal but provides runtime flexibility */

    /* For now, we'll use a fixed set of probe points defined at compile time
     * Users should use consistent probe names for best performance */

    /* Generic probe0 - users can filter by probe name in scripts */
    DTRACE_PROBE1(ocaml_app, generic__probe0, name);

    CAMLreturn(Val_unit);
}

/* Probe with 1 int argument */
CAMLprim value ocaml_usdt_probe1(value v_name, value v_arg1) {
    CAMLparam2(v_name, v_arg1);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);

    DTRACE_PROBE2(ocaml_app, generic__probe1, name, arg1);

    CAMLreturn(Val_unit);
}

/* Probe with 2 arguments: int and int64 */
CAMLprim value ocaml_usdt_probe2(value v_name, value v_arg1, value v_arg2) {
    CAMLparam3(v_name, v_arg1, v_arg2);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);
    int64_t arg2 = Int64_val(v_arg2);

    DTRACE_PROBE3(ocaml_app, generic__probe2, name, arg1, arg2);

    CAMLreturn(Val_unit);
}

/* Probe with 3 int arguments */
CAMLprim value ocaml_usdt_probe3(value v_name, value v_arg1, value v_arg2, value v_arg3) {
    CAMLparam4(v_name, v_arg1, v_arg2, v_arg3);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);
    int arg2 = Int_val(v_arg2);
    int arg3 = Int_val(v_arg3);

    DTRACE_PROBE4(ocaml_app, generic__probe3, name, arg1, arg2, arg3);

    CAMLreturn(Val_unit);
}

/* Probe with 4 int arguments */
CAMLprim value ocaml_usdt_probe4(value v_name, value v_arg1, value v_arg2,
                                  value v_arg3, value v_arg4) {
    CAMLparam5(v_name, v_arg1, v_arg2, v_arg3, v_arg4);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);
    int arg2 = Int_val(v_arg2);
    int arg3 = Int_val(v_arg3);
    int arg4 = Int_val(v_arg4);

    DTRACE_PROBE5(ocaml_app, generic__probe4, name, arg1, arg2, arg3, arg4);

    CAMLreturn(Val_unit);
}

/* Probe with 5 int arguments */
CAMLprim value ocaml_usdt_probe5(value v_name, value v_arg1, value v_arg2,
                                  value v_arg3, value v_arg4, value v_arg5) {
    CAMLparam5(v_name, v_arg1, v_arg2, v_arg3, v_arg4);
    CAMLxparam1(v_arg5);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);
    int arg2 = Int_val(v_arg2);
    int arg3 = Int_val(v_arg3);
    int arg4 = Int_val(v_arg4);
    int arg5 = Int_val(v_arg5);

    DTRACE_PROBE6(ocaml_app, generic__probe5, name, arg1, arg2, arg3, arg4, arg5);

    CAMLreturn(Val_unit);
}

/* Bytecode stub for probe5 */
CAMLprim value ocaml_usdt_probe5_bytecode(value *argv, int argn) {
    return ocaml_usdt_probe5(argv[0], argv[1], argv[2], argv[3], argv[4], argv[5]);
}

/* Probe with 6 arguments */
CAMLprim value ocaml_usdt_probe6(value v_name, value v_arg1, value v_arg2,
                                  value v_arg3, value v_arg4, value v_arg5,
                                  value v_arg6) {
    CAMLparam5(v_name, v_arg1, v_arg2, v_arg3, v_arg4);
    CAMLxparam2(v_arg5, v_arg6);
    const char *name = normalize_probe_name(String_val(v_name));
    int arg1 = Int_val(v_arg1);
    int arg2 = Int_val(v_arg2);
    int arg3 = Int_val(v_arg3);
    int arg4 = Int_val(v_arg4);
    int arg5 = Int_val(v_arg5);
    int64_t arg6 = Int64_val(v_arg6);

    /* Use all 6 args plus name - need to nest probes or use fewer args */
    /* Here we'll use a 6-arg probe and include name in filtering */
    DTRACE_PROBE7(ocaml_app, generic__probe6, name, arg1, arg2, arg3, arg4, arg5, arg6);

    CAMLreturn(Val_unit);
}

/* Bytecode stub for probe6 */
CAMLprim value ocaml_usdt_probe6_bytecode(value *argv, int argn) {
    return ocaml_usdt_probe6(argv[0], argv[1], argv[2], argv[3],
                             argv[4], argv[5], argv[6]);
}

/* Probe with single string */
CAMLprim value ocaml_usdt_probe_string(value v_name, value v_str) {
    CAMLparam2(v_name, v_str);
    const char *name = normalize_probe_name(String_val(v_name));
    const char *str = String_val(v_str);

    DTRACE_PROBE2(ocaml_app, generic__probe__string, name, str);

    CAMLreturn(Val_unit);
}

/* Probe with two strings */
CAMLprim value ocaml_usdt_probe_string2(value v_name, value v_str1, value v_str2) {
    CAMLparam3(v_name, v_str1, v_str2);
    const char *name = normalize_probe_name(String_val(v_name));
    const char *str1 = String_val(v_str1);
    const char *str2 = String_val(v_str2);

    DTRACE_PROBE3(ocaml_app, generic__probe__string2, name, str1, str2);

    CAMLreturn(Val_unit);
}

/* Probe with int and string */
CAMLprim value ocaml_usdt_probe_int_string(value v_name, value v_int, value v_str) {
    CAMLparam3(v_name, v_int, v_str);
    const char *name = normalize_probe_name(String_val(v_name));
    int i = Int_val(v_int);
    const char *str = String_val(v_str);

    DTRACE_PROBE3(ocaml_app, generic__probe__int__string, name, i, str);

    CAMLreturn(Val_unit);
}

/* Check if probe is enabled
 * Note: This is a simplified version that checks if tracing is active
 * Real implementation would check specific probe name
 */
CAMLprim value ocaml_usdt_is_enabled(value v_name) {
    CAMLparam1(v_name);
    const char *name = normalize_probe_name(String_val(v_name));

    /* Check if the generic probe is enabled
     * In practice, all probes share the same enabled check for generic probes */
    int enabled = DTRACE_PROBE_ENABLED(ocaml_app, generic__probe1);

    CAMLreturn(Val_bool(enabled));
}
