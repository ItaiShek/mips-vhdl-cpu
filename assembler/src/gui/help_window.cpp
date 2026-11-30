#include "help_window.hpp"

#include "core/isa.hpp"
#include "list_view.hpp"
#include "text.hpp"

#include <string>
#include <vector>

namespace gui {

namespace {

constexpr wchar_t kClassName[] = L"MipsAssemblerHelp";
constexpr int kCloseButtonId = 1;

constexpr wchar_t kNotes[] =
    L"Comments start with #. A label (name:) can be on its own line or before an instruction.\r\n"
    L"Immediates and offsets are decimal or hex (0x1F), from -32768 to 32767.\r\n"
    L"beq takes a label or an offset in instructions, counted from the next instruction.\r\n"
    L"Up to 58 instructions (64 words minus 5 NOPs and the end marker).\r\n"
    L"Data memory is 256 bytes; lw and sw use byte addresses 0 to 252.";

}

bool HelpWindow::registerClass(HINSTANCE instance)
{
    WNDCLASSW wc{};
    wc.lpfnWndProc = windowProc;
    wc.hInstance = instance;
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    wc.hbrBackground = reinterpret_cast<HBRUSH>(COLOR_BTNFACE + 1);
    wc.lpszClassName = kClassName;
    return RegisterClassW(&wc) != 0;
}

void HelpWindow::show(HWND owner, HFONT font)
{
    if (hwnd_ && IsWindow(hwnd_)) {
        SetForegroundWindow(hwnd_);
        return;
    }

    auto instance = reinterpret_cast<HINSTANCE>(GetWindowLongPtrW(owner, GWLP_HINSTANCE));
    const int width = scaled(640), height = scaled(470);
    RECT frame{0, 0, width, height};
    const DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;
    AdjustWindowRect(&frame, style, FALSE);

    RECT ownerRect{};
    GetWindowRect(owner, &ownerRect);
    hwnd_ = CreateWindowExW(0, kClassName, L"Instructions supported by the CPU", style,
                            ownerRect.left + scaled(80), ownerRect.top + scaled(80), frame.right - frame.left,
                            frame.bottom - frame.top, owner, nullptr, instance, this);

    const int margin = scaled(10);
    const int buttonWidth = scaled(80), buttonHeight = scaled(28);
    const int notesHeight = scaled(90);
    const int tableHeight = height - 4 * margin - notesHeight - buttonHeight;

    HWND table = createListView(hwnd_, 0, font, {{L"Instruction", 260}, {L"Operation", 340}});
    MoveWindow(table, margin, margin, width - 2 * margin, tableHeight, FALSE);

    std::vector<std::vector<std::wstring>> rows;
    for (const auto& instruction : mips::instructionSet()) {
        std::string example(instruction.example), operation(instruction.operation);
        rows.push_back({fromUtf8(example), fromUtf8(operation)});
    }
    setRows(table, rows);

    HWND notes = CreateWindowExW(0, L"STATIC", kNotes, WS_CHILD | WS_VISIBLE, margin, 2 * margin + tableHeight,
                                 width - 2 * margin, notesHeight, hwnd_, nullptr, instance, nullptr);
    SendMessageW(notes, WM_SETFONT, reinterpret_cast<WPARAM>(GetStockObject(DEFAULT_GUI_FONT)), FALSE);

    HWND close = CreateWindowExW(0, L"BUTTON", L"Close", WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_DEFPUSHBUTTON,
                                 (width - buttonWidth) / 2, height - margin - buttonHeight, buttonWidth,
                                 buttonHeight, hwnd_, reinterpret_cast<HMENU>(static_cast<INT_PTR>(kCloseButtonId)),
                                 instance, nullptr);
    SendMessageW(close, WM_SETFONT, reinterpret_cast<WPARAM>(GetStockObject(DEFAULT_GUI_FONT)), FALSE);

    ShowWindow(hwnd_, SW_SHOW);
}

LRESULT CALLBACK HelpWindow::windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
    if (message == WM_NCCREATE) {
        auto* create = reinterpret_cast<CREATESTRUCTW*>(lParam);
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(create->lpCreateParams));
    }
    auto* self = reinterpret_cast<HelpWindow*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));

    switch (message) {
    case WM_COMMAND:
        if (LOWORD(wParam) == kCloseButtonId || LOWORD(wParam) == IDCANCEL)
            DestroyWindow(hwnd);
        return 0;
    case WM_NCDESTROY:
        if (self)
            self->hwnd_ = nullptr;
        break;
    }
    return DefWindowProcW(hwnd, message, wParam, lParam);
}

}
