class RecorderFeature {
    static KEY_LIST := [
        "esc", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9", "f10", "f11", "f12",
        "1", "2", "3", "4", "5", "6", "7", "8", "9", "backspace",
        "tab", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p",
        "a", "s", "d", "f", "g", "h", "j", "k", "l", "enter",
        "shift", "z", "x", "c", "v", "b", "n", "m",
        "space",
        "left", "right", "up", "down",
        "l-button", "m-button", "r-button", "x-button-1", "x-button-2"
    ]
    static HUD_SLOT := 8

    __New(rootDir, hotkeys, input, window, events, hud, sound, dictionary, logger := "") {
        this.rootDir := rootDir
        this.hotkeys := hotkeys
        this.input := input
        this.window := window
        this.events := events
        this.hud := hud
        this.dictionary := dictionary
        this.sound := sound
        this.logger := logger
        this.started := false
        this.isActive := false
        this.peerActive := false
        this.entries := []
        this.tokens := []
        this.ts := 0
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true

        try DirCreate(this.rootDir "\replay")

        this.hotkeys.Register("^NumpadDot", ObjBindMethod(this, "Toggle"))
        this.events.On("window:active", ObjBindMethod(this, "HandleWindowActive"))
        this.events.On("replayer:active", ObjBindMethod(this, "HandlePeerActive"))
    }

    HandlePeerActive(active) {
        this.peerActive := active
    }

    HandleWindowActive(active) {
        if !active {
            this.Stop()
        }
    }

    Toggle(*) {
        if this.isActive {
            this.Stop()
        } else {
            this.Start()
        }
    }

    Start() {
        if this.peerActive {
            this.Beep(2)
            return
        }

        if this.isActive {
            return
        }
        this.isActive := true
        this.events.Emit("recorder:active", true)

        for keyName in RecorderFeature.KEY_LIST {
            for combo in ["", "alt + ", "ctrl + "] {
                spec := combo keyName
                hotkeyName := "~" this.input.ToHotkeyName(spec)
                this.tokens.Push(
                    this.hotkeys.Register(hotkeyName, ObjBindMethod(this, "RecordKey", spec ":down"))
                )
                this.tokens.Push(
                    this.hotkeys.Register(hotkeyName " Up", ObjBindMethod(this, "RecordKey", spec ":up"))
                )
            }
        }

        this.entries := []
        this.ts := A_TickCount

        this.Beep()
        this.hud.Show(RecorderFeature.HUD_SLOT, this.Dict("start_recording"))
    }

    Stop() {
        if !this.isActive {
            return
        }
        this.isActive := false
        this.events.Emit("recorder:active", false)

        for token in this.tokens {
            this.hotkeys.Unregister(token)
        }
        this.tokens := []

        this.Save()

        this.Beep()
        this.hud.Show(RecorderFeature.HUD_SLOT, this.Dict("end_recording"))
    }

    RecordKey(spec, *) {
        if !this.isActive {
            return
        }

        this.hud.Show(1, spec)

        now := A_TickCount
        delay := now - this.ts
        this.ts := now

        position := ""
        if InStr(spec, "l-button") {
            mouse := this.input.MousePosition()
            client := this.window.GetClientBounds()
            if (client["width"] > 0 && client["height"] > 0) {
                position := Round(mouse[1] * 100 / client["width"]) "%,"
                    . Round(mouse[2] * 100 / client["height"]) "%"
            }
        }

        this.entries.Push(Map("delay", delay, "key", spec, "position", position))
    }

    Save() {
        if (this.entries.Length = 0) {
            return
        }

        output := ""
        for index, item in this.entries {
            delay := index = 1 ? 1000 : item["delay"]
            line := Trim(delay " " item["key"] " " item["position"])
            output .= line "`n"
        }

        path := this.rootDir "\replay\0.txt"
        try {
            file := FileOpen(path, "w", "UTF-8-RAW")
            file.Write(output)
            file.Close()
        } catch as err {
            this.Log("Failed to save replay: " err.Message)
        }
    }

    Dict(key) {
        if IsObject(this.dictionary) {
            return this.dictionary.Get(key)
        }
        return key
    }

    Beep(n := 1) {
        if IsObject(this.sound) {
            this.sound.Beep(n)
        } else {
            SoundBeep()
        }
    }

    Log(message) {
        if IsObject(this.logger) {
            this.logger.Info(message)
        }
    }
}
