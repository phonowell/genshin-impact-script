#Requires AutoHotkey v2.0

class FakeCaptureService {
    __New() {
        this.hasBitmap := false
        this.colors := Map()
        this.frozen := false
        this.refreshCount := 0
    }

    Refresh() {
        this.refreshCount += 1
        return this.hasBitmap
    }

    Freeze() {
        this.frozen := true
    }

    Unfreeze() {
        this.frozen := false
    }

    FindColor(color, area) {
        return 0
    }

    HasBitmap() {
        return this.hasBitmap
    }

    GetColor(point) {
        key := point["x"] "," point["y"]
        return this.colors.Has(key) ? this.colors[key] : -1
    }
}
