cmake_minimum_required(VERSION 3.16)
project(pickle_host C CXX)

# Point bridge_DIR at the staged library directory that contains bridge.dll
# (or bridge.so) plus bridge-config.cmake:
#
#   cmake -S examples/host -B build -Dbridge_DIR=<staged-directory>
#   cmake --build build
#
# The config defines an imported target named after the artifact stem, so the
# host names only the package and the target.
find_package(bridge CONFIG REQUIRED)

add_executable(host host.c)
target_link_libraries(host PRIVATE bridge)

add_executable(host-cpp host.cpp)
target_link_libraries(host-cpp PRIVATE bridge)
