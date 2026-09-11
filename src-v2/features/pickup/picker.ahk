class PickerFeature {
    __New(rootDir, hotkeys, timers, color, window, scene, state, input, config, hud, logger := "") {
        this.rootDir := rootDir
        this.hotkeys := hotkeys
        this.timers := timers
        this.color := color
        this.window := window
        this.scene := scene
        this.state := state
        this.input := input
        this.config := config
        this.hud := hud
        this.logger := logger
        this.started := false
        this.tsPick := 0
        this.tsGadget := 0
        this.shapes := []
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.LoadShapes()
        this.hotkeys.Register("~f", ObjBindMethod(this, "HandlePickDown"))
        this.hotkeys.Register("~f Up", ObjBindMethod(this, "HandlePickUp"))
        this.timers.Add("feature/picker", 120, ObjBindMethod(this, "Tick"))
    }

    LoadShapes() {
        path := this.rootDir "\data\misc\shape-forbidden.yaml"
        this.shapes := []
        if !FileExist(path) {
            return
        }

        data := ReadYamlLite(path)
        if data.Has("list") {
            this.shapes := data["list"]
        }
    }

    HandlePickDown(*) {
        this.tsPick := A_TickCount
    }

    HandlePickUp(*) {
        this.tsPick := A_TickCount
    }

    Tick() {
        if !this.config.GetBool("better-pickup", "enable", true) {
            this.Listen()
            return
        }

        if this.input.IsPressing("f") {
            this.Listen()
            return
        }

        this.AsAutoGadget()

        if (this.config.GetBool("better-pickup", "use-quick-skip", true)
            && this.scene.Is("dialogue")) {
            this.Skip()
            return
        }

        if (this.config.GetBool("better-pickup", "use-fast-pickup", true)
            && this.scene.Is("normal")
            && !this.state.Has("domain")) {
            this.Find()
        }
    }

    Listen() {
        if (A_TickCount - this.tsPick <= 150) {
            return
        }

        if !this.input.IsPressing("f") {
            return
        }

        if this.Skip() {
            return
        }

        if !this.scene.Is("normal") || this.state.Has("domain") {
            return
        }

        this.input.Press("f")
    }

    AsAutoGadget() {
        if !this.config.GetBool("better-pickup", "use-auto-gadget") {
            return
        }

        if !this.state.Has("ready") || !this.state.Has("single") || this.state.Has("domain") {
            return
        }

        if (A_TickCount - this.tsGadget < 1000) {
            return
        }

        if !this.state.IsGadgetUsable() {
            return
        }

        this.tsGadget := A_TickCount
        this.input.Press("z")
    }

    Find() {
        if this.input.IsPressing("f") {
            return
        }

        if !this.scene.Is("normal") || this.state.Has("domain") {
            return
        }

        hit := this.color.FindAnyColor(0x323232, [["57%", "30%"], ["59%", "70%"]])
        if !hit {
            return
        }

        y := hit[2]
        foundColor := this.FindTitleColor(y)
        if !foundColor {
            return
        }

        if (foundColor = 0xFFFFFF) {
            height := this.window.GetClientBounds()["height"]
            probe := this.color.FindAnyColor(
                0xFFFFFF,
                [["61%", y - Round(height * 0.01)], ["63%", y]]
            )
            if (probe && this.CheckShape(probe[1], probe[2])) {
                return
            }
        }

        this.input.Press("f")
    }

    FindTitleColor(y) {
        hit := this.color.FindAnyColor(
            [0xFFFFFF, 0xCCCCCC, 0xACFF45, 0x4FF4FF, 0xF998FF],
            [["63%", y], ["65%", y + 20]]
        )
        return hit ? hit[3] : 0
    }

    CheckShape(x, y) {
        c1 := this.color.GetColor([x, y + 1])
        c2 := this.color.GetColor([x + 1, y])

        for shape in this.shapes {
            if (c1 = shape[1] && c2 = shape[2]) {
                return true
            }
        }

        return false
    }

    Skip() {
        if !this.scene.Is("dialogue") {
            return false
        }

        if this.input.IsPressing("LButton") {
            return false
        }

        if this.input.IsPressing("f") {
            this.input.Press("f")
        } else {
            this.input.Press("space")
        }

        hit := this.color.FindAnyColor(
            [0x806200, 0xFFCC32, 0xFFFFFF],
            [["65%", "40%"], ["70%", "80%"]]
        )
        if !hit {
            return true
        }

        this.input.ClickAt(hit[1], hit[2])
        return true
    }
}
