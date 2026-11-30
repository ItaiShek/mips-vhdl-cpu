#pragma once

#include "isa.hpp"

#include <array>
#include <cstdint>
#include <vector>

namespace mips {

using RegisterFile = std::array<std::uint32_t, kRegisterCount>;

inline constexpr std::size_t kRegisterDumpBytes = kRegisterCount * 4;

// Program words followed by the trailing NOPs and the end marker.
// Throws std::length_error if the program doesn't fit in instruction memory.
std::vector<std::uint32_t> buildLoadImage(const std::vector<std::uint32_t>& program);

// The FPGA takes and returns words least significant byte first.
std::vector<std::uint8_t> toBytes(const std::vector<std::uint32_t>& words);

// Throws std::invalid_argument unless bytes holds exactly kRegisterDumpBytes.
RegisterFile decodeRegisters(const std::vector<std::uint8_t>& bytes);

}
