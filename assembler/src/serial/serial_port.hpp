#pragma once

#include <cstddef>
#include <cstdint>
#include <stdexcept>
#include <string>
#include <vector>

namespace mips {

class OperationCancelled : public std::runtime_error {
public:
    OperationCancelled() : std::runtime_error("operation cancelled") {}
};

// 8N1, no flow control. Errors are thrown as std::system_error.
class SerialPort {
public:
    SerialPort(const std::wstring& name, unsigned long baudRate);
    ~SerialPort();

    SerialPort(const SerialPort&) = delete;
    SerialPort& operator=(const SerialPort&) = delete;

    void purge();
    void write(const std::vector<std::uint8_t>& data);

    // Returns fewer than size bytes if the timeout runs out first.
    std::size_t read(std::uint8_t* buffer, std::size_t size, unsigned long timeoutMs);

    // Safe to call from another thread; the pending and any later transfer throw OperationCancelled.
    void cancel();

    const std::wstring& name() const { return name_; }

private:
    std::size_t transfer(bool isWrite, std::uint8_t* buffer, std::size_t size);

    std::wstring name_;
    void* handle_ = nullptr;
    void* cancelEvent_ = nullptr;
};

struct SerialPortInfo {
    std::wstring name;
    bool bluetooth = false;
};

// Sorted by port number.
std::vector<SerialPortInfo> listSerialPorts();

}
