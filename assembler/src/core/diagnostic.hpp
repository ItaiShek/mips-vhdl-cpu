#pragma once

#include <string>

namespace mips {

struct Diagnostic {
    int line = 0;
    std::string message;
};

inline std::string toString(const Diagnostic& diagnostic)
{
    return "line " + std::to_string(diagnostic.line) + ": " + diagnostic.message;
}

}
