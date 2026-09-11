#Requires AutoHotkey v2.0

class FakeGdipBackend {
    __New() {
        this.nextBitmap := 1
        this.pixels := Map()
        this.disposed := []
        this.startupCount := 0
        this.shutdownCount := 0
    }

    Startup() {
        this.startupCount += 1
        return this.startupCount
    }

    Shutdown(token) {
        this.shutdownCount += 1
    }

    CaptureClientArea(hwnd) {
        return this.nextBitmap
    }

    FindPixel(bitmap, rgb, x1, y1, x2, y2) {
        return 0
    }

    GetPixel(bitmap, x, y) {
        key := x "," y
        return this.pixels.Has(key) ? this.pixels[key] : -1
    }

    DisposeImage(bitmap) {
        this.disposed.Push(bitmap)
    }
}
