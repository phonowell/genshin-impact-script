#Requires AutoHotkey v2.0

class FakeColorService {
    __New() {
        this.findAllCallback := ObjBindMethod(this, "DefaultFindAll")
        this.findAnyCallback := ObjBindMethod(this, "DefaultFindAny")
        this.findColorCallback := ObjBindMethod(this, "DefaultFindColor")
        this.getColorCallback := ObjBindMethod(this, "DefaultGetColor")
    }

    SetFindColorCallback(callback) {
        this.findColorCallback := callback
    }

    SetFindAllCallback(callback) {
        this.findAllCallback := callback
    }

    SetFindAnyCallback(callback) {
        this.findAnyCallback := callback
    }

    SetGetColorCallback(callback) {
        this.getColorCallback := callback
    }

    FindAllColors(colors, area, step := 2) {
        return this.findAllCallback.Call(colors, area, step)
    }

    FindAnyColor(colors, area, step := 2) {
        return this.findAnyCallback.Call(colors, area, step)
    }

    FindColor(color, area) {
        return this.findColorCallback.Call(color, area)
    }

    GetColor(point) {
        return this.getColorCallback.Call(point)
    }

    DefaultFindAll(colors, area, step := 2) {
        return false
    }

    DefaultFindAny(colors, area, step := 2) {
        return false
    }

    DefaultFindColor(color, area) {
        return false
    }

    DefaultGetColor(point) {
        return -1
    }
}
