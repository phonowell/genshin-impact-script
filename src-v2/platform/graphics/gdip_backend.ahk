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
