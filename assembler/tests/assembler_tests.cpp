#include "core/assembler.hpp"
#include "core/load_image.hpp"

#include <cstdint>
#include <cstdio>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

int failures = 0;

#define CHECK(condition)                                                                         \
    do {                                                                                         \
        if (!(condition)) {                                                                      \
            std::fprintf(stderr, "%s:%d: check failed: %s\n", __FILE__, __LINE__, #condition);   \
            ++failures;                                                                          \
        }                                                                                        \
    } while (0)

std::vector<std::uint32_t> words(const std::string& source)
{
    auto result = mips::assemble(source);
    for (const auto& error : result.errors)
        std::fprintf(stderr, "  unexpected error: %s\n", mips::toString(error).c_str());
    return result.words();
}

// True if assembling fails with an error on the given line whose message contains the text.
bool failsWith(const std::string& source, int line, const std::string& text)
{
    auto result = mips::assemble(source);
    if (result.ok() || !result.instructions.empty())
        return false;
    for (const auto& error : result.errors) {
        if (error.line == line && error.message.find(text) != std::string::npos)
            return true;
    }
    for (const auto& error : result.errors)
        std::fprintf(stderr, "  got: %s\n", mips::toString(error).c_str());
    return false;
}

std::string repeat(const std::string& line, int count)
{
    std::string source;
    for (int i = 0; i < count; ++i)
        source += line + "\n";
    return source;
}

void testEncodings()
{
    struct Case {
        const char* source;
        std::uint32_t word;
    };
    const Case cases[] = {
        {"add $t1, $t2, $t3", 0x014B4820},
        {"sub $s0, $s1, $s2", 0x02328022},
        {"and $t0, $t1, $t2", 0x012A4024},
        {"or $t0, $t1, $t2", 0x012A4025},
        {"nor $t0, $t1, $t2", 0x012A4027},
        {"slt $t0, $t1, $t2", 0x012A402A},
        {"addi $t0, $zero, 5", 0x20080005},
        {"addi $t0, $t0, -1", 0x2108FFFF},
        {"addi $t1, $t1, 0x7fff", 0x21297FFF},
        {"addi $t1, $t1, -32768", 0x21298000},
        {"addi $t1, $t1, -0x10", 0x2129FFF0},
        {"lw $t0, 8($sp)", 0x8FA80008},
        {"sw $ra, -4($sp)", 0xAFBFFFFC},
        {"lw $t0, ($t1)", 0x8D280000},
        {"beq $t0, $t1, 3", 0x11090003},
        {"beq $t0, $t1, -1", 0x1109FFFF},
        {"nop", 0x00000000},
    };
    for (const auto& c : cases) {
        auto result = words(c.source);
        CHECK(result.size() == 1);
        if (result.size() == 1 && result[0] != c.word)
            std::fprintf(stderr, "  %s: got 0x%08X, expected 0x%08X\n", c.source, static_cast<unsigned>(result[0]),
                         static_cast<unsigned>(c.word));
        CHECK(result.size() == 1 && result[0] == c.word);
    }
}

void testSyntax()
{
    CHECK(words("ADD $T1, $T2, $T3") == words("add $t1, $t2, $t3"));
    CHECK(words("  add   $t1 ,$t2,   $t3  ") == words("add $t1, $t2, $t3"));
    CHECK(words("lw $t0, 8 ( $sp )") == words("lw $t0, 8($sp)"));
    CHECK(words("add $t1, $t2, $t3 # comment") == words("add $t1, $t2, $t3"));
    CHECK(words("# only a comment\n\n   \nnop").size() == 1);
    CHECK(words("add $t1, $t2, $t3\r\nnop\r\n").size() == 2);
    CHECK(words("addi $t0, $zero, +0x1F") == words("addi $t0, $zero, 31"));
    CHECK(words("").empty());
}

void testLabels()
{
    // Offsets are relative to the instruction after the branch.
    CHECK(words("loop: addi $t0, $t0, -1\nbeq $t0, $zero, loop")
          == (std::vector<std::uint32_t>{0x2108FFFF, 0x1100FFFE}));
    CHECK(words("beq $t0, $t1, done\nnop\nnop\ndone:\nnop")
          == (std::vector<std::uint32_t>{0x11090002, 0, 0, 0}));
    CHECK(words("beq $t0, $t1, next\nnext: nop") == (std::vector<std::uint32_t>{0x11090000, 0}));
    CHECK(words("  Indented:\nbeq $t0, $t1, indented") == (std::vector<std::uint32_t>{0x1109FFFF}));
    CHECK(words("a: b: nop\nbeq $t0, $t0, a\nbeq $t0, $t0, b")
          == (std::vector<std::uint32_t>{0, 0x1108FFFE, 0x1108FFFD}));
    CHECK(words("nop\nend:") == (std::vector<std::uint32_t>{0}));

    auto result = mips::assemble("start:\nloop: add $t1, $t2, $t3\nnop");
    CHECK(result.ok());
    CHECK(result.instructions.size() == 2);
    if (result.instructions.size() == 2) {
        CHECK(result.instructions[0].labels == (std::vector<std::string>{"start", "loop"}));
        CHECK(result.instructions[0].text == "add $t1, $t2, $t3");
        CHECK(result.instructions[0].line == 2);
        CHECK(result.instructions[1].address == 4);
        CHECK(result.instructions[1].labels.empty());
    }
}

void testErrors()
{
    for (const char* mnemonic : {"addu", "subu", "sltu", "xor", "sll", "jr", "j", "jal", "bne", "lui", "ori",
                                 "andi", "slti", "lb", "sb", "mult", "syscall"})
        CHECK(failsWith(std::string(mnemonic) + " $t0, $t1, $t2", 1, "unknown instruction"));

    CHECK(failsWith("nop\nbeq $t0, $t1, nowhere", 2, "undefined label 'nowhere'"));
    CHECK(failsWith("x: nop\nx: nop", 2, "duplicate label 'x' (first defined on line 1)"));
    CHECK(failsWith("x:\nx:\nnop", 2, "duplicate label"));
    CHECK(failsWith("add $t0, $t1, $t9x", 1, "unknown register '$t9x'"));
    CHECK(failsWith("add $t0, $t1", 1, "takes 3 operands, got 2"));
    CHECK(failsWith("nop $t0", 1, "takes 0 operands"));
    CHECK(failsWith("add $t0, , $t1", 1, "empty operand"));
    CHECK(failsWith("add $t0, $t1, $t2,", 1, "empty operand"));
    CHECK(failsWith("addi $t0, $t0, 32768", 1, "out of range"));
    CHECK(failsWith("addi $t0, $t0, -32769", 1, "out of range"));
    CHECK(failsWith("addi $t0, $t0, 0x10000", 1, "out of range"));
    CHECK(failsWith("addi $t0, $t0, 12abc", 1, "invalid immediate"));
    CHECK(failsWith("addi $t0, $t0, 0x", 1, "invalid immediate"));
    CHECK(failsWith("addi $t0, $t0, --5", 1, "invalid immediate"));
    CHECK(failsWith("lw $t0, 70000($sp)", 1, "out of range"));
    CHECK(failsWith("lw $t0, $sp", 1, "expected offset($register)"));
    CHECK(failsWith("lw $t0, 4($sp", 1, "expected offset($register)"));
    CHECK(failsWith("beq $t0, $t1, 40000", 1, "out of range"));
    CHECK(failsWith("beq $t0, $t1, 1abel", 1, "invalid branch target"));
    CHECK(failsWith("1bad: nop", 1, "invalid label"));
    CHECK(failsWith("lw $t0, 4($sp) : x", 1, "invalid label"));

    auto result = mips::assemble("addu $t0, $t1, $t2\nnop\nbeq $t0, $t1, missing\n");
    CHECK(result.errors.size() == 2);
    CHECK(result.errors.size() == 2 && result.errors[0].line == 1 && result.errors[1].line == 3);
}

void testProgramSize()
{
    CHECK(words(repeat("nop", static_cast<int>(mips::kMaxProgramWords))).size() == 58);
    CHECK(failsWith(repeat("nop", 59), 59, "at most 58"));
    CHECK(failsWith("# header\n" + repeat("nop", 60), 60, "program has 60 instructions"));

    std::string labelsOnly;
    for (int i = 0; i < 100; ++i)
        labelsOnly += "l" + std::to_string(i) + ":\n";
    CHECK(words(labelsOnly + "nop").size() == 1);
}

void testLoadImage()
{
    auto image = mips::buildLoadImage({0x014B4820, 0x20080005});
    CHECK(image.size() == 2 + mips::kTrailingNops + 1);
    CHECK(image.front() == 0x014B4820);
    CHECK(image[2] == 0 && image[6] == 0);
    CHECK(image.back() == 0xFFFFFFFF);
    CHECK(mips::buildLoadImage(std::vector<std::uint32_t>(58)).size() == mips::kInstructionMemoryWords);

    bool threw = false;
    try {
        mips::buildLoadImage(std::vector<std::uint32_t>(59));
    } catch (const std::length_error&) {
        threw = true;
    }
    CHECK(threw);

    CHECK(mips::toBytes({0x014B4820}) == (std::vector<std::uint8_t>{0x20, 0x48, 0x4B, 0x01}));

    std::vector<std::uint8_t> dump(mips::kRegisterDumpBytes);
    dump[4] = 0x78;
    dump[5] = 0x56;
    dump[6] = 0x34;
    dump[7] = 0x12;
    dump[124] = 0xFF;
    dump[125] = 0xFF;
    dump[126] = 0xFF;
    dump[127] = 0xFF;
    auto registers = mips::decodeRegisters(dump);
    CHECK(registers[0] == 0);
    CHECK(registers[1] == 0x12345678);
    CHECK(registers[31] == 0xFFFFFFFF);

    threw = false;
    try {
        mips::decodeRegisters(std::vector<std::uint8_t>(127));
    } catch (const std::invalid_argument&) {
        threw = true;
    }
    CHECK(threw);
}

}

int main()
{
    testEncodings();
    testSyntax();
    testLabels();
    testErrors();
    testProgramSize();
    testLoadImage();

    if (failures) {
        std::fprintf(stderr, "%d check(s) failed\n", failures);
        return 1;
    }
    std::printf("all tests passed\n");
    return 0;
}
