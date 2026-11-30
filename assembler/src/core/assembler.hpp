#pragma once

#include "diagnostic.hpp"

#include <cstdint>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

namespace mips {

struct AssembledInstruction {
    int line = 0;
    std::uint32_t address = 0;
    std::uint32_t word = 0;
    std::vector<std::string> labels;
    std::string text;
};

struct AssemblyResult {
    std::vector<AssembledInstruction> instructions;
    std::vector<Diagnostic> errors;

    bool ok() const { return errors.empty(); }
    std::vector<std::uint32_t> words() const;
};

// On error, instructions is empty and errors is sorted by line.
AssemblyResult assemble(std::string_view source);

// Decimal or 0x-prefixed hex, with an optional sign.
std::optional<std::int64_t> parseInteger(std::string_view text);

}
