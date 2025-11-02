#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <string.h>
#include <sys/sdt.h>
#include "usdt_probes.h"

/*
 * V2 USDT API - Unified registration-based probes
 *
 * Combines the performance of Fast API with string probe support.
 * This is the proposed final API design.
 *
 * Performance: ~2ns for integer probes, ~6ns for string probes
 */

#define MAX_PROBES 1024

typedef struct {
    char name[128];
    int active;
} probe_entry;

static probe_entry probe_registry[MAX_PROBES];
static int next_probe_id = 0;

/* Register a probe - allocates, but called once at startup */
CAMLprim value ocaml_usdt_v2_register(value v_name) {
    CAMLparam1(v_name);

    if (next_probe_id >= MAX_PROBES) {
        caml_failwith("Too many probes registered (max 1024)");
    }

    const char *name = String_val(v_name);
    int probe_id = next_probe_id++;

    strncpy(probe_registry[probe_id].name, name, sizeof(probe_registry[probe_id].name) - 1);
    probe_registry[probe_id].name[sizeof(probe_registry[probe_id].name) - 1] = '\0';
    probe_registry[probe_id].active = 1;

    CAMLreturn(Val_int(probe_id));
}

/* Integer probes - fast path, zero allocation */

/* fire0: probe -> unit */
CAMLprim value ocaml_usdt_v2_fire0(value v_probe_id) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE1(ocaml_app, v2__probe0, name);

    return Val_unit;
}

/* fire1: probe -> int[@untagged] -> unit */
value ocaml_usdt_v2_fire1(value v_probe_id, intnat arg1) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE2(ocaml_app, v2__probe1, name, arg1);

    return Val_unit;
}

CAMLprim value ocaml_usdt_v2_fire1_bytecode(value v_probe_id, value v_arg1) {
    return ocaml_usdt_v2_fire1(v_probe_id, Int_val(v_arg1));
}

/* fire2: probe -> int[@untagged] -> int64[@unboxed] -> unit */
value ocaml_usdt_v2_fire2(value v_probe_id, intnat arg1, int64_t arg2) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE3(ocaml_app, v2__probe2, name, arg1, arg2);

    return Val_unit;
}

CAMLprim value ocaml_usdt_v2_fire2_bytecode(value v_probe_id, value v_arg1, value v_arg2) {
    return ocaml_usdt_v2_fire2(v_probe_id, Int_val(v_arg1), Int64_val(v_arg2));
}

/* fire3: probe -> int[@untagged] -> int[@untagged] -> int[@untagged] -> unit */
value ocaml_usdt_v2_fire3(value v_probe_id, intnat arg1, intnat arg2, intnat arg3) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE4(ocaml_app, v2__probe3, name, arg1, arg2, arg3);

    return Val_unit;
}

CAMLprim value ocaml_usdt_v2_fire3_bytecode(value v_probe_id, value v_arg1, value v_arg2, value v_arg3) {
    return ocaml_usdt_v2_fire3(v_probe_id, Int_val(v_arg1), Int_val(v_arg2), Int_val(v_arg3));
}

/* fire4: probe -> int[@untagged] -> int[@untagged] -> int[@untagged] -> int[@untagged] -> unit */
value ocaml_usdt_v2_fire4(value v_probe_id, intnat arg1, intnat arg2, intnat arg3, intnat arg4) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE5(ocaml_app, v2__probe4, name, arg1, arg2, arg3, arg4);

    return Val_unit;
}

CAMLprim value ocaml_usdt_v2_fire4_bytecode(value v_probe_id, value v_arg1, value v_arg2, value v_arg3, value v_arg4) {
    return ocaml_usdt_v2_fire4(v_probe_id, Int_val(v_arg1), Int_val(v_arg2), Int_val(v_arg3), Int_val(v_arg4));
}

/* String probes - slower path, allocates */

/* fire_string: probe -> string -> unit */
CAMLprim value ocaml_usdt_v2_fire_string(value v_probe_id, value v_str) {
    CAMLparam2(v_probe_id, v_str);
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(Val_unit);
    }

    const char *name = probe_registry[probe_id].name;
    const char *str = String_val(v_str);

    DTRACE_PROBE2(ocaml_app, v2__probe_string, name, str);

    CAMLreturn(Val_unit);
}

/* fire_int_string: probe -> int -> string -> unit */
CAMLprim value ocaml_usdt_v2_fire_int_string(value v_probe_id, value v_arg1, value v_str) {
    CAMLparam3(v_probe_id, v_arg1, v_str);
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(Val_unit);
    }

    const char *name = probe_registry[probe_id].name;
    int arg1 = Int_val(v_arg1);
    const char *str = String_val(v_str);

    DTRACE_PROBE3(ocaml_app, v2__probe_int_string, name, arg1, str);

    CAMLreturn(Val_unit);
}

/* Utility functions */

CAMLprim value ocaml_usdt_v2_is_enabled(value v_probe_id) {
    CAMLparam1(v_probe_id);
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(Val_bool(0));
    }

    int enabled = DTRACE_PROBE_ENABLED(ocaml_app, v2__probe1);
    CAMLreturn(Val_bool(enabled));
}

CAMLprim value ocaml_usdt_v2_probe_name(value v_probe_id) {
    CAMLparam1(v_probe_id);
    CAMLlocal1(v_result);

    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(caml_copy_string("<invalid>"));
    }

    v_result = caml_copy_string(probe_registry[probe_id].name);
    CAMLreturn(v_result);
}
