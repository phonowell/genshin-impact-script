class MenuAssistFeature {
    __New(hotkeys, scene, input, color, window, config, logger := "") {
        this.hotkeys := hotkeys
        this.scene := scene
        this.input := input
        this.color := color
        this.window := window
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
        this.hotkeys.Register("~Space", ObjBindMethod(this, "HandleSpace"))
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

    HandleSpace(*) {
        if this.scene.Is("map") {
            this.AsMap()
            return
        }

        if this.scene.Is("mini-menu") {
            this.AsMiniMenu()
        }
    }

    AsMap() {
        hit := this.color.FindAnyColor(0x2F2E2C, [["2%", "4%"], ["3%", "7%"]])
        if hit {
            this.input.ClickAt(hit[1], hit[2])
            return
        }

        client := this.window.GetClientBounds()
        this.input.ClickAt(
            Round(client["width"] * 0.96),
            Round(client["height"] * 0.94)
        )
    }

    AsMiniMenu() {
        hit := this.color.FindAnyColor(0xFFCC33, [["76%", "92%"], ["78%", "94%"]])
        if !hit {
            this.input.Press("Esc")
            return
        }

        this.input.ClickAt(hit[1], hit[2])
    }
}
