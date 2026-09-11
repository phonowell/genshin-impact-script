#Requires AutoHotkey v2.0

class FakeCaptureService {
    __New() {
        this.hasBitmap := false
        this.colors := Map()
    }

    HasBitmap() {
        return this.hasBitmap
    }

    GetColor(point) {
        key := point["x"] "," point["y"]
        return this.colors.Has(key) ? this.colors[key] : -1
    }
}
