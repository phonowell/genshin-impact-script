InputModifiers() {
    static mods := Map(
        "alt", "Alt",
        "ctrl", "Ctrl",
        "control", "Ctrl",
        "shift", "Shift",
        "win", "LWin"
    )
    return mods
}

InputKeyAliases() {
    static aliases := Map(
        "l-button", "LButton",
        "m-button", "MButton",
        "r-button", "RButton",
        "x-button-1", "XButton1",
        "x-button-2", "XButton2",
        "esc", "Esc",
        "backspace", "Backspace",
        "numpad-dot", "NumpadDot"
    )
    return aliases
}

InputHotkeyModifiers() {
    static mods := Map(
        "alt", "!",
        "ctrl", "^",
        "control", "^",
        "shift", "+",
        "win", "#"
    )
    return mods
}

NormalizeKeyName(name) {
    lowered := StrLower(Trim(name))
    return InputKeyAliases().Has(lowered) ? InputKeyAliases()[lowered] : name
}

SplitKeySpec(spec) {
    parts := StrSplit(spec, ":")
    dir := parts.Length > 1 ? Trim(parts[2]) : ""

    mods := []
    key := Trim(parts[1])
    if InStr(key, "+") {
        segments := StrSplit(key, "+")
        key := Trim(segments.Pop())
        for segment in segments {
            lowered := StrLower(Trim(segment))
            if InputModifiers().Has(lowered) {
                mods.Push(InputModifiers()[lowered])
            }
        }
    }

    return Map("key", NormalizeKeyName(key), "mods", mods, "dir", dir)
}

KeySpecToHotkeyName(spec) {
    parts := StrSplit(spec, ":")
    key := Trim(parts[1])

    name := ""
    if InStr(key, "+") {
        segments := StrSplit(key, "+")
        key := Trim(segments.Pop())
        for segment in segments {
            lowered := StrLower(Trim(segment))
            if InputHotkeyModifiers().Has(lowered) {
                name .= InputHotkeyModifiers()[lowered]
            }
        }
    }

    return name NormalizeKeyName(key)
}

KeySpecToSequence(spec) {
    parts := SplitKeySpec(spec)
    key := parts["key"]
    mods := parts["mods"]
    dir := parts["dir"]

    sequence := ""
    if (dir != "up") {
        for modifier in mods {
            sequence .= "{" modifier " down}"
        }
        sequence .= "{" key " down}"
    }
    if (dir != "down") {
        sequence .= "{" key " up}"
        index := mods.Length
        while (index >= 1) {
            sequence .= "{" mods[index] " up}"
            index -= 1
        }
    }
    return sequence
}

class InputService {
    __New(logger := "") {
        this.logger := logger
        SendMode("Event")
        SetKeyDelay(0, 20)
        SetMouseDelay(0)
        CoordMode("Mouse", "Client")
    }

    MapKeyName(name) {
        return NormalizeKeyName(name)
    }

    ToHotkeyName(spec) {
        return KeySpecToHotkeyName(spec)
    }

    IsPressing(keyName) {
        return !!GetKeyState(NormalizeKeyName(keyName), "P")
    }

    Press(spec) {
        SendEvent(KeySpecToSequence(spec))
        this.Debug("Press => " spec)
    }

    KeyDown(keyName) {
        SendEvent("{" NormalizeKeyName(keyName) " down}")
        this.Debug("KeyDown => " keyName)
    }

    KeyUp(keyName) {
        SendEvent("{" NormalizeKeyName(keyName) " up}")
        this.Debug("KeyUp => " keyName)
    }

    KeyPress(keyName, holdMs := 30) {
        this.KeyDown(keyName)
        Sleep(holdMs)
        this.KeyUp(keyName)
    }

    Click(buttonName := "Left") {
        Click(buttonName)
        this.Debug("Click => " buttonName)
    }

    ClickAt(x, y) {
        MouseMove(x, y)
        Click("Left")
        this.Debug(Format("ClickAt => {1},{2}", x, y))
    }

    MouseMoveTo(x, y) {
        MouseMove(x, y)
        this.Debug(Format("MouseMoveTo => {1},{2}", x, y))
    }

    MouseMoveRelative(deltaX, deltaY, speed := 0) {
        MouseMove(deltaX, deltaY, speed, "R")
        this.Debug(Format("MouseMoveRelative => dx={1}, dy={2}", deltaX, deltaY))
    }

    MousePosition() {
        MouseGetPos(&x, &y)
        return [x, y]
    }

    Debug(message) {
        if IsObject(this.logger) {
            this.logger.Debug(message)
        }
    }
}
