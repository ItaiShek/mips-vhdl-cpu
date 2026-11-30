#pragma once

#include "core/assembler.hpp"
#include "core/load_image.hpp"
#include "help_window.hpp"
#include "serial/serial_port.hpp"

#include <windows.h>

#include <filesystem>
#include <future>
#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace gui {

class MainWindow {
public:
    static bool registerClass(HINSTANCE instance);
    static HACCEL createAccelerators();

    bool create(HINSTANCE instance, int showCommand);
    HWND hwnd() const { return hwnd_; }

private:
    struct BurnOutcome {
        std::optional<mips::RegisterFile> registers;
        std::wstring error;
        bool cancelled = false;
    };

    static LRESULT CALLBACK windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam);
    LRESULT handleMessage(UINT message, WPARAM wParam, LPARAM lParam);

    void onCreate();
    void onSize();
    void onCommand(UINT id, UINT code, HWND control);
    void onInitMenuPopup(HMENU menu);
    void onBurnDone();
    void onDestroy();

    bool confirmDiscard();
    void newFile();
    void openFile();
    bool save();
    bool saveAs();
    bool saveTo(const std::filesystem::path& path);

    bool assembleCurrent();
    void burn();

    void showTab(int index);
    void showErrors(const std::vector<mips::Diagnostic>& errors);
    void fillAssembledView();
    void fillRegisterView();
    void updateTitle();
    void setStatus(const std::wstring& text);
    std::wstring editorText() const;

    HWND hwnd_ = nullptr;
    HWND tabs_ = nullptr;
    HWND editor_ = nullptr;
    HWND assembledView_ = nullptr;
    HWND registerView_ = nullptr;
    HWND status_ = nullptr;
    HMENU portMenu_ = nullptr;
    HFONT font_ = nullptr;

    std::filesystem::path path_;
    mips::AssemblyResult assembled_;
    mips::RegisterFile registers_{};

    std::vector<mips::SerialPortInfo> ports_;
    std::wstring selectedPort_;
    std::shared_ptr<mips::SerialPort> burnPort_;
    std::future<BurnOutcome> burnJob_;

    HelpWindow help_;
};

}
