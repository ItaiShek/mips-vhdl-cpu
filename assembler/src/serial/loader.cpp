#include "loader.hpp"

#include <stdexcept>
#include <string>

namespace mips {

RegisterFile runProgram(SerialPort& port, const std::vector<std::uint32_t>& program, unsigned long timeoutMs)
{
    // Drop stale bytes from an earlier run that timed out.
    port.purge();
    port.write(toBytes(buildLoadImage(program)));

    std::vector<std::uint8_t> dump(kRegisterDumpBytes);
    std::size_t received = port.read(dump.data(), dump.size(), timeoutMs);
    if (received == 0)
        throw std::runtime_error("No response from the FPGA within " + std::to_string(timeoutMs / 1000)
                                 + " s. Check the cable and the selected port, press KEY3 and try again.");
    if (received != dump.size())
        throw std::runtime_error("Incomplete register dump: received " + std::to_string(received) + " of "
                                 + std::to_string(dump.size()) + " bytes. Press KEY3 and try again.");
    return decodeRegisters(dump);
}

}
