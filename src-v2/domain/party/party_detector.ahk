class PartyService {
    static MAX_SLOTS := 5
    static TOP_ANCHORS := [37, 32, 28, 23, 19]
    static HUD_FIRST_SLOT := 3
    static HUD_CLEARED_SLOT := 8

    __New(hotkeys, timers, color, window, capture, scene, state, characters, dictionary, events, hud, input, logger := "") {
        this.hotkeys := hotkeys
        this.timers := timers
        this.color := color
        this.window := window
        this.capture := capture
        this.scene := scene
        this.state := state
        this.characters := characters
        this.dictionary := dictionary
        this.events := events
        this.hud := hud
        this.input := input
        this.logger := logger
        this.sound := ""
        this.started := false
        this.tsSwitch := 0
        this.Reset()
    }

    SetSound(sound) {
        this.sound := sound
    }

    IsAutoReady() {
        return !this.state.Has("single") || this.size <= 1
    }

    IsAiming() {
        if !this.characters.Is(this.name, "bow") {
            return false
        }
        return this.color.GetColor(["50%", "50%"]) = 0xFFFFFF
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("~F12", ObjBindMethod(this, "HandleScanRequest"))
        this.hotkeys.Register("~!F12", ObjBindMethod(this, "HandleClearRequest"))
        this.events.On("scene:changed", ObjBindMethod(this, "HandleSceneChanged"))
        this.events.On("party:switch", ObjBindMethod(this, "HandleSwitch"))
        this.timers.Add("party/auto-scan", 1000, ObjBindMethod(this, "AutoScan"))
    }

    SlotName(slot) {
        return this.IsSlotValid(slot) ? this.slots[slot] : ""
    }

    HandleSwitch(slot, *) {
        if !this.IsSlotValid(slot) {
            return
        }

        last := this.current
        this.current := slot

        nameLast := this.SlotName(last)
        this.name := this.SlotName(slot)
        if (nameLast = "") {
            nameLast := "unknown"
        }
        if (this.name = "") {
            this.name := "unknown"
        }

        this.tsSwitch := A_TickCount
        this.Log(Format("Party switch => [{1}]{2} -> [{3}]{4}", last, nameLast, slot, this.name))
        this.events.Emit("party:switched", slot, last)
    }

    FindCurrent() {
        loop PartyService.MAX_SLOTS {
            if this.IsCurrent(A_Index) {
                return A_Index
            }
        }
        return 0
    }

    Reset() {
        this.size := 0
        this.current := 0
        this.name := ""
        this.slots := ["", "", "", "", ""]
    }

    Clear(source := "manual") {
        this.Reset()
        this.HideHud()
        this.hud.Show(PartyService.HUD_CLEARED_SLOT, this.dictionary.Get("party_is_cleared"))
        this.events.Emit("party:changed", [], source)
        this.Log("Party cleared via " source)
    }

    HandleScanRequest(*) {
        if !this.CanScan() {
            this.Beep()
            this.hud.Show(PartyService.HUD_CLEARED_SLOT, this.dictionary.Get("cannot_use_party_scanning"))
            return
        }
        this.Scan("hotkey")
    }

    HandleClearRequest(*) {
        this.Clear("hotkey")
    }

    HandleSceneChanged(details, previous, source) {
        if this.scene.Is("party") {
            this.Clear("scene:" source)
        }
    }

    AutoScan() {
        if (this.size > 0 || !this.CanScan()) {
            return
        }
        this.Scan("auto")
    }

    CanScan() {
        return this.scene.Is("normal")
            && this.state.Has("ready")
            && this.state.Has("single")
    }

    Scan(source := "manual") {
        this.Reset()
        this.characters.Load()
        this.HideHud()

        this.capture.Refresh()
        this.capture.Freeze()
        try {
            this.CountMembers()
            slot := 1
            while (slot <= this.size && slot <= PartyService.MAX_SLOTS) {
                this.ScanSlot(slot)
                slot += 1
            }
        } finally {
            this.capture.Unfreeze()
        }

        if (!this.current && this.size > 0) {
            this.input.KeyPress("1")
        }

        members := this.MemberList()
        hasUnknown := false
        for member in members {
            if (member = "") {
                hasUnknown := true
            }
        }
        if hasUnknown {
            this.Beep()
        }

        this.events.Emit("party:changed", members, source)
        this.Log("Party scanned => size=" this.size ", members=" this.JoinNames(members))
        return members
    }

    CountMembers() {
        client := this.window.GetClientBounds()
        height := client["height"]
        if (height <= 0) {
            this.size := 0
            return
        }

        stepY := Round(height * 0.05)
        y := Round(height * 0.15)
        yEnd := Round(height * 0.65)
        count := 0

        loop PartyService.MAX_SLOTS {
            if (y > yEnd) {
                break
            }
            hit := this.color.FindAnyColor(0xFFFFFF, [["97%", y], ["98%", yEnd]])
            if !hit {
                break
            }
            count += 1
            y := hit[2] + stepY
        }

        this.size := Min(count + 1, PartyService.MAX_SLOTS)
    }

    ScanSlot(n) {
        name := this.GetNameViaSlot(n)
        this.slots[n] := name

        if (!this.current && this.IsCurrent(n)) {
            this.current := n
            this.name := name
        }

        this.RenderSlot(n)
    }

    GetNameViaSlot(n) {
        area := this.MakeArea(n, false)
        if (area.Length = 0) {
            return ""
        }

        this.characters.EnsureLoaded()
        for name, entry in this.characters.data {
            if this.Has(name) {
                continue
            }

            groups := entry["color"]
            if !IsObject(groups) {
                continue
            }

            for group in groups {
                count := 0
                for color in group {
                    if !this.color.FindColor(color, area) {
                        break
                    }
                    count += 1
                }
                if (count >= 3) {
                    return name
                }
            }
        }

        return ""
    }

    IsCurrent(n) {
        if !this.IsSlotValid(n) {
            return false
        }

        if !this.scene.Is("normal") {
            return false
        }

        area := this.MakeArea(n, true)
        if (area.Length = 0) {
            return false
        }

        return !this.color.FindAllColors([0xFFFFFF, 0x323232], area)
    }

    FindCurrent() {
        slot := 1
        while (slot <= this.size && slot <= PartyService.MAX_SLOTS) {
            if this.IsCurrent(slot) {
                return slot
            }
            slot += 1
        }
        return 0
    }

    MakeArea(n, narrow := false) {
        if (this.size < 1 || this.size > PartyService.MAX_SLOTS) {
            return []
        }
        if (n < 1 || n > this.size) {
            return []
        }

        top := PartyService.TOP_ANCHORS[this.size] + 9 * (n - 1)
        left := narrow ? 96 : 92
        right := narrow ? 98 : 96

        return [[left "%", (top - 5) "%"], [right "%", (top + 5) "%"]]
    }

    IsSlotValid(slot) {
        return slot > 0 && slot <= this.size
    }

    Has(name) {
        for item in this.slots {
            if (item = name) {
                return true
            }
        }
        return false
    }

    MemberList() {
        members := []
        slot := 1
        while (slot <= this.size && slot <= PartyService.MAX_SLOTS) {
            members.Push(this.slots[slot])
            slot += 1
        }
        return members
    }

    RenderSlot(n) {
        name := this.slots[n]
        output := this.dictionary.Get(name)
        if (name = "") {
            output := this.dictionary.Get("unknown_character")
        }

        if (StrLen(output) > 10 && InStr(output, " ")) {
            output := StrReplace(output, " ", "`n")
        }

        if (name = "traveler") {
            vision := this.characters.Get(name, "vision")
            if (vision != "") {
                output .= " [" vision "]"
            }
        }

        constellation := this.characters.Get(name, "constellation")
        if (constellation + 0 > 0) {
            output .= " [C" constellation "]"
        }

        if (n = this.current) {
            output .= " *"
        }

        this.hud.Show(PartyService.HUD_FIRST_SLOT + n - 1, output, 0)
    }

    HideHud() {
        this.hud.HideRange(
            PartyService.HUD_FIRST_SLOT,
            PartyService.HUD_FIRST_SLOT + PartyService.MAX_SLOTS - 1
        )
    }

    JoinNames(members) {
        text := ""
        for index, member in members {
            if (index > 1) {
                text .= ", "
            }
            text .= member = "" ? "?" : member
        }
        return text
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
