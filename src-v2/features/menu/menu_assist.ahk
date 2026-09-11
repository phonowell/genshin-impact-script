class MenuAssistFeature {
    __New(hotkeys, scene, input, config, logger := "") {
        this.hotkeys := hotkeys
        this.scene := scene
        this.input := input
        this.config := config
        this.logger := logger
        this.started := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("~RButton", ObjBindMethod(this, "HandleRightClick"))
    }

    HandleRightClick(*) {
        if !this.config.GetBool("better-pickup", "use-quick-skip", true) {
            return
        }

        if !this.scene.Is(["half-menu", "menu", "mini-menu"]) {
            return
        }

        this.input.Press("Esc")
    }
}
