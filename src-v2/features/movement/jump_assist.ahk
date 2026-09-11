class JumpAssistFeature {
    __New(hotkeys, timers, input, scene, state, config, logger := "") {
        this.hotkeys := hotkeys
        this.timers := timers
        this.input := input
        this.scene := scene
        this.state := state
        this.config := config
        this.logger := logger
        this.started := false
        this.tsJump := 0
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("~Space", ObjBindMethod(this, "HandleSpaceDown"))
        this.hotkeys.Register("~Space Up", ObjBindMethod(this, "HandleSpaceUp"))
        this.timers.Add("feature/jump-assist", 150, ObjBindMethod(this, "Tick"))
    }

    IsActiveContext() {
        return this.config.GetBool("misc", "use-better-jump")
            && this.scene.Is("normal")
            && this.state.Has("free")
            && !this.state.Has("domain")
    }

    HandleSpaceDown(*) {
        if !this.IsActiveContext() {
            return
        }
        this.tsJump := A_TickCount
    }

    HandleSpaceUp(*) {
        if !this.IsActiveContext() {
            return
        }

        now := A_TickCount
        diff := now - this.tsJump
        this.tsJump := now

        if (diff >= 350) {
            return
        }

        this.timers.Once(
            "jump-assist/jump",
            350 - diff,
            ObjBindMethod(this, "Jump")
        )
    }

    Tick() {
        if !this.config.GetBool("misc", "use-better-jump") {
            return
        }
        if !this.state.Has("frozen") {
            return
        }
        this.Jump()
    }

    Jump() {
        this.input.Press("space")
        this.tsJump := A_TickCount
    }
}
