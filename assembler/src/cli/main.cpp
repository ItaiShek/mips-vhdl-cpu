#include "core/assembler.hpp"
#include "core/load_image.hpp"

#include <cstdio>
#include <fstream>
#include <iostream>
#include <iterator>
#include <sstream>
#include <string>

namespace {

void printUsage()
{
    std::cerr << "usage: mipsasm [--image] [-o output] input.asm\n"
                 "  --image  append the 5 NOPs and the end marker, as sent to the FPGA\n"
                 "  -o       write the hex words to a file instead of stdout\n";
}

bool readFile(const std::string& path, std::string& text)
{
    std::ifstream file(path, std::ios::binary);
    if (!file)
        return false;
    text.assign(std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>());
    if (text.compare(0, 3, "\xEF\xBB\xBF") == 0)
        text.erase(0, 3);
    return true;
}

}

int main(int argc, char* argv[])
{
    std::string input, output;
    bool image = false;
    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--image") {
            image = true;
        } else if (arg == "-o" && i + 1 < argc) {
            output = argv[++i];
        } else if (arg == "-h" || arg == "--help") {
            printUsage();
            return 0;
        } else if (!arg.empty() && arg[0] != '-' && input.empty()) {
            input = arg;
        } else {
            printUsage();
            return 2;
        }
    }
    if (input.empty()) {
        printUsage();
        return 2;
    }

    std::string source;
    if (!readFile(input, source)) {
        std::cerr << "mipsasm: cannot read " << input << "\n";
        return 2;
    }

    auto result = mips::assemble(source);
    if (!result.ok()) {
        for (const auto& error : result.errors)
            std::cerr << input << ":" << error.line << ": error: " << error.message << "\n";
        return 1;
    }

    auto words = image ? mips::buildLoadImage(result.words()) : result.words();
    std::ostringstream hex;
    for (auto word : words) {
        char line[16];
        std::snprintf(line, sizeof(line), "%08x\n", static_cast<unsigned>(word));
        hex << line;
    }

    if (output.empty()) {
        std::cout << hex.str();
    } else {
        std::ofstream file(output, std::ios::binary);
        if (!(file << hex.str())) {
            std::cerr << "mipsasm: cannot write " << output << "\n";
            return 2;
        }
    }
    return 0;
}
