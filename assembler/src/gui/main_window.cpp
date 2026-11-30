#include "main_window.hpp"

#include "list_view.hpp"
#include "serial/loader.hpp"
#include "serial/serial_port.hpp"
#include "text.hpp"

#include <commctrl.h>
#include <commdlg.h>

#include <algorithm>
#include <cstdio>

namespace gui {

namespace {

constexpr wchar_t kClassName[] = L"MipsAssembler";
constexpr wchar_t kAppName[] = L"MIPS Assembler";
constexpr wchar_t kAboutText[] =
    L"MIPS Assembler v2.0.0 for FPGA MIPS processor\n\n(C) 2022 Itai S. & Matan B.\n\nInspired by Dr. MIPS software";
constexpr wchar_t kFileFilter[] = L"Assembly files (*.asm)\0*.asm\0All files (*.*)\0*.*\0";

constexpr UINT WM_APP_BURN_DONE = WM_APP + 1;
constexpr std::size_t kMaxErrorsShown = 15;

enum : UINT {
    IDC_TABS = 10,
    IDC_EDITOR,
    IDC_ASSEMBLED,
    IDC_REGISTERS,
    IDC_STATUS,

    IDM_NEW = 100,
    IDM_OPEN,
    IDM_SAVE,
    IDM_SAVE_AS,
    IDM_ASSEMBLE,
    IDM_BURN,
    IDM_QUIT,
    IDM_ABOUT,
    IDM_HELP,
    IDM_SELECT_ALL,
    IDM_PORT_FIRST = 1000,
};

HMENU controlId(UINT id)
{
    return reinterpret_cast<HMENU>(static_cast<UINT_PTR>(id));
}

std::wstring hex(std::uint32_t value)
{
    wchar_t text[16];
    swprintf(text, std::size(text), L"0x%08X", value);
    return text;
}

std::wstring ascii(std::string_view text)
{
    return std::wstring(text.begin(), text.end());
}

}

bool MainWindow::registerClass(HINSTANCE instance)
{
    WNDCLASSW wc{};
    wc.lpfnWndProc = windowProc;
    wc.hInstance = instance;
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    wc.hIcon = LoadIconW(nullptr, IDI_APPLICATION);
    wc.hbrBackground = reinterpret_cast<HBRUSH>(COLOR_BTNFACE + 1);
    wc.lpszClassName = kClassName;
    return RegisterClassW(&wc) != 0;
}

HACCEL MainWindow::createAccelerators()
{
    ACCEL table[] = {
        {FVIRTKEY | FCONTROL, 'N', IDM_NEW},
        {FVIRTKEY | FCONTROL, 'O', IDM_OPEN},
        {FVIRTKEY | FCONTROL, 'S', IDM_SAVE},
        {FVIRTKEY | FCONTROL | FSHIFT, 'S', IDM_SAVE_AS},
        {FVIRTKEY | FCONTROL, 'M', IDM_ASSEMBLE},
        {FVIRTKEY | FCONTROL, 'B', IDM_BURN},
        {FVIRTKEY | FCONTROL, 'Q', IDM_QUIT},
        {FVIRTKEY | FCONTROL, 'A', IDM_SELECT_ALL},
        {FVIRTKEY, VK_F1, IDM_HELP},
    };
    return CreateAcceleratorTableW(table, static_cast<int>(std::size(table)));
}

bool MainWindow::create(HINSTANCE instance, int showCommand)
{
    CreateWindowExW(0, kClassName, kAppName, WS_OVERLAPPEDWINDOW, CW_USEDEFAULT, CW_USEDEFAULT, scaled(1200),
                    scaled(800), nullptr, nullptr, instance, this);
    if (!hwnd_)
        return false;
    ShowWindow(hwnd_, showCommand);
    UpdateWindow(hwnd_);
    return true;
}

LRESULT CALLBACK MainWindow::windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam)
{
    if (message == WM_NCCREATE) {
        auto* self = static_cast<MainWindow*>(reinterpret_cast<CREATESTRUCTW*>(lParam)->lpCreateParams);
        self->hwnd_ = hwnd;
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
    }
    auto* self = reinterpret_cast<MainWindow*>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
    if (!self)
        return DefWindowProcW(hwnd, message, wParam, lParam);
    return self->handleMessage(message, wParam, lParam);
}

