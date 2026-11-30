#include "text.hpp"

#include <windows.h>

#include <cerrno>
#include <fstream>
#include <iterator>
#include <system_error>

namespace gui {

namespace {

std::wstring decode(UINT codePage, DWORD flags, std::string_view text)
{
    if (text.empty())
        return {};
    int length = MultiByteToWideChar(codePage, flags, text.data(), static_cast<int>(text.size()), nullptr, 0);
    if (length <= 0)
        throw std::system_error(static_cast<int>(GetLastError()), std::system_category(), "MultiByteToWideChar");
    std::wstring result(static_cast<std::size_t>(length), L'\0');
    MultiByteToWideChar(codePage, flags, text.data(), static_cast<int>(text.size()), result.data(), length);
    return result;
}

// The MSVC streams sit on the CRT, which sets errno.
std::error_code lastFileError()
{
    int error = errno;
    return {error ? error : EIO, std::generic_category()};
}

std::wstring toCrlf(std::wstring_view text)
{
    std::wstring result;
    result.reserve(text.size() + text.size() / 16);
    for (wchar_t c : text) {
        if (c == L'\r')
            continue;
        if (c == L'\n')
            result += L'\r';
        result += c;
    }
    return result;
}

}

std::string toUtf8(std::wstring_view text)
{
    if (text.empty())
        return {};
    int length = WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), nullptr, 0, nullptr,
                                     nullptr);
    std::string result(static_cast<std::size_t>(length), '\0');
    WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), result.data(), length, nullptr,
                        nullptr);
    return result;
}

std::wstring fromUtf8(std::string_view text)
{
    return decode(CP_UTF8, 0, text);
}

std::wstring fromAnsi(std::string_view text)
{
    return decode(CP_ACP, 0, text);
}

std::wstring readTextFile(const std::filesystem::path& path)
{
    std::ifstream file(path, std::ios::binary);
    if (!file)
        throw std::system_error(lastFileError(), "open");
    std::string bytes((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());

    std::string_view view(bytes);
    if (view.substr(0, 3) == "\xEF\xBB\xBF")
        view.remove_prefix(3);

    std::wstring text;
    try {
        text = decode(CP_UTF8, MB_ERR_INVALID_CHARS, view);
    } catch (const std::system_error&) {
        text = decode(CP_ACP, 0, view);
    }
    return toCrlf(text);
}

void writeTextFile(const std::filesystem::path& path, std::wstring_view text)
{
    std::ofstream file(path, std::ios::binary | std::ios::trunc);
    std::string bytes = toUtf8(text);
    if (!file || !file.write(bytes.data(), static_cast<std::streamsize>(bytes.size())))
        throw std::system_error(lastFileError(), "write");
}

}
