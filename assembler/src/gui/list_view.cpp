#include "list_view.hpp"

#include <commctrl.h>

namespace gui {

namespace {

constexpr COLORREF kHeaderColor = RGB(35, 186, 243);
constexpr COLORREF kHeaderText = RGB(255, 255, 255);

LRESULT drawHeader(NMCUSTOMDRAW* draw)
{
    switch (draw->dwDrawStage) {
    case CDDS_PREPAINT: {
        HBRUSH brush = CreateSolidBrush(kHeaderColor);
        FillRect(draw->hdc, &draw->rc, brush);
        DeleteObject(brush);
        return CDRF_NOTIFYITEMDRAW;
    }
    case CDDS_ITEMPREPAINT: {
        HBRUSH brush = CreateSolidBrush(kHeaderColor);
        FillRect(draw->hdc, &draw->rc, brush);
        DeleteObject(brush);

        RECT separator = draw->rc;
        separator.left = separator.right - 1;
        HBRUSH white = CreateSolidBrush(kHeaderText);
        FillRect(draw->hdc, &separator, white);
        DeleteObject(white);

        wchar_t text[64] = {};
        HDITEMW item{};
        item.mask = HDI_TEXT;
        item.pszText = text;
        item.cchTextMax = static_cast<int>(std::size(text));
        Header_GetItem(draw->hdr.hwndFrom, static_cast<int>(draw->dwItemSpec), &item);

        RECT textRect = draw->rc;
        textRect.left += scaled(6);
        SetTextColor(draw->hdc, kHeaderText);
        SetBkMode(draw->hdc, TRANSPARENT);
        DrawTextW(draw->hdc, text, -1, &textRect, DT_SINGLELINE | DT_VCENTER | DT_LEFT | DT_END_ELLIPSIS);
        return CDRF_SKIPDEFAULT;
    }
    default:
        return CDRF_DODEFAULT;
    }
}

// The header sends NM_CUSTOMDRAW to the list view, not to the list view's parent.
LRESULT CALLBACK listViewProc(HWND hwnd, UINT message, WPARAM wParam, LPARAM lParam, UINT_PTR, DWORD_PTR)
{
    if (message == WM_NOTIFY) {
        auto* header = reinterpret_cast<NMHDR*>(lParam);
        if (header->hwndFrom == ListView_GetHeader(hwnd) && header->code == NM_CUSTOMDRAW)
            return drawHeader(reinterpret_cast<NMCUSTOMDRAW*>(lParam));
    }
    if (message == WM_NCDESTROY)
        RemoveWindowSubclass(hwnd, listViewProc, 0);
    return DefSubclassProc(hwnd, message, wParam, lParam);
}

}

int scaled(int pixels)
{
    static const UINT dpi = GetDpiForSystem();
    return MulDiv(pixels, static_cast<int>(dpi), 96);
}

HWND createListView(HWND parent, int id, HFONT font, std::initializer_list<Column> columns)
{
    HWND list = CreateWindowExW(WS_EX_CLIENTEDGE, WC_LISTVIEWW, L"",
                                WS_CHILD | WS_VISIBLE | LVS_REPORT | LVS_SINGLESEL | LVS_SHOWSELALWAYS
                                    | LVS_NOSORTHEADER,
                                0, 0, 0, 0, parent, reinterpret_cast<HMENU>(static_cast<INT_PTR>(id)),
                                reinterpret_cast<HINSTANCE>(GetWindowLongPtrW(parent, GWLP_HINSTANCE)), nullptr);
    ListView_SetExtendedListViewStyle(list, LVS_EX_FULLROWSELECT | LVS_EX_GRIDLINES | LVS_EX_DOUBLEBUFFER);
    SendMessageW(list, WM_SETFONT, reinterpret_cast<WPARAM>(font), FALSE);

    int index = 0;
    for (const auto& column : columns) {
        LVCOLUMNW lvc{};
        lvc.mask = LVCF_TEXT | LVCF_WIDTH;
        lvc.pszText = const_cast<wchar_t*>(column.title);
        lvc.cx = scaled(column.width);
        ListView_InsertColumn(list, index++, &lvc);
    }

    SetWindowSubclass(list, listViewProc, 0, 0);
    return list;
}

void setRows(HWND list, const std::vector<std::vector<std::wstring>>& rows)
{
    SendMessageW(list, WM_SETREDRAW, FALSE, 0);
    ListView_DeleteAllItems(list);
    for (std::size_t r = 0; r < rows.size(); ++r) {
        for (std::size_t c = 0; c < rows[r].size(); ++c) {
            LVITEMW item{};
            item.mask = LVIF_TEXT;
            item.iItem = static_cast<int>(r);
            item.iSubItem = static_cast<int>(c);
            item.pszText = const_cast<wchar_t*>(rows[r][c].c_str());
            if (c == 0)
                ListView_InsertItem(list, &item);
            else
                ListView_SetItem(list, &item);
        }
    }
    SendMessageW(list, WM_SETREDRAW, TRUE, 0);
    InvalidateRect(list, nullptr, TRUE);
}

}
