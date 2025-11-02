#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <string.h>
#include <sys/sdt.h>
#include "usdt_probes.h"

/*
 * High-performance USDT probes with optimized FFI
 *
 * Key optimizations:
 * 1. Register probes once, use integer IDs for firing
 * 2. [@@noalloc] attribute - no GC interaction
 * 3. [@untagged] integers - raw intnat instead of value
 * 4. [@unboxed] int64 - raw int64_t instead of value
 * 5. No CAMLparam/CAMLreturn in hot path
 *
 * Performance: ~0.5-2ns overhead vs ~5-10ns for regular API
 */

#define MAX_PROBES 1024

typedef struct {
    char name[128];
    int active;
} probe_entry;

static probe_entry probe_registry[MAX_PROBES];
static int next_probe_id = 0;

/* Register a probe - allocates, but called once at startup */
CAMLprim value ocaml_usdt_fast_register(value v_name) {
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

/* Fast probe firing - NO allocation, NO GC interaction */

/* fire0: probe -> unit */
CAMLprim value ocaml_usdt_fast_fire0(value v_probe_id) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;  /* Invalid ID, silently ignore */
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE1(ocaml_app, fast__probe0, name);

    return Val_unit;
}

/* fire1: probe -> int[@untagged] -> unit
 * Note: [@untagged] means we receive intnat, not value */
value ocaml_usdt_fast_fire1(value v_probe_id, intnat arg1) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE2(ocaml_app, fast__probe1, name, arg1);

    return Val_unit;
}

/* Bytecode stub for fire1 */
CAMLprim value ocaml_usdt_fast_fire1_bytecode(value v_probe_id, value v_arg1) {
    return ocaml_usdt_fast_fire1(v_probe_id, Int_val(v_arg1));
}

/* fire2: probe -> int[@untagged] -> int64[@unboxed] -> unit */
value ocaml_usdt_fast_fire2(value v_probe_id, intnat arg1, int64_t arg2) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE3(ocaml_app, fast__probe2, name, arg1, arg2);

    return Val_unit;
}

/* Bytecode stub for fire2 */
CAMLprim value ocaml_usdt_fast_fire2_bytecode(value v_probe_id, value v_arg1, value v_arg2) {
    return ocaml_usdt_fast_fire2(v_probe_id, Int_val(v_arg1), Int64_val(v_arg2));
}

/* fire3: probe -> int[@untagged] -> int[@untagged] -> int[@untagged] -> unit */
value ocaml_usdt_fast_fire3(value v_probe_id, intnat arg1, intnat arg2, intnat arg3) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE4(ocaml_app, fast__probe3, name, arg1, arg2, arg3);

    return Val_unit;
}

/* Bytecode stub for fire3 */
CAMLprim value ocaml_usdt_fast_fire3_bytecode(value v_probe_id, value v_arg1, value v_arg2, value v_arg3) {
    return ocaml_usdt_fast_fire3(v_probe_id, Int_val(v_arg1), Int_val(v_arg2), Int_val(v_arg3));
}

/* fire4: probe -> int[@untagged] -> int[@untagged] -> int[@untagged] -> int[@untagged] -> unit */
value ocaml_usdt_fast_fire4(value v_probe_id, intnat arg1, intnat arg2, intnat arg3, intnat arg4) {
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        return Val_unit;
    }

    const char *name = probe_registry[probe_id].name;
    DTRACE_PROBE5(ocaml_app, fast__probe4, name, arg1, arg2, arg3, arg4);

    return Val_unit;
}

/* Bytecode stub for fire4 */
CAMLprim value ocaml_usdt_fast_fire4_bytecode(value v_probe_id, value v_arg1, value v_arg2, value v_arg3, value v_arg4) {
    return ocaml_usdt_fast_fire4(v_probe_id, Int_val(v_arg1), Int_val(v_arg2), Int_val(v_arg3), Int_val(v_arg4));
}

/* Compatibility functions */

CAMLprim value ocaml_usdt_fast_is_enabled(value v_probe_id) {
    CAMLparam1(v_probe_id);
    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(Val_bool(0));
    }

    /* Check if probe is enabled - simplified, checks generic probe */
    int enabled = DTRACE_PROBE_ENABLED(ocaml_app, fast__probe1);

    CAMLreturn(Val_bool(enabled));
}

CAMLprim value ocaml_usdt_fast_probe_name(value v_probe_id) {
    CAMLparam1(v_probe_id);
    CAMLlocal1(v_result);

    int probe_id = Int_val(v_probe_id);

    if (probe_id < 0 || probe_id >= next_probe_id) {
        CAMLreturn(caml_copy_string("<invalid>"));
    }

    v_result = caml_copy_string(probe_registry[probe_id].name);
    CAMLreturn(v_result);
}
