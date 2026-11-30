#pragma once

#include <windows.h>

namespace gui {

class HelpWindow {
public:
    static bool registerClass(HINSTANCE instance);

    void show(HWND owner, HFONT font);

private:
    static LRESULT CALLBACK windowProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam);

    HWND hwnd_ = nullptr;
};

}
