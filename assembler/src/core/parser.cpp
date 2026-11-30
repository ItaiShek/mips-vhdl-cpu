#include "parser.hpp"

#include <cctype>

namespace mips {

namespace {

bool isSpace(char c)
{
    return std::isspace(static_cast<unsigned char>(c)) != 0;
}

std::string_view trim(std::string_view text)
{
    while (!text.empty() && isSpace(text.front()))
        text.remove_prefix(1);
    while (!text.empty() && isSpace(text.back()))
        text.remove_suffix(1);
    return text;
}

std::string lower(std::string_view text)
{
    std::string result(text);
    for (char& c : result)
        c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return result;
}

std::string normalizeOperand(std::string_view text)
{
    std::string result;
    for (char c : text) {
        if (!isSpace(c))
            result += static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    }
    return result;
}

bool parseLine(std::string_view line, int number, Statement& statement, std::vector<Diagnostic>& errors)
{
    if (auto hash = line.find('#'); hash != std::string_view::npos)
        line = line.substr(0, hash);
    std::string_view rest = trim(line);

    statement.line = number;
    for (auto colon = rest.find(':'); colon != std::string_view::npos; colon = rest.find(':')) {
        std::string_view name = trim(rest.substr(0, colon));
        if (!isIdentifier(name)) {
            errors.push_back({number, "invalid label '" + std::string(name) + "'"});
            return false;
        }
        statement.labels.push_back(lower(name));
        rest = trim(rest.substr(colon + 1));
    }

    if (rest.empty())
        return !statement.labels.empty();

    statement.text = std::string(rest);

    std::size_t end = 0;
    while (end < rest.size() && !isSpace(rest[end]))
        ++end;
    statement.mnemonic = lower(rest.substr(0, end));

    std::string_view operands = trim(rest.substr(end));
    if (operands.empty())
        return true;

    for (;;) {
        auto comma = operands.find(',');
        std::string operand = normalizeOperand(operands.substr(0, comma));
        if (operand.empty()) {
            errors.push_back({number, "empty operand in '" + statement.text + "'"});
            return false;
        }
        statement.operands.push_back(std::move(operand));
        if (comma == std::string_view::npos)
            break;
        operands.remove_prefix(comma + 1);
    }
    return true;
}

}

bool isIdentifier(std::string_view text)
{
    if (text.empty())
        return false;
    auto start = static_cast<unsigned char>(text.front());
    if (!std::isalpha(start) && start != '_' && start != '.')
        return false;
    for (char c : text) {
        auto u = static_cast<unsigned char>(c);
        if (!std::isalnum(u) && u != '_' && u != '.')
            return false;
    }
    return true;
}

std::vector<Statement> parse(std::string_view source, std::vector<Diagnostic>& errors)
{
    std::vector<Statement> statements;
    int number = 0;
    while (!source.empty() || number == 0) {
        ++number;
        auto newline = source.find('\n');
        std::string_view line = source.substr(0, newline);
        source = newline == std::string_view::npos ? std::string_view{} : source.substr(newline + 1);

        Statement statement;
        if (parseLine(line, number, statement, errors))
            statements.push_back(std::move(statement));
    }
    return statements;
}

}
