// A C++ host for the bridge example library.
//
// Build it the same way as the C host:
//
//   c++ host.cpp -o host-cpp $(pkg-config --cflags --libs bridge)
//
// The generated header wraps its declarations in extern "C", so the same
// library links from both languages.

#include <cinttypes>
#include <cstdio>
#include <cstring>
#include <string>

#include "bridge.h"

int main() {
    if (pickle_init() != 0) {
        std::fprintf(stderr, "pickle_init failed\n");
        return 1;
    }

    const int64_t sum = pickle_add(20, 22);
    const int64_t name_len = pickle_name_len("PickleScript");

    int64_t cell = 9;
    const int64_t before = pickle_bump(&cell);

    char *raw = pickle_greet("C++");
    std::string greeting = raw == nullptr ? "" : raw;
    pickle_free(raw);

    std::printf("greet=%s\n", greeting.c_str());
    std::printf("add=%" PRId64 "\n", sum);
    std::printf("name_len=%" PRId64 "\n", name_len);
    std::printf("bump_before=%" PRId64 " cell=%" PRId64 "\n", before, cell);

    const bool ok = sum == 42 && name_len == 12 && before == 9 && cell == 10 &&
                    greeting == "hello, C++";
    return ok ? 0 : 1;
}