LRESULT MainWindow::handleMessage(UINT message, WPARAM wParam, LPARAM lParam)
{
    switch (message) {
    case WM_CREATE:
        onCreate();
        return 0;

    case WM_SIZE:
        onSize();
        return 0;

    case WM_SETFOCUS:
        if (IsWindowVisible(editor_))
            SetFocus(editor_);
        return 0;

    case WM_GETMINMAXINFO: {
        auto* info = reinterpret_cast<MINMAXINFO*>(lParam);
        info->ptMinTrackSize.x = scaled(600);
        info->ptMinTrackSize.y = scaled(400);
        return 0;
    }

    case WM_COMMAND:
        onCommand(LOWORD(wParam), HIWORD(wParam), reinterpret_cast<HWND>(lParam));
        return 0;

    case WM_NOTIFY: {
        auto* header = reinterpret_cast<NMHDR*>(lParam);
        if (header->hwndFrom == tabs_ && header->code == TCN_SELCHANGE)
            showTab(TabCtrl_GetCurSel(tabs_));
        return 0;
    }

    case WM_INITMENUPOPUP:
        onInitMenuPopup(reinterpret_cast<HMENU>(wParam));
        return 0;

    case WM_APP_BURN_DONE:
        onBurnDone();
        return 0;

    case WM_CLOSE:
        if (confirmDiscard())
            DestroyWindow(hwnd_);
        return 0;

    case WM_DESTROY:
        onDestroy();
        return 0;
    }
    return DefWindowProcW(hwnd_, message, wParam, lParam);
}

