class UnholdFeature {
    __New(hotkeys, input, scene, state, party, logger := "") {
        this.hotkeys := hotkeys
        this.input := input
        this.scene := scene
        this.state := state
        this.party := party
        this.logger := logger
        this.started := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("~LButton", ObjBindMethod(this, "HandleDown"))
        this.hotkeys.Register("~LButton Up", ObjBindMethod(this, "HandleUp"))
    }

    HandleDown(*) {
        if !this.IsActiveContext() {
            return
        }
        this.input.Press("x:down")
    }

    HandleUp(*) {
        if !this.IsActiveContext() {
            return
        }
        this.input.Press("x:up")
    }

    IsActiveContext() {
        if !this.scene.Is("normal") {
            return false
        }
        if this.party.IsAiming() {
            return false
        }
        return !this.state.Has("free")
    }
}
