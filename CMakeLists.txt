cmake_minimum_required(VERSION 3.20)
project(AURORA_VX_HIL C)

option(AURORA_ENABLE_SANITIZERS "Enable address and undefined behaviour sanitizers" OFF)
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
    add_compile_options(-Wall -Wextra -Wpedantic -Werror)
    if(AURORA_ENABLE_SANITIZERS)
        add_compile_options(-fsanitize=address,undefined -fno-omit-frame-pointer)
        add_link_options(-fsanitize=address,undefined)
    endif()
endif()

add_library(aurora_common STATIC
    firmware/common/aurora_protocol.c
    firmware/common/aurora_avionics.c
    firmware/common/aurora_target.c)
target_include_directories(aurora_common PUBLIC firmware/common)
target_link_libraries(aurora_common PUBLIC m)

add_executable(aurora_posix_target firmware/targets/posix_pil/main.c)
target_link_libraries(aurora_posix_target PRIVATE aurora_common)

add_executable(aurora_protocol_tests tests/c/test_protocol.c)
target_link_libraries(aurora_protocol_tests PRIVATE aurora_common)

add_executable(aurora_controller_tests tests/c/test_avionics.c)
target_link_libraries(aurora_controller_tests PRIVATE aurora_common)

enable_testing()
add_test(NAME protocol COMMAND aurora_protocol_tests)
add_test(NAME controller COMMAND aurora_controller_tests)
