cmake_minimum_required(VERSION 3.20)
project(mips_assembler VERSION 2.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(MSVC)
    add_compile_options(/W4 /permissive- /utf-8)
else()
    add_compile_options(-Wall -Wextra -Wpedantic)
endif()

add_library(mipsasm_core STATIC
    src/core/assembler.cpp
    src/core/isa.cpp
    src/core/load_image.cpp
    src/core/parser.cpp
)
target_include_directories(mipsasm_core PUBLIC src)

add_executable(mipsasm src/cli/main.cpp)
target_link_libraries(mipsasm PRIVATE mipsasm_core)

enable_testing()
add_executable(assembler_tests tests/assembler_tests.cpp)
target_link_libraries(assembler_tests PRIVATE mipsasm_core)
add_test(NAME assembler_tests COMMAND assembler_tests)

if(WIN32)
    set(WINDOWS_DEFINITIONS UNICODE _UNICODE WIN32_LEAN_AND_MEAN NOMINMAX _WIN32_WINNT=0x0A00 WINVER=0x0A00)

    add_library(mipsasm_serial STATIC
        src/serial/loader.cpp
        src/serial/serial_port.cpp
    )
    target_compile_definitions(mipsasm_serial PUBLIC ${WINDOWS_DEFINITIONS})
    target_link_libraries(mipsasm_serial PUBLIC mipsasm_core)

    add_executable(MipsAssembler WIN32
        src/gui/app.manifest
        src/gui/help_window.cpp
        src/gui/list_view.cpp
        src/gui/main.cpp
        src/gui/main_window.cpp
        src/gui/text.cpp
    )
    target_link_libraries(MipsAssembler PRIVATE mipsasm_serial comctl32 comdlg32)
endif()
