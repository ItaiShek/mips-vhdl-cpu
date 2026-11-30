#pragma once

#include <windows.h>

#include <initializer_list>
#include <string>
#include <vector>

namespace gui {

struct Column {
    const wchar_t* title;
    int width;
};

// Report-style list view with a blue header.
HWND createListView(HWND parent, int id, HFONT font, std::initializer_list<Column> columns);

void setRows(HWND list, const std::vector<std::vector<std::wstring>>& rows);

int scaled(int pixels);

}
