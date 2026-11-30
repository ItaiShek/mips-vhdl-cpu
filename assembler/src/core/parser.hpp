#pragma once

#include "diagnostic.hpp"

#include <string>
#include <string_view>
#include <vector>

namespace mips {

// One source line. Labels, mnemonic and operands are lowercased; operands have
// all whitespace removed. A label-only line has an empty mnemonic.
struct Statement {
    int line = 0;
    std::vector<std::string> labels;
    std::string mnemonic;
    std::vector<std::string> operands;
    std::string text;
};

std::vector<Statement> parse(std::string_view source, std::vector<Diagnostic>& errors);

bool isIdentifier(std::string_view text);

}
