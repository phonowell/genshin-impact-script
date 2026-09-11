class CaptureService {
    __New(window, logger := "", backend := "") {
        this.window := window
        this.logger := logger
        this.backend := IsObject(backend) ? backend : GdipBackend()
        this.token := 0
        this.bitmap := 0
        this.lastRefreshAt := 0
        this.frozen := 0
    }

    Start() {
        if this.token {
            return
        }

        this.token := this.backend.Startup()
        if IsObject(this.logger) {
            this.logger.Info("Capture service started")
        }
    }

    Stop() {
        this.DisposeBitmap()
        if this.token {
            this.backend.Shutdown(this.token)
            this.token := 0
        }
    }

    Freeze() {
        this.frozen += 1
    }

    Unfreeze() {
        this.frozen := Max(0, this.frozen - 1)
    }

    Refresh() {
        if this.frozen {
            return this.HasBitmap()
        }

        if !this.token {
            this.Start()
        }

        if !this.window.Exists() || !this.window.IsActive() {
            this.DisposeBitmap()
            return false
        }

        hwnd := this.window.GetId()
        if !hwnd {
            this.DisposeBitmap()
            return false
        }

        bitmap := this.backend.CaptureClientArea(hwnd)
        if !bitmap {
            this.DisposeBitmap()
            return false
        }

        this.DisposeBitmap()
        this.bitmap := bitmap
        this.lastRefreshAt := A_TickCount
        return true
    }

    HasBitmap() {
        return !!this.bitmap
    }

    GetColor(point) {
        if !this.bitmap {
            return -1
        }

        argb := this.backend.GetPixel(this.bitmap, point["x"], point["y"])
        if (argb < 0) {
            return -1
        }

        return argb & 0xFFFFFF
    }

    FindColor(color, area) {
        if !this.bitmap {
            return 0
        }

        return this.backend.FindPixel(
            this.bitmap,
            color,
            area["x1"],
            area["y1"],
            area["x2"],
            area["y2"]
        )
    }

    DisposeBitmap() {
        if this.bitmap {
            this.backend.DisposeImage(this.bitmap)
            this.bitmap := 0
        }
    }
}
