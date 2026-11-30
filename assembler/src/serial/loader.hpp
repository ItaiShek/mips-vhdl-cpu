#pragma once

#include "core/load_image.hpp"
#include "serial/serial_port.hpp"

#include <cstdint>
#include <vector>

namespace mips {

// Must match g_CLKS_PER_BIT in the HDL (5208 at 50 MHz).
inline constexpr unsigned long kBaudRate = 9600;
inline constexpr unsigned long kReadbackTimeoutMs = 5000;

// Sends the program with its trailing NOPs and end marker, then waits for the register dump.
RegisterFile runProgram(SerialPort& port, const std::vector<std::uint32_t>& program,
                        unsigned long timeoutMs = kReadbackTimeoutMs);

}
