class ReplayerFeature {
    static TOKEN := "replayer/next"
    static HUD_SLOT := 8

    __New(rootDir, hotkeys, timers, input, window, events, hud, sound, dictionary, logger := "") {
        this.rootDir := rootDir
        this.hotkeys := hotkeys
        this.timers := timers
        this.input := input
        this.window := window
        this.events := events
        this.hud := hud
        this.sound := sound
        this.dictionary := dictionary
        this.logger := logger
        this.started := false
        this.isActive := false
        this.peerActive := false
        this.queue := []
        this.index := 0
        this.onDone := ""
        this.stack := []
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        loop 10 {
            slot := A_Index - 1
            this.hotkeys.Register("^Numpad" slot, ObjBindMethod(this, "HandleStart", slot))
        }
        this.events.On("recorder:active", ObjBindMethod(this, "HandlePeerActive"))
        this.events.On("window:active", ObjBindMethod(this, "HandleWindowActive"))
    }

    HandlePeerActive(active) {
        this.peerActive := active
    }

    HandleWindowActive(active) {
        if !active {
            this.Stop()
        }
    }

    HandleStart(slot, *) {
        this.Start(slot)
    }

    Start(slot := 0, callback := "") {
        this.Stop()
        this.Begin(slot, callback)
    }

    Begin(slot, callback := "") {
        if this.peerActive {
            this.Beep(2)
            return
        }

        path := this.rootDir "\replay\" slot ".txt"
        queue := this.LoadScript(path)
        if (queue.Length = 0) {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        this.isActive := true
        this.queue := queue
        this.index := 0
        this.onDone := callback
        this.events.Emit("replayer:active", true)
        this.hud.Show(ReplayerFeature.HUD_SLOT, this.Dict("start_replaying"))

        this.Next()
    }

    LoadScript(path) {
        if !FileExist(path) {
            return []
        }

        queue := []
        for rawLine in StrSplit(FileRead(path, "UTF-8"), "`n", "`r") {
            line := Trim(rawLine)
            if (line = "" || SubStr(line, 1, 1) = "#") {
                continue
            }

            line := RegExReplace(line, "\s+", " ")
            queue.Push(StrSplit(line, " "))
        }
        return queue
    }

    Next() {
        if !this.isActive {
            return
        }

        if (this.index >= this.queue.Length) {
            callback := this.onDone
            this.onDone := ""
            this.Finish()
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        item := this.queue[this.index]
        this.index += 1

        if (SubStr(item[1], 1, 1) = "@") {
            this.timers.Once(ReplayerFeature.TOKEN, 50, ObjBindMethod(this, "RunMark", item))
            return
        }

        delay := Max(1, item[1] + 0)
        this.timers.Once(ReplayerFeature.TOKEN, delay, ObjBindMethod(this, "RunStep", item))
    }

    RunStep(item, *) {
        if !this.isActive {
            return
        }

        key := item.Length >= 2 ? item[2] : ""
        position := item.Length >= 3 ? item[3] : ""

        if (key = "") {
            this.Next()
            return
        }

        if (InStr(key, "l-button") && position != "") {
            point := StrSplit(position, ",")
            client := this.window.GetClientBounds()
            if (point.Length >= 2 && client["width"] > 0) {
                x := Round(client["width"] * StrReplace(point[1], "%", "") * 0.01)
                y := Round(client["height"] * StrReplace(point[2], "%", "") * 0.01)
                this.input.MouseMoveTo(x, y)
            }
        }

        this.input.Press(key)
        this.Next()
    }

    RunMark(item, *) {
        if !this.isActive {
            return
        }

        mark := item[1]
        value := item.Length >= 2 ? item[2] : ""

        if (mark = "@input") {
            Send(value)
            this.Next()
            return
        }

        if (mark = "@paste") {
            A_Clipboard := value
            this.timers.Once("replayer/paste", 50, ObjBindMethod(this, "FinishPaste"))
            return
        }

        if (mark = "@run" || mark = "@play") {
            this.stack.Push(Map(
                "queue", this.queue,
                "index", this.index,
                "onDone", this.onDone
            ))
            this.Begin(value, ObjBindMethod(this, "ResumeParent"))
            return
        }

        if (mark = "@sleep") {
            this.timers.Once(ReplayerFeature.TOKEN, value + 0, ObjBindMethod(this, "Wake"))
            return
        }

        this.Next()
    }

    ResumeParent(*) {
        if (this.stack.Length = 0) {
            return
        }

        frame := this.stack.Pop()
        this.queue := frame["queue"]
        this.index := frame["index"]
        this.onDone := frame["onDone"]
        this.isActive := true
        this.events.Emit("replayer:active", true)
        this.Next()
    }

    FinishPaste(*) {
        this.input.Press("ctrl + v")
        this.timers.Once("replayer/paste-clear", 50, ObjBindMethod(this, "ClearPaste"))
    }

    ClearPaste(*) {
        A_Clipboard := ""
        this.Next()
    }

    Wake(*) {
        this.Next()
    }

    Finish() {
        this.isActive := false
        this.timers.Remove(ReplayerFeature.TOKEN)
        this.timers.Remove("replayer/paste")
        this.timers.Remove("replayer/paste-clear")
        this.events.Emit("replayer:active", false)
        this.hud.Show(ReplayerFeature.HUD_SLOT, this.Dict("end_replaying"))
    }

    Stop() {
        if !this.isActive {
            return
        }

        this.stack := []
        this.Finish()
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
}
