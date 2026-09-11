class FishingFeature {
    __New(hotkeys, timers, color, window, scene, state, input, sound, hud, logger := "") {
        this.hotkeys := hotkeys
        this.timers := timers
        this.color := color
        this.window := window
        this.scene := scene
        this.state := state
        this.input := input
        this.sound := sound
        this.hud := hud
        this.logger := logger
        this.started := false
        this.isActive := false
        this.isPulling := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("~F11", ObjBindMethod(this, "Toggle"))
    }

    Toggle(*) {
        if !this.isActive {
            if !this.scene.Is("normal") {
                this.Beep()
                return
            }

            if (this.state.Has("free") && !this.state.Has("domain")) {
                this.Beep()
                return
            }

            this.isActive := true
        } else {
            this.isActive := false
        }

        this.isPulling := false
        this.timers.Remove("fishing/watch")
        this.timers.Remove("fishing/next")
        this.timers.Remove("fishing/next2")
        this.timers.Remove("fishing/pull-up")
        this.timers.Remove("fishing/notice")

        if this.isActive {
            this.timers.Add("fishing/watch", 50, ObjBindMethod(this, "Watch"))
            this.hud.Show(1, "auto fish [ON]")
        } else {
            this.hud.Show(1, "auto fish [OFF]")
        }

        this.Log("Auto fish " (this.isActive ? "[ON]" : "[OFF]"))
    }

    Watch() {
        if !this.CheckIsFishing() {
            return
        }

        shape := this.CheckShape()
        if !shape {
            if this.isPulling {
                this.Next()
                return
            }

            if !this.CheckStart() {
                return
            }
            this.Start()
            return
        }

        if (shape != 2) {
            return
        }

        this.Pull()
    }

    CheckIsFishing() {
        return this.color.FindAllColors(0xFFFFFF, [["94%", "94%"], ["98%", "97%"]])
    }

    CheckShape() {
        target := 0xFFFFC0
        p1 := this.color.FindAnyColor(target, [["35%", "8%"], ["65%", "18%"]])
        if !p1 {
            return 0
        }

        p2 := this.color.FindAnyColor(target, [["35%", p1[2] + 5], ["65%", "18%"]])
        if !p2 {
            return 0
        }

        width := this.window.GetClientBounds()["width"]
        if (p1[1] - p2[1] > Round(width * 0.02)) {
            return 1
        }
        return 2
    }

    CheckStart() {
        return !this.color.FindAllColors(0xFFE92C, [["82%", "87%"], ["87%", "97%"]])
    }

    Start() {
        this.timers.Once("fishing/notice", 60000, ObjBindMethod(this, "BeepThrice"))
        this.input.Press("LButton")
    }

    Pull() {
        this.isPulling := true
        this.input.Press("LButton:down")
        this.timers.Once("fishing/pull-up", 50, ObjBindMethod(this, "ReleasePull"))
    }

    ReleasePull() {
        this.input.Press("LButton:up")
    }

    Next() {
        this.isPulling := false
        this.timers.Once("fishing/next", 2000, ObjBindMethod(this, "NextCast"))
    }

    NextCast() {
        this.input.Press("LButton")
        this.timers.Once("fishing/next2", 1000, ObjBindMethod(this, "Start"))
    }

    BeepThrice() {
        this.Beep(3)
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
