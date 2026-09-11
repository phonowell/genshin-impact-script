#Requires AutoHotkey v2.0

class FakeInputService {
    __New() {
        this.events := []
        this.pressed := Map()
        this.mousePos := [0, 0]
    }

    MapKeyName(name) {
        return NormalizeKeyName(name)
    }

    ToHotkeyName(spec) {
        return KeySpecToHotkeyName(spec)
    }

    IsPressing(keyName) {
        return this.pressed.Has(StrLower(Trim(keyName)))
            && this.pressed[StrLower(Trim(keyName))]
    }

    SetPressed(keyName, pressed := true) {
        this.pressed[StrLower(Trim(keyName))] := pressed
    }

    Press(spec) {
        this.events.Push("press|" spec)
    }

    KeyDown(keyName) {
        this.events.Push("down|" keyName)
    }

    KeyUp(keyName) {
        this.events.Push("up|" keyName)
    }

    KeyPress(keyName, holdMs := 30) {
        this.KeyDown(keyName)
        this.KeyUp(keyName)
    }

    Click(buttonName := "Left") {
        this.events.Push("click|" buttonName)
    }

    ClickAt(x, y) {
        this.events.Push(Format("clickat|{1}|{2}", x, y))
    }

    MouseMoveTo(x, y) {
        this.mousePos := [x, y]
        this.events.Push(Format("moveto|{1}|{2}", x, y))
    }

    MouseMoveRelative(deltaX, deltaY, speed := 0) {
        this.events.Push(Format("move|{1}|{2}", deltaX, deltaY))
    }

    MousePosition() {
        return this.mousePos
    }
}
