#include "load_image.hpp"

#include <stdexcept>
#include <string>

namespace mips {

std::vector<std::uint32_t> buildLoadImage(const std::vector<std::uint32_t>& program)
{
    if (program.size() > kMaxProgramWords)
        throw std::length_error("program has " + std::to_string(program.size()) + " words, the limit is "
                                + std::to_string(kMaxProgramWords));

    std::vector<std::uint32_t> image(program);
    image.insert(image.end(), kTrailingNops, 0u);
    image.push_back(kEndMarker);
    return image;
}

std::vector<std::uint8_t> toBytes(const std::vector<std::uint32_t>& words)
{
    std::vector<std::uint8_t> bytes;
    bytes.reserve(words.size() * 4);
    for (std::uint32_t word : words) {
        for (int shift = 0; shift < 32; shift += 8)
            bytes.push_back(static_cast<std::uint8_t>(word >> shift));
    }
    return bytes;
}

RegisterFile decodeRegisters(const std::vector<std::uint8_t>& bytes)
{
    if (bytes.size() != kRegisterDumpBytes)
        throw std::invalid_argument("expected " + std::to_string(kRegisterDumpBytes) + " bytes, got "
                                    + std::to_string(bytes.size()));

    RegisterFile registers{};
    for (std::size_t i = 0; i < registers.size(); ++i) {
        std::uint32_t value = 0;
        for (std::size_t b = 0; b < 4; ++b)
            value |= static_cast<std::uint32_t>(bytes[i * 4 + b]) << (8 * b);
        registers[i] = value;
    }
    return registers;
}

}
