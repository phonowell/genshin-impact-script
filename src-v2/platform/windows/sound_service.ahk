class SoundService {
    __New(config, timers, logger := "") {
        this.config := config
        this.timers := timers
        this.logger := logger
        this.beepLeft := 0
        this.beepDone := ""
        this.muteWarned := false
    }

    Beep(n := 1, callback := "") {
        if !this.config.GetBool("misc", "use-beep", true) {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        SoundBeep()
        if (n <= 1) {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        this.beepLeft := n - 1
        this.beepDone := callback
        this.timers.Add("sound/beep", 200, ObjBindMethod(this, "TickBeep"))
    }

    TickBeep() {
        SoundBeep()
        this.beepLeft -= 1
        if (this.beepLeft <= 0) {
            this.timers.Remove("sound/beep")
            if IsObject(this.beepDone) {
                this.beepDone.Call()
            }
        }
    }

    SetGameActive(active) {
        if active {
            this.muteWarned := false
            return
        }

        if !this.config.GetBool("misc", "use-mute", true) {
            return
        }

        if !this.muteWarned {
            this.muteWarned := true
            if IsObject(this.logger) {
                this.logger.Warn("Per-app mute is not ported yet (ShiftAppVolume is v1); skipping mute")
            }
        }
    }
}
