#pragma once

#include <filesystem>
#include <string>
#include <string_view>

namespace gui {

std::string toUtf8(std::wstring_view text);
std::wstring fromUtf8(std::string_view text);
std::wstring fromAnsi(std::string_view text);

// UTF-8 (with or without BOM), falling back to the ANSI code page. Line endings become CRLF.
std::wstring readTextFile(const std::filesystem::path& path);

// Writes UTF-8 without a BOM. Throws std::system_error on failure.
void writeTextFile(const std::filesystem::path& path, std::wstring_view text);

}
