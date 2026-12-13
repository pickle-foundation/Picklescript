/* A C host for the bridge example library.
 *
 * Build it from a staged library directory that contains bridge.dll or
 * libbridge.so plus the generated sidecars:
 *
 *   cc host.c -o host $(pkg-config --cflags --libs bridge)
 *
 * with PKG_CONFIG_PATH pointing at that directory. On Linux, run with
 * LD_LIBRARY_PATH set to the same directory; on Windows, keep the DLL beside
 * host.exe or on PATH.
 *
 * The four boundary cases: a scalar call, a borrowed string parameter, a
 * library-owned string return released with pickle_free, and a raw pointer.
 */

#include <inttypes.h>
#include <stdio.h>
#include <string.h>

#include "bridge.h"

int main(void) {
    if (pickle_init() != 0) {
        fprintf(stderr, "pickle_init failed\n");
        return 1;
    }

    int64_t sum = pickle_add(2, 3);
    int64_t name_len = pickle_name_len("PickleScript");

    int64_t cell = 41;
    int64_t before = pickle_bump(&cell);

    char *greeting = pickle_greet("world");
    int greeting_ok = greeting != NULL && strcmp(greeting, "hello, world") == 0;
    printf("greet=%s\n", greeting == NULL ? "(null)" : greeting);
    pickle_free(greeting);

    printf("add=%" PRId64 "\n", sum);
    printf("name_len=%" PRId64 "\n", name_len);
    printf("bump_before=%" PRId64 " cell=%" PRId64 "\n", before, cell);

    int ok = sum == 5 && name_len == 12 && before == 41 && cell == 42 && greeting_ok;
    return ok ? 0 : 1;
}
