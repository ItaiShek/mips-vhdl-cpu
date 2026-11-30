#include "assembler.hpp"

#include "isa.hpp"
#include "parser.hpp"

#include <algorithm>
#include <charconv>
#include <unordered_map>

namespace mips {

namespace {

constexpr std::int64_t kImmediateMin = -32768;
constexpr std::int64_t kImmediateMax = 32767;

struct Label {
    std::size_t index;
    int line;
};

using LabelMap = std::unordered_map<std::string, Label>;

class Encoder {
public:
    Encoder(const LabelMap& labels, std::vector<Diagnostic>& errors) : labels_(labels), errors_(errors) {}

    std::optional<std::uint32_t> encode(const Statement& statement, const Instruction& instruction, std::size_t index)
    {
        line_ = statement.line;
        const auto& ops = statement.operands;
        std::uint32_t rs = 0, rt = 0, rd = 0;
        std::int64_t imm = 0;

        switch (instruction.format) {
        case Format::None:
            if (!expectOperands(statement, 0))
                return std::nullopt;
            return 0u;

        case Format::Register:
            if (!expectOperands(statement, 3) || !reg(ops[0], rd) || !reg(ops[1], rs) || !reg(ops[2], rt))
                return std::nullopt;
            return (rs << 21) | (rt << 16) | (rd << 11) | instruction.funct;

        case Format::Immediate:
            if (!expectOperands(statement, 3) || !reg(ops[0], rt) || !reg(ops[1], rs)
                || !immediate(ops[2], "immediate", imm))
                return std::nullopt;
            return iType(instruction.opcode, rs, rt, imm);

        case Format::Branch:
            if (!expectOperands(statement, 3) || !reg(ops[0], rs) || !reg(ops[1], rt)
                || !branchOffset(ops[2], index, imm))
                return std::nullopt;
            return iType(instruction.opcode, rs, rt, imm);

        case Format::Memory:
            if (!expectOperands(statement, 2) || !reg(ops[0], rt) || !memoryOperand(ops[1], imm, rs))
                return std::nullopt;
            return iType(instruction.opcode, rs, rt, imm);
        }
        return std::nullopt;
    }

private:
    static std::uint32_t iType(std::uint32_t opcode, std::uint32_t rs, std::uint32_t rt, std::int64_t imm)
    {
        return (opcode << 26) | (rs << 21) | (rt << 16) | (static_cast<std::uint32_t>(imm) & 0xFFFF);
    }

    bool fail(std::string message)
    {
        errors_.push_back({line_, std::move(message)});
        return false;
    }

    bool expectOperands(const Statement& statement, std::size_t count)
    {
        if (statement.operands.size() == count)
            return true;
        return fail("'" + statement.mnemonic + "' takes " + std::to_string(count)
                    + (count == 1 ? " operand" : " operands") + ", got "
                    + std::to_string(statement.operands.size()));
    }

    bool reg(const std::string& text, std::uint32_t& number)
    {
        if (auto n = registerNumber(text)) {
            number = *n;
            return true;
        }
        return fail("unknown register '" + text + "'");
    }

    bool inRange(std::int64_t value, const std::string& text, const char* what)
    {
        if (value >= kImmediateMin && value <= kImmediateMax)
            return true;
        return fail(std::string(what) + " " + text + " is out of range (-32768 to 32767)");
    }

    bool immediate(const std::string& text, const char* what, std::int64_t& value)
    {
        auto parsed = parseInteger(text);
        if (!parsed)
            return fail(std::string("invalid ") + what + " '" + text + "'");
        value = *parsed;
        return inRange(value, text, what);
    }

    // beq takes a label or an offset in instructions, relative to PC + 4.
    bool branchOffset(const std::string& text, std::size_t index, std::int64_t& offset)
    {
        if (parseInteger(text))
            return immediate(text, "branch offset", offset);
        if (!isIdentifier(text))
            return fail("invalid branch target '" + text + "'");
        auto it = labels_.find(text);
        if (it == labels_.end())
            return fail("undefined label '" + text + "'");
        offset = static_cast<std::int64_t>(it->second.index) - static_cast<std::int64_t>(index) - 1;
        return inRange(offset, text, "branch offset");
    }

