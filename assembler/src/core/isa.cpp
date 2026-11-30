#include "isa.hpp"

namespace mips {

namespace {

// Only what Control.vhd and alu_control.vhd decode.
constexpr std::array<Instruction, 11> kInstructions{{
    {"add",  Format::Register,  0x00, 0x20, "add $t1, $t2, $t3",   "$t1 = $t2 + $t3"},
    {"addi", Format::Immediate, 0x08, 0x00, "addi $t1, $t2, 23",   "$t1 = $t2 + 23"},
    {"and",  Format::Register,  0x00, 0x24, "and $t1, $t2, $t3",   "$t1 = $t2 & $t3"},
    {"beq",  Format::Branch,    0x04, 0x00, "beq $t1, $t2, label", "if ($t1 == $t2) PC = label"},
    {"lw",   Format::Memory,    0x23, 0x00, "lw $t1, 8($t2)",      "$t1 = MEM[$t2 + 8]"},
    {"nop",  Format::None,      0x00, 0x00, "nop",                 "-"},
    {"nor",  Format::Register,  0x00, 0x27, "nor $t1, $t2, $t3",   "$t1 = ~($t2 | $t3)"},
    {"or",   Format::Register,  0x00, 0x25, "or $t1, $t2, $t3",    "$t1 = $t2 | $t3"},
    {"slt",  Format::Register,  0x00, 0x2A, "slt $t1, $t2, $t3",   "$t1 = ($t2 < $t3) ? 1 : 0"},
    {"sub",  Format::Register,  0x00, 0x22, "sub $t1, $t2, $t3",   "$t1 = $t2 - $t3"},
    {"sw",   Format::Memory,    0x2B, 0x00, "sw $t1, 8($t2)",      "MEM[$t2 + 8] = $t1"},
}};

constexpr std::array<std::string_view, kRegisterCount> kRegisterNames{{
    "$zero", "$at", "$v0", "$v1", "$a0", "$a1", "$a2", "$a3",
    "$t0",   "$t1", "$t2", "$t3", "$t4", "$t5", "$t6", "$t7",
    "$s0",   "$s1", "$s2", "$s3", "$s4", "$s5", "$s6", "$s7",
    "$t8",   "$t9", "$k0", "$k1", "$gp", "$sp", "$fp", "$ra",
}};

}

const std::array<Instruction, 11>& instructionSet()
{
    return kInstructions;
}

const Instruction* findInstruction(std::string_view mnemonic)
{
    for (const auto& instruction : kInstructions) {
        if (instruction.mnemonic == mnemonic)
            return &instruction;
    }
    return nullptr;
}

std::optional<std::uint32_t> registerNumber(std::string_view name)
{
    for (std::size_t i = 0; i < kRegisterNames.size(); ++i) {
        if (kRegisterNames[i] == name)
            return static_cast<std::uint32_t>(i);
    }
    return std::nullopt;
}

std::string_view registerName(std::size_t number)
{
    return number < kRegisterNames.size() ? kRegisterNames[number] : std::string_view{};
}

}
