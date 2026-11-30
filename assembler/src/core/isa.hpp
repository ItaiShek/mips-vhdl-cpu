#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <string_view>

namespace mips {

enum class Format { Register, Immediate, Branch, Memory, None };

struct Instruction {
    std::string_view mnemonic;
    Format format;
    std::uint32_t opcode;
    std::uint32_t funct;
    std::string_view example;
    std::string_view operation;
};

inline constexpr std::size_t kInstructionMemoryWords = 64;
inline constexpr std::size_t kTrailingNops = 5;
inline constexpr std::uint32_t kEndMarker = 0xFFFFFFFF;
inline constexpr std::size_t kMaxProgramWords = kInstructionMemoryWords - kTrailingNops - 1;
inline constexpr std::size_t kRegisterCount = 32;

const std::array<Instruction, 11>& instructionSet();
const Instruction* findInstruction(std::string_view mnemonic);

std::optional<std::uint32_t> registerNumber(std::string_view name);
std::string_view registerName(std::size_t number);

}
