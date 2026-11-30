#include "help_window.hpp"
#include "main_window.hpp"

#include <windows.h>

#include <commctrl.h>

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE, PWSTR, int showCommand)
{
    INITCOMMONCONTROLSEX controls{sizeof(controls), ICC_TAB_CLASSES | ICC_LISTVIEW_CLASSES | ICC_BAR_CLASSES};
    InitCommonControlsEx(&controls);

    if (!gui::MainWindow::registerClass(instance) || !gui::HelpWindow::registerClass(instance))
        return 1;

    gui::MainWindow window;
    if (!window.create(instance, showCommand))
        return 1;

    HACCEL accelerators = gui::MainWindow::createAccelerators();
    MSG message{};
    while (GetMessageW(&message, nullptr, 0, 0) > 0) {
        if (!TranslateAcceleratorW(window.hwnd(), accelerators, &message)) {
            TranslateMessage(&message);
            DispatchMessageW(&message);
        }
    }
    DestroyAcceleratorTable(accelerators);
    return static_cast<int>(message.wParam);
}