void MainWindow::onCreate()
{
    auto instance = reinterpret_cast<HINSTANCE>(GetWindowLongPtrW(hwnd_, GWLP_HINSTANCE));
    font_ = CreateFontW(-scaled(15), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
                        CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, FIXED_PITCH | FF_MODERN, L"Courier New");
    auto guiFont = reinterpret_cast<WPARAM>(GetStockObject(DEFAULT_GUI_FONT));

    HMENU file = CreatePopupMenu();
    AppendMenuW(file, MF_STRING, IDM_NEW, L"&New\tCtrl+N");
    AppendMenuW(file, MF_STRING, IDM_OPEN, L"&Open...\tCtrl+O");
    AppendMenuW(file, MF_STRING, IDM_SAVE, L"&Save\tCtrl+S");
    AppendMenuW(file, MF_STRING, IDM_SAVE_AS, L"Save &As...\tCtrl+Shift+S");
    AppendMenuW(file, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(file, MF_STRING, IDM_ASSEMBLE, L"Asse&mble\tCtrl+M");
    AppendMenuW(file, MF_STRING, IDM_BURN, L"&Burn\tCtrl+B");
    AppendMenuW(file, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(file, MF_STRING, IDM_QUIT, L"&Quit\tCtrl+Q");
    portMenu_ = CreatePopupMenu();
    HMENU bar = CreateMenu();
    AppendMenuW(bar, MF_POPUP, reinterpret_cast<UINT_PTR>(file), L"&File");
    AppendMenuW(bar, MF_POPUP, reinterpret_cast<UINT_PTR>(portMenu_), L"&Port");
    AppendMenuW(bar, MF_STRING, IDM_ABOUT, L"&About");
    AppendMenuW(bar, MF_STRING, IDM_HELP, L"&Help");
    SetMenu(hwnd_, bar);

    tabs_ = CreateWindowExW(0, WC_TABCONTROLW, L"", WS_CHILD | WS_VISIBLE | WS_CLIPSIBLINGS, 0, 0, 0, 0, hwnd_,
                            controlId(IDC_TABS), instance, nullptr);
    SendMessageW(tabs_, WM_SETFONT, guiFont, FALSE);
    TCITEMW item{};
    item.mask = TCIF_TEXT;
    item.pszText = const_cast<wchar_t*>(L"Main");
    TabCtrl_InsertItem(tabs_, 0, &item);
    item.pszText = const_cast<wchar_t*>(L"Assembled");
    TabCtrl_InsertItem(tabs_, 1, &item);

    editor_ = CreateWindowExW(WS_EX_CLIENTEDGE, L"EDIT", L"",
                              WS_CHILD | WS_VISIBLE | WS_VSCROLL | WS_HSCROLL | ES_MULTILINE | ES_AUTOVSCROLL
                                  | ES_AUTOHSCROLL | ES_WANTRETURN | ES_NOHIDESEL,
                              0, 0, 0, 0, hwnd_, controlId(IDC_EDITOR), instance, nullptr);
    SendMessageW(editor_, WM_SETFONT, reinterpret_cast<WPARAM>(font_), FALSE);
    SendMessageW(editor_, EM_SETLIMITTEXT, 0, 0);
    int tabStop = 16;
    SendMessageW(editor_, EM_SETTABSTOPS, 1, reinterpret_cast<LPARAM>(&tabStop));

    assembledView_ = createListView(hwnd_, IDC_ASSEMBLED, font_, {{L"Address", 90}, {L"Code", 130}, {L"Source", 420}});
    ShowWindow(assembledView_, SW_HIDE);
    registerView_ = createListView(hwnd_, IDC_REGISTERS, font_, {{L"Register", 85}, {L"Value", 115}, {L"Decimal", 105}});

    status_ = CreateWindowExW(0, STATUSCLASSNAMEW, L"", WS_CHILD | WS_VISIBLE | SBARS_SIZEGRIP, 0, 0, 0, 0, hwnd_,
                              controlId(IDC_STATUS), instance, nullptr);

    // A USB-UART cable is never a Bluetooth port, so don't pick one by default.
    ports_ = mips::listSerialPorts();
    for (const auto& port : ports_) {
        if (!port.bluetooth) {
            selectedPort_ = port.name;
            break;
        }
    }

    fillRegisterView();
    updateTitle();
    setStatus(L"Ready");
}

void MainWindow::onSize()
{
    RECT client{};
    GetClientRect(hwnd_, &client);
    SendMessageW(status_, WM_SIZE, 0, 0);
    RECT statusRect{};
    GetWindowRect(status_, &statusRect);

    const int width = client.right;
    const int height = std::max(0, static_cast<int>(client.bottom - (statusRect.bottom - statusRect.top)));
    const int panelWidth = scaled(330);
    const int gap = scaled(4);
    const int tabsWidth = std::max(0, width - panelWidth - gap);

    MoveWindow(tabs_, 0, 0, tabsWidth, height, TRUE);
    RECT page{0, 0, tabsWidth, height};
    TabCtrl_AdjustRect(tabs_, FALSE, &page);
    const int pageHeight = std::max(0, static_cast<int>(page.bottom - page.top));
    for (HWND view : {editor_, assembledView_})
        SetWindowPos(view, HWND_TOP, page.left, page.top, std::max(0, static_cast<int>(page.right - page.left)),
                     pageHeight, SWP_NOACTIVATE);
    MoveWindow(registerView_, tabsWidth + gap, page.top, std::max(0, width - tabsWidth - 2 * gap), pageHeight, TRUE);

    int parts[] = {std::max(0, width - scaled(140)), -1};
    SendMessageW(status_, SB_SETPARTS, std::size(parts), reinterpret_cast<LPARAM>(parts));
    std::wstring port = selectedPort_.empty() ? L"No port" : L"Port: " + selectedPort_;
    SendMessageW(status_, SB_SETTEXTW, 1, reinterpret_cast<LPARAM>(port.c_str()));
}

void MainWindow::onCommand(UINT id, UINT code, HWND control)
{
    if (control == editor_) {
        if (code == EN_CHANGE)
            updateTitle();
        return;
    }
    if (control)
        return;

    if (id >= IDM_PORT_FIRST && id < IDM_PORT_FIRST + ports_.size()) {
        selectedPort_ = ports_[id - IDM_PORT_FIRST].name;
        onSize();
        return;
    }

    switch (id) {
    case IDM_NEW:
        newFile();
        break;
    case IDM_OPEN:
        openFile();
        break;
    case IDM_SAVE:
        save();
        break;
    case IDM_SAVE_AS:
        saveAs();
        break;
    case IDM_ASSEMBLE:
        if (assembleCurrent())
            showTab(1);
        break;
    case IDM_BURN:
        burn();
        break;
    case IDM_QUIT:
        SendMessageW(hwnd_, WM_CLOSE, 0, 0);
        break;
    case IDM_ABOUT:
        MessageBoxW(hwnd_, kAboutText, L"About", MB_OK | MB_ICONINFORMATION);
        break;
    case IDM_HELP:
        help_.show(hwnd_, font_);
        break;
    case IDM_SELECT_ALL:
        if (GetFocus() == editor_)
            SendMessageW(editor_, EM_SETSEL, 0, -1);
        break;
    }
}

void MainWindow::onInitMenuPopup(HMENU menu)
{
    if (menu == GetSubMenu(GetMenu(hwnd_), 0)) {
        EnableMenuItem(menu, IDM_BURN, MF_BYCOMMAND | (burnJob_.valid() ? MF_GRAYED : MF_ENABLED));
        return;
    }
    if (menu != portMenu_)
        return;

    while (GetMenuItemCount(portMenu_) > 0)
        DeleteMenu(portMenu_, 0, MF_BYPOSITION);

    ports_ = mips::listSerialPorts();
    if (ports_.empty()) {
        AppendMenuW(portMenu_, MF_STRING | MF_GRAYED, 0, L"No COM ports found");
        return;
    }
    for (std::size_t i = 0; i < ports_.size(); ++i) {
        UINT flags = MF_STRING | (ports_[i].name == selectedPort_ ? MF_CHECKED : MF_UNCHECKED);
        std::wstring label = ports_[i].name + (ports_[i].bluetooth ? L" (Bluetooth)" : L"");
        AppendMenuW(portMenu_, flags, IDM_PORT_FIRST + i, label.c_str());
    }
}

void MainWindow::onDestroy()
{
    if (burnJob_.valid()) {
        if (burnPort_)
            burnPort_->cancel();
        burnJob_.wait();
    }
    DeleteObject(font_);
    PostQuitMessage(0);
}

bool MainWindow::confirmDiscard()
{
    if (!SendMessageW(editor_, EM_GETMODIFY, 0, 0))
        return true;
    std::wstring name = path_.empty() ? L"Untitled" : path_.filename().wstring();
    std::wstring question = L"Do you want to save the changes to " + name + L"?";
    switch (MessageBoxW(hwnd_, question.c_str(), kAppName, MB_YESNOCANCEL | MB_ICONQUESTION)) {
    case IDYES:
        return save();
    case IDNO:
        return true;
    default:
        return false;
    }
}

void MainWindow::newFile()
{
    if (!confirmDiscard())
        return;
    SetWindowTextW(editor_, L"");
    SendMessageW(editor_, EM_SETMODIFY, FALSE, 0);
    path_.clear();
    assembled_ = {};
    fillAssembledView();
    showTab(0);
    updateTitle();
    setStatus(L"Ready");
}

void MainWindow::openFile()
{
    if (!confirmDiscard())
        return;

    std::wstring buffer(32768, L'\0');
    OPENFILENAMEW dialog{};
    dialog.lStructSize = sizeof(dialog);
    dialog.hwndOwner = hwnd_;
    dialog.lpstrFilter = kFileFilter;
    dialog.lpstrFile = buffer.data();
    dialog.nMaxFile = static_cast<DWORD>(buffer.size());
    dialog.Flags = OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;
    if (!GetOpenFileNameW(&dialog))
        return;

    std::filesystem::path path(buffer.c_str());
    std::wstring text;
    try {
        text = readTextFile(path);
    } catch (const std::system_error& e) {
        std::wstring message = L"Could not open " + path.filename().wstring() + L".\n\n" + fromAnsi(e.code().message());
        MessageBoxW(hwnd_, message.c_str(), kAppName, MB_ICONERROR);
        return;
    }

    SetWindowTextW(editor_, text.c_str());
    SendMessageW(editor_, EM_SETMODIFY, FALSE, 0);
    path_ = path;
    assembled_ = {};
    fillAssembledView();
    showTab(0);
    updateTitle();
    setStatus(L"Opened " + path_.filename().wstring());
}

bool MainWindow::save()
{
    return path_.empty() ? saveAs() : saveTo(path_);
}

bool MainWindow::saveAs()
{
    std::wstring buffer(32768, L'\0');
    std::wstring current = path_.empty() ? L"" : path_.filename().wstring();
    std::copy(current.begin(), current.end(), buffer.begin());

    OPENFILENAMEW dialog{};
    dialog.lStructSize = sizeof(dialog);
    dialog.hwndOwner = hwnd_;
    dialog.lpstrFilter = kFileFilter;
    dialog.lpstrFile = buffer.data();
    dialog.nMaxFile = static_cast<DWORD>(buffer.size());
    dialog.lpstrDefExt = L"asm";
    dialog.Flags = OFN_EXPLORER | OFN_OVERWRITEPROMPT | OFN_PATHMUSTEXIST;
    if (!GetSaveFileNameW(&dialog))
        return false;
    return saveTo(std::filesystem::path(buffer.c_str()));
}

bool MainWindow::saveTo(const std::filesystem::path& path)
{
    try {
        writeTextFile(path, editorText());
    } catch (const std::system_error& e) {
        std::wstring message = L"Could not save " + path.filename().wstring() + L".\n\n" + fromAnsi(e.code().message());
        MessageBoxW(hwnd_, message.c_str(), kAppName, MB_ICONERROR);
        return false;
    }
    path_ = path;
    SendMessageW(editor_, EM_SETMODIFY, FALSE, 0);
    updateTitle();
    setStatus(L"Saved " + path_.filename().wstring());
    return true;
}

bool MainWindow::assembleCurrent()
{
    assembled_ = mips::assemble(toUtf8(editorText()));
    fillAssembledView();
    if (!assembled_.ok()) {
        setStatus(L"Assembly failed");
        showErrors(assembled_.errors);
        return false;
    }

    auto count = assembled_.instructions.size();
    setStatus(L"Assembled " + std::to_wstring(count) + (count == 1 ? L" instruction (" : L" instructions (")
              + std::to_wstring(count + mips::kTrailingNops + 1) + L" of "
              + std::to_wstring(mips::kInstructionMemoryWords) + L" words)");
    return true;
}

void MainWindow::burn()
{
    if (burnJob_.valid())
        return;
    if (!assembleCurrent())
        return;
    if (assembled_.instructions.empty()) {
        MessageBoxW(hwnd_, L"There are no instructions to burn.", kAppName, MB_ICONWARNING);
        return;
    }
    if (selectedPort_.empty()) {
        MessageBoxW(hwnd_, L"No COM port is selected. Choose one from the Port menu.", kAppName, MB_ICONWARNING);
        return;
    }

    std::shared_ptr<mips::SerialPort> port;
    try {
        port = std::make_shared<mips::SerialPort>(selectedPort_, mips::kBaudRate);
    } catch (const std::exception& e) {
        MessageBoxW(hwnd_, fromAnsi(e.what()).c_str(), L"Burn failed", MB_ICONERROR);
        return;
    }

    burnPort_ = port;
    HWND hwnd = hwnd_;
    burnJob_ = std::async(std::launch::async, [port, program = assembled_.words(), hwnd] {
        BurnOutcome outcome;
        try {
            outcome.registers = mips::runProgram(*port, program);
        } catch (const mips::OperationCancelled&) {
            outcome.cancelled = true;
        } catch (const std::exception& e) {
            outcome.error = fromAnsi(e.what());
        }
        PostMessageW(hwnd, WM_APP_BURN_DONE, 0, 0);
        return outcome;
    });
    setStatus(L"Burning to " + selectedPort_ + L"...");
}

void MainWindow::onBurnDone()
{
    if (!burnJob_.valid())
        return;
    BurnOutcome outcome = burnJob_.get();
    std::wstring port = burnPort_ ? burnPort_->name() : L"";
    burnPort_.reset();

    if (outcome.registers) {
        registers_ = *outcome.registers;
        fillRegisterView();
        setStatus(L"Registers received from " + port);
    } else if (!outcome.cancelled) {
        setStatus(L"Burn failed");
        MessageBoxW(hwnd_, outcome.error.c_str(), L"Burn failed", MB_ICONERROR);
    }
}

void MainWindow::showTab(int index)
{
    TabCtrl_SetCurSel(tabs_, index);
    ShowWindow(editor_, index == 0 ? SW_SHOW : SW_HIDE);
    ShowWindow(assembledView_, index == 1 ? SW_SHOW : SW_HIDE);
    if (index == 0)
        SetFocus(editor_);
}

void MainWindow::showErrors(const std::vector<mips::Diagnostic>& errors)
{
    std::wstring message = L"Assembly failed with " + std::to_wstring(errors.size())
                           + (errors.size() == 1 ? L" error:\n\n" : L" errors:\n\n");
    for (std::size_t i = 0; i < errors.size() && i < kMaxErrorsShown; ++i)
        message += L"Line " + std::to_wstring(errors[i].line) + L": " + fromUtf8(errors[i].message) + L"\n";
    if (errors.size() > kMaxErrorsShown)
        message += L"...and " + std::to_wstring(errors.size() - kMaxErrorsShown) + L" more";

    showTab(0);
    MessageBoxW(hwnd_, message.c_str(), L"Assembly errors", MB_ICONERROR | MB_OK);

    if (errors.empty())
        return;
    auto start = SendMessageW(editor_, EM_LINEINDEX, static_cast<WPARAM>(errors.front().line - 1), 0);
    if (start < 0)
        return;
    auto length = SendMessageW(editor_, EM_LINELENGTH, static_cast<WPARAM>(start), 0);
    SendMessageW(editor_, EM_SETSEL, static_cast<WPARAM>(start), start + length);
    SendMessageW(editor_, EM_SCROLLCARET, 0, 0);
    SetFocus(editor_);
}

void MainWindow::fillAssembledView()
{
    std::vector<std::vector<std::wstring>> rows;
    for (const auto& instruction : assembled_.instructions) {
        std::string source;
        for (const auto& label : instruction.labels)
            source += label + ": ";
        source += instruction.text;
        rows.push_back({std::to_wstring(instruction.address), hex(instruction.word), fromUtf8(source)});
    }
    if (!rows.empty()) {
        auto address = static_cast<std::uint32_t>(rows.size() * 4);
        for (std::size_t i = 0; i < mips::kTrailingNops; ++i, address += 4)
            rows.push_back({std::to_wstring(address), hex(0), L"(nop)"});
        rows.push_back({std::to_wstring(address), hex(mips::kEndMarker), L"(end marker)"});
    }
    setRows(assembledView_, rows);
}

void MainWindow::fillRegisterView()
{
    std::vector<std::vector<std::wstring>> rows;
    for (std::size_t i = 0; i < registers_.size(); ++i)
        rows.push_back({ascii(mips::registerName(i)), hex(registers_[i]),
                        std::to_wstring(static_cast<std::int32_t>(registers_[i]))});
    setRows(registerView_, rows);
}

void MainWindow::updateTitle()
{
    std::wstring title = path_.empty() ? L"Untitled" : path_.filename().wstring();
    if (SendMessageW(editor_, EM_GETMODIFY, 0, 0))
        title += L"*";
    title += L" - ";
    title += kAppName;
    SetWindowTextW(hwnd_, title.c_str());
}

void MainWindow::setStatus(const std::wstring& text)
{
    SendMessageW(status_, SB_SETTEXTW, 0, reinterpret_cast<LPARAM>(text.c_str()));
}

std::wstring MainWindow::editorText() const
{
    int length = GetWindowTextLengthW(editor_);
    std::wstring text(static_cast<std::size_t>(length) + 1, L'\0');
    GetWindowTextW(editor_, text.data(), length + 1);
    text.resize(static_cast<std::size_t>(length));
    return text;
}

}