    // offset(reg), where the offset may be omitted.
    bool memoryOperand(const std::string& text, std::int64_t& offset, std::uint32_t& base)
    {
        auto open = text.find('(');
        if (open == std::string::npos || text.back() != ')')
            return fail("expected offset($register), got '" + text + "'");
        std::string offsetText = text.substr(0, open);
        std::string baseText = text.substr(open + 1, text.size() - open - 2);
        offset = 0;
        if (!offsetText.empty() && !immediate(offsetText, "offset", offset))
            return false;
        return reg(baseText, base);
    }

    const LabelMap& labels_;
    std::vector<Diagnostic>& errors_;
    int line_ = 0;
};

std::string supportedList()
{
    std::string list;
    for (const auto& instruction : instructionSet()) {
        if (!list.empty())
            list += ", ";
        list += instruction.mnemonic;
    }
    return list;
}

}

std::vector<std::uint32_t> AssemblyResult::words() const
{
    std::vector<std::uint32_t> result;
    result.reserve(instructions.size());
    for (const auto& instruction : instructions)
        result.push_back(instruction.word);
    return result;
}

std::optional<std::int64_t> parseInteger(std::string_view text)
{
    bool negative = false;
    if (!text.empty() && (text.front() == '-' || text.front() == '+')) {
        negative = text.front() == '-';
        text.remove_prefix(1);
    }
    int base = 10;
    if (text.size() > 2 && text[0] == '0' && (text[1] == 'x' || text[1] == 'X')) {
        base = 16;
        text.remove_prefix(2);
    }
    if (text.empty())
        return std::nullopt;

    std::int64_t value = 0;
    auto [end, ec] = std::from_chars(text.data(), text.data() + text.size(), value, base);
    if (ec != std::errc{} || end != text.data() + text.size() || value < 0)
        return std::nullopt;
    return negative ? -value : value;
}

AssemblyResult assemble(std::string_view source)
{
    AssemblyResult result;
    auto statements = parse(source, result.errors);

    LabelMap labels;
    std::size_t count = 0;
    int firstExcessLine = 0;
    for (const auto& statement : statements) {
        for (const auto& name : statement.labels) {
            auto [it, inserted] = labels.try_emplace(name, Label{count, statement.line});
            if (!inserted)
                result.errors.push_back({statement.line, "duplicate label '" + name + "' (first defined on line "
                                                             + std::to_string(it->second.line) + ")"});
        }
        if (!statement.mnemonic.empty() && ++count == kMaxProgramWords + 1)
            firstExcessLine = statement.line;
    }

    if (count > kMaxProgramWords)
        result.errors.push_back({firstExcessLine, "program has " + std::to_string(count)
                                                      + " instructions, the CPU holds at most "
                                                      + std::to_string(kMaxProgramWords)
                                                      + " (64 words minus 5 NOPs and the end marker)"});

    Encoder encoder(labels, result.errors);
    std::vector<std::string> pendingLabels;
    std::size_t index = 0;
    for (const auto& statement : statements) {
        pendingLabels.insert(pendingLabels.end(), statement.labels.begin(), statement.labels.end());
        if (statement.mnemonic.empty())
            continue;

        const Instruction* instruction = findInstruction(statement.mnemonic);
        if (!instruction) {
            result.errors.push_back({statement.line, "unknown instruction '" + statement.mnemonic
                                                         + "' (supported: " + supportedList() + ")"});
        } else if (auto word = encoder.encode(statement, *instruction, index)) {
            result.instructions.push_back({statement.line, static_cast<std::uint32_t>(index * 4), *word,
                                           std::move(pendingLabels), statement.text});
        }
        pendingLabels.clear();
        ++index;
    }

    if (!result.errors.empty()) {
        result.instructions.clear();
        std::stable_sort(result.errors.begin(), result.errors.end(),
                         [](const Diagnostic& a, const Diagnostic& b) { return a.line < b.line; });
    }
    return result;
}

}
