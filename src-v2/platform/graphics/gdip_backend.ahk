class GdipBackend {
    Startup() {
        if !DllCall("GetModuleHandle", "str", "gdiplus", "ptr") {
            DllCall("LoadLibrary", "str", "gdiplus", "ptr")
        }

        input := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
        NumPut("uint", 1, input, 0)

        token := 0
        status := DllCall(
            "gdiplus\GdiplusStartup",
            "ptr*", &token,
            "ptr", input,
            "ptr", 0,
            "int"
        )

        return status ? 0 : token
    }

    Shutdown(token) {
        if token {
            DllCall("gdiplus\GdiplusShutdown", "ptr", token)
        }
    }

    CaptureClientArea(hwnd) {
        rect := Buffer(16, 0)
        if !DllCall("GetClientRect", "ptr", hwnd, "ptr", rect) {
            return 0
        }

        width := NumGet(rect, 8, "int")
        height := NumGet(rect, 12, "int")
        if (width <= 0 || height <= 0) {
            return 0
        }

        screenDC := DllCall("GetDC", "ptr", 0, "ptr")
        memDC := screenDC ? DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr") : 0
        hbm := memDC ? DllCall("CreateCompatibleBitmap", "ptr", screenDC, "int", width, "int", height, "ptr") : 0
        if !hbm {
            if memDC {
                DllCall("DeleteDC", "ptr", memDC)
            }
            if screenDC {
                DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
            }
            return 0
        }

        oldObj := DllCall("SelectObject", "ptr", memDC, "ptr", hbm, "ptr")

        if !DllCall("PrintWindow", "ptr", hwnd, "ptr", memDC, "uint", 3) {
            origin := Buffer(8, 0)
            DllCall("ClientToScreen", "ptr", hwnd, "ptr", origin)
            DllCall(
                "BitBlt",
                "ptr", memDC, "int", 0, "int", 0, "int", width, "int", height,
                "ptr", screenDC,
                "int", NumGet(origin, 0, "int"),
                "int", NumGet(origin, 4, "int"),
                "uint", 0x00CC0020
            )
        }

        DllCall("SelectObject", "ptr", memDC, "ptr", oldObj)
        DllCall("DeleteDC", "ptr", memDC)
        DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)

        bitmap := 0
        status := DllCall(
            "gdiplus\GdipCreateBitmapFromHBITMAP",
            "ptr", hbm,
            "ptr", 0,
            "ptr*", &bitmap,
            "int"
        )
        DllCall("DeleteObject", "ptr", hbm)

        return status ? 0 : bitmap
    }

    FindPixel(bitmap, rgb, x1, y1, x2, y2) {
        width := x2 - x1 + 1
        height := y2 - y1 + 1
        if (width <= 0 || height <= 0) {
            return 0
        }

        rect := Buffer(16, 0)
        NumPut("int", x1, rect, 0)
        NumPut("int", y1, rect, 4)
        NumPut("int", width, rect, 8)
        NumPut("int", height, rect, 12)

        data := Buffer(32, 0)
        status := DllCall(
            "gdiplus\GdipBitmapLockBits",
            "ptr", bitmap,
            "ptr", rect,
            "uint", 1,
            "int", 0x26200A,
            "ptr", data,
            "int"
        )
        if status {
            return 0
        }

        stride := NumGet(data, 8, "int")
        scan0 := NumGet(data, 16, "ptr")
        target := rgb & 0xFFFFFF
        found := 0

        row := 0
        while (row < height && !found) {
            rowPtr := scan0 + row * stride
            col := 0
            while (col < width) {
                if (NumGet(rowPtr, col * 4, "uint") & 0xFFFFFF) = target {
                    found := Map("x", x1 + col, "y", y1 + row)
                    break
                }
                col += 1
            }
            row += 1
        }

        DllCall("gdiplus\GdipBitmapUnlockBits", "ptr", bitmap, "ptr", data)
        return found
    }

    GetPixel(bitmap, x, y) {
        argb := 0
        status := DllCall(
            "gdiplus\GdipBitmapGetPixel",
            "ptr", bitmap,
            "int", x,
            "int", y,
            "uint*", &argb,
            "int"
        )

        return status ? -1 : argb
    }

    DisposeImage(bitmap) {
        if bitmap {
            DllCall("gdiplus\GdipDisposeImage", "ptr", bitmap)
        }
    }
}
