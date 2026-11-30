#include "serial_port.hpp"

#include <windows.h>

#include <algorithm>
#include <cwctype>
#include <system_error>

namespace mips {

namespace {

[[noreturn]] void throwLastError(const std::string& what)
{
    throw std::system_error(static_cast<int>(GetLastError()), std::system_category(), what);
}

// Port names are ASCII.
std::string narrow(const std::wstring& text)
{
    std::string result;
    for (wchar_t c : text)
        result += static_cast<char>(c);
    return result;
}

class Event {
public:
    Event() : handle_(CreateEventW(nullptr, TRUE, FALSE, nullptr))
    {
        if (!handle_)
            throwLastError("CreateEvent");
    }
    ~Event() { CloseHandle(handle_); }
    Event(const Event&) = delete;
    Event& operator=(const Event&) = delete;
    HANDLE get() const { return handle_; }

private:
    HANDLE handle_;
};

unsigned long portNumber(const std::wstring& name)
{
    auto digits = std::find_if(name.begin(), name.end(), [](wchar_t c) { return std::iswdigit(c) != 0; });
    unsigned long number = 0;
    for (auto it = digits; it != name.end() && std::iswdigit(*it); ++it)
        number = number * 10 + static_cast<unsigned long>(*it - L'0');
    return number;
}

}

SerialPort::SerialPort(const std::wstring& name, unsigned long baudRate) : name_(name)
{
    // The \\.\ prefix is required for COM10 and above.
    std::wstring path = L"\\\\.\\" + name;
    HANDLE handle = CreateFileW(path.c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING,
                                FILE_FLAG_OVERLAPPED, nullptr);
    if (handle == INVALID_HANDLE_VALUE)
        throwLastError("Could not open " + narrow(name));
    handle_ = handle;

    cancelEvent_ = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    if (!cancelEvent_) {
        CloseHandle(handle_);
        throwLastError("CreateEvent");
    }

    DCB dcb{};
    dcb.DCBlength = sizeof(dcb);
    if (!GetCommState(handle_, &dcb)) {
        auto error = GetLastError();
        CloseHandle(cancelEvent_);
        CloseHandle(handle_);
        throw std::system_error(static_cast<int>(error), std::system_category(), "GetCommState");
    }
    dcb.BaudRate = baudRate;
    dcb.ByteSize = 8;
    dcb.Parity = NOPARITY;
    dcb.StopBits = ONESTOPBIT;
    dcb.fBinary = TRUE;
    dcb.fParity = FALSE;
    dcb.fOutxCtsFlow = FALSE;
    dcb.fOutxDsrFlow = FALSE;
    dcb.fDtrControl = DTR_CONTROL_ENABLE;
    dcb.fDsrSensitivity = FALSE;
    dcb.fOutX = FALSE;
    dcb.fInX = FALSE;
    dcb.fNull = FALSE;
    dcb.fRtsControl = RTS_CONTROL_ENABLE;
    dcb.fAbortOnError = FALSE;
    if (!SetCommState(handle_, &dcb)) {
        auto error = GetLastError();
        CloseHandle(cancelEvent_);
        CloseHandle(handle_);
        throw std::system_error(static_cast<int>(error), std::system_category(), "SetCommState");
    }
}

SerialPort::~SerialPort()
{
    CloseHandle(cancelEvent_);
    CloseHandle(handle_);
}

void SerialPort::purge()
{
    if (!PurgeComm(handle_, PURGE_RXCLEAR | PURGE_TXCLEAR | PURGE_RXABORT | PURGE_TXABORT))
        throwLastError("PurgeComm");
}

void SerialPort::write(const std::vector<std::uint8_t>& data)
{
    // 9600 baud is about 1 ms per byte.
    COMMTIMEOUTS timeouts{};
    timeouts.WriteTotalTimeoutConstant = 1000;
    timeouts.WriteTotalTimeoutMultiplier = 2;
    if (!SetCommTimeouts(handle_, &timeouts))
        throwLastError("SetCommTimeouts");

    std::vector<std::uint8_t> buffer(data);
    std::size_t written = transfer(true, buffer.data(), buffer.size());
    if (written != buffer.size())
        throw std::runtime_error("Write to " + narrow(name_) + " timed out (" + std::to_string(written) + " of "
                                 + std::to_string(buffer.size()) + " bytes sent)");
}

std::size_t SerialPort::read(std::uint8_t* buffer, std::size_t size, unsigned long timeoutMs)
{
    COMMTIMEOUTS timeouts{};
    timeouts.ReadTotalTimeoutConstant = timeoutMs;
    if (!SetCommTimeouts(handle_, &timeouts))
        throwLastError("SetCommTimeouts");
    return transfer(false, buffer, size);
}

void SerialPort::cancel()
{
    SetEvent(cancelEvent_);
}

std::size_t SerialPort::transfer(bool isWrite, std::uint8_t* buffer, std::size_t size)
{
    if (WaitForSingleObject(cancelEvent_, 0) == WAIT_OBJECT_0)
        throw OperationCancelled();

    Event done;
    OVERLAPPED overlapped{};
    overlapped.hEvent = done.get();

    auto length = static_cast<DWORD>(size);
    BOOL started = isWrite ? WriteFile(handle_, buffer, length, nullptr, &overlapped)
                           : ReadFile(handle_, buffer, length, nullptr, &overlapped);
    if (!started && GetLastError() != ERROR_IO_PENDING)
        throwLastError(isWrite ? "WriteFile" : "ReadFile");

    HANDLE waits[] = {done.get(), cancelEvent_};
    DWORD transferred = 0;
    if (WaitForMultipleObjects(2, waits, FALSE, INFINITE) != WAIT_OBJECT_0) {
        CancelIoEx(handle_, &overlapped);
        GetOverlappedResult(handle_, &overlapped, &transferred, TRUE);
        throw OperationCancelled();
    }
    if (!GetOverlappedResult(handle_, &overlapped, &transferred, FALSE))
        throwLastError(isWrite ? "WriteFile" : "ReadFile");
    return transferred;
}

std::vector<SerialPortInfo> listSerialPorts()
{
    std::vector<SerialPortInfo> ports;
    HKEY key = nullptr;
    if (RegOpenKeyExW(HKEY_LOCAL_MACHINE, L"HARDWARE\\DEVICEMAP\\SERIALCOMM", 0, KEY_READ, &key) != ERROR_SUCCESS)
        return ports;

    for (DWORD index = 0;; ++index) {
        wchar_t valueName[256];
        DWORD valueNameLength = static_cast<DWORD>(std::size(valueName));
        wchar_t data[256];
        DWORD dataSize = sizeof(data);
        DWORD type = 0;
        LONG status = RegEnumValueW(key, index, valueName, &valueNameLength, nullptr, &type,
                                    reinterpret_cast<BYTE*>(data), &dataSize);
        if (status == ERROR_NO_MORE_ITEMS)
            break;
        if (status != ERROR_SUCCESS || type != REG_SZ)
            continue;
        // Value names are device paths such as \Device\BthModem0 or \Device\VCP0.
        std::wstring device(valueName, valueNameLength);
        ports.push_back({std::wstring(data, wcsnlen(data, dataSize / sizeof(wchar_t))),
                         device.find(L"Bth") != std::wstring::npos});
    }
    RegCloseKey(key);

    std::sort(ports.begin(), ports.end(), [](const SerialPortInfo& a, const SerialPortInfo& b) {
        auto na = portNumber(a.name), nb = portNumber(b.name);
        return na != nb ? na < nb : a.name < b.name;
    });
    return ports;
}

}
