class SkillService {
    static USE_E_PRESS_MS := 50
    static USE_E_HOLD_MS := 800
    static VERIFY_INTERVAL_MS := 1000
    static VERIFY_MIN_GAP_MS := 500

    __New(rootDir, hotkeys, timers, color, party, characters, scene, state, input, events, config, logger := "") {
        this.rootDir := rootDir
        this.hotkeys := hotkeys
        this.timers := timers
        this.color := color
        this.party := party
        this.characters := characters
        this.scene := scene
        this.state := state
        this.input := input
        this.events := events
        this.config := config
        this.logger := logger
        this.started := false
        this.enabled := false
        this.chargeList := []
        this.tsUseE := 0
        this.tsVerify := 0
        this.Reset()
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        if !this.config.GetBool("misc", "use-skill-timer") {
            this.Log("Skill timer disabled by config")
            return
        }

        this.enabled := true
        this.LoadChargeList()
        this.hotkeys.Register("~e", ObjBindMethod(this, "HandleEDown"))
        this.hotkeys.Register("~e Up", ObjBindMethod(this, "HandleEUp"))
        this.hotkeys.Register("~q", ObjBindMethod(this, "HandleQDown"))
        this.events.On("party:changed", ObjBindMethod(this, "HandlePartyChanged"))
        this.events.On("party:switched", ObjBindMethod(this, "HandlePartySwitched"))
        this.timers.Add("skill/watch", 200, ObjBindMethod(this, "Tick"))
    }

    Reset() {
        this.cache := Map()
        this.countdown := Map()
        this.duration := Map()
        this.record := Map()
        loop 5 {
            slot := A_Index
            this.cache[slot] := [0, 0]
            this.countdown[slot] := 0
            this.duration[slot] := 0
            this.record[slot] := 0
        }
    }

    LoadChargeList() {
        this.chargeList := []
        path := this.rootDir "\data\misc\character-e-charge.yaml"
        if !FileExist(path) {
            return
        }

        data := ReadYamlLite(path)
        for key in ["list", "data"] {
            if data.Has(key) && IsObject(data[key]) {
                this.chargeList := data[key]
                return
            }
        }
    }

    CountdownAt(slot) {
        return this.countdown.Has(slot) ? this.countdown[slot] : 0
    }

    DurationAt(slot) {
        return this.duration.Has(slot) ? this.duration[slot] : 0
    }

    CorrectCd(cd) {
        return cd * 1000
    }

    HandleEDown(*) {
        this.StartE()
    }

    HandleEUp(*) {
        this.EndE()
    }

    HandleQDown(*) {
        this.events.Emit("skill:q")
    }

    HandlePartyChanged(*) {
        this.Reset()
    }

    HandlePartySwitched(slot, last, *) {
        nameLast := this.party.SlotName(last)
        if (this.characters.Get(nameLast, "typeE") = 3) {
            this.EndEAsType3(last)
        }
    }

    StartE() {
        current := this.party.current
        if !current {
            return
        }

        if !this.scene.Is("normal") {
            return
        }

        now := A_TickCount
        cd := this.CountdownAt(current)
        if (cd && cd - now > 500) {
            return
        }
        if this.record.Has(current) && this.record[current] {
            return
        }
        this.record[current] := now
    }

    EndE() {
        current := this.party.current
        if !current {
            return
        }

        if !this.record.Has(current) || !this.record[current] {
            return
        }

        if !this.scene.Is("normal") {
            return
        }

        name := this.party.name
        typeE := this.characters.Get(name, "typeE")

        if (typeE = 1) {
            this.EndEAsType1()
        } else if (typeE = 2) {
            this.EndEAsType2()
        } else if (typeE = 3) {
            this.EndEAsType3(current)
        } else if (typeE = 4) {
            this.EndEAsType4()
        } else {
            isHolding := A_TickCount - this.record[current] >= 500
            if !isHolding {
                this.EndEAsDefault()
            } else {
                this.EndEAsHolding()
            }
        }

        this.tsUseE := A_TickCount
    }

    EndEAsDefault() {
        current := this.party.current
        name := this.party.name
        cdE := this.characters.Get(name, "cdE")
        durationE := this.characters.Get(name, "durationE")

        cd := this.CorrectCd(cdE[1])
        duration := durationE[1] * 1000
        record := this.record[current]

        this.countdown[current] := record + cd
        if duration {
            this.duration[current] := record + duration
        }

        this.cache[current] := [cd, duration]
        this.record[current] := 0
    }

    EndEAsHolding() {
        current := this.party.current
        name := this.party.name
        cdE := this.characters.Get(name, "cdE")
        durationE := this.characters.Get(name, "durationE")

        cd := this.CorrectCd(cdE[2])
        duration := durationE[2] * 1000
        record := this.record[current]

        this.countdown[current] := record + cd
        if duration {
            this.duration[current] := record + duration
        }

        this.cache[current] := [cd, duration]
        this.record[current] := 0
    }

    EndEAsType1() {
        current := this.party.current
        name := this.party.name
        cdE := this.characters.Get(name, "cdE")
        durationE := this.characters.Get(name, "durationE")

        cd := this.CorrectCd(cdE[2])
        duration := durationE[2] * 1000
        now := A_TickCount

        this.countdown[current] := now + cd
        if duration {
            this.duration[current] := now + duration
        }

        this.cache[current] := [cd, duration]
        this.record[current] := 0
    }

    EndEAsType2() {
        current := this.party.current
        if !this.DurationAt(current) {
            this.EndEAsDefault()
        }
    }

    EndEAsType3(current) {
        if !this.DurationAt(current) {
            this.EndEAsDefault()
            return
        }

        name := this.party.SlotName(current)
        durationE := this.characters.Get(name, "durationE")

        now := A_TickCount
        cd := (this.CorrectCd(30000 - (this.duration[current] - now) + 6000 - 1000)) / 1000
        duration := durationE[1] * 1000

        this.countdown[current] := now + cd
        this.duration[current] := 0

        this.cache[current] := [cd, duration]
        this.record[current] := 0
    }

    EndEAsType4() {
        current := this.party.current
        name := this.party.name
        cdE := this.characters.Get(name, "cdE")
        durationE := this.characters.Get(name, "durationE")

        duration := durationE[2] * 1000
        cd := this.CorrectCd(cdE[2]) + duration
        record := this.record[current]

        this.countdown[current] := record + cd
        if duration {
            this.duration[current] := record + duration
        }

        this.cache[current] := [cd, duration]
        this.record[current] := 0
    }

    UseE(isHolding := false, callback := "") {
        if !this.scene.Is("normal") {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        this.input.Press("e:down")
        this.StartE()
        delay := isHolding ? SkillService.USE_E_HOLD_MS : SkillService.USE_E_PRESS_MS
        this.timers.Once("skill/use", delay, ObjBindMethod(this, "FinishUseE", callback))
    }

    FinishUseE(callback, *) {
        this.input.Press("e:up")
        this.EndE()
        if IsObject(callback) {
            callback.Call()
        }
    }

    UseQ() {
        if !this.state.Has("free") {
            return
        }
        this.input.Press("q")
        this.events.Emit("skill:q")
    }

    SwitchQ(slot) {
        if !this.state.Has("free") {
            this.input.Press("alt + " slot)
            return
        }

        if (this.party.current = slot) {
            this.UseQ()
            return
        }

        this.input.Press("alt + " slot)
        this.events.Emit("party:switch", slot)
    }

    Tick() {
        if !this.state.Has("single") {
            return
        }

        if (A_TickCount - this.tsVerify < SkillService.VERIFY_INTERVAL_MS) {
            return
        }
        this.tsVerify := A_TickCount

        this.VerifyEUsed()
    }

    VerifyEUsed() {
        if !this.state.Has("free") {
            return
        }

        if (A_TickCount - this.tsUseE <= SkillService.VERIFY_MIN_GAP_MS) {
            return
        }

        name := this.party.name
        if (name = "") {
            return
        }

        if (this.characters.Get(name, "typeE") = 2) {
            return
        }

        current := this.party.current
        if !this.CountdownAt(current) {
            return
        }

        this.VerifyEUsedByColor(current)
    }

    VerifyEUsedByColor(current) {
        if this.color.FindAllColors(0xFFFFFF, this.MakeArea1()) {
            area2 := this.MakeArea2()
            if (area2.Length = 0) {
                return
            }
            if this.color.FindAllColors(0x00DCF9, area2) {
                this.countdown[current] := 1
            }
            return
        }

        this.countdown[current] := 1
        this.duration[current] := 1
    }

    MakeArea1() {
        name := this.party.name
        if (this.characters.Get(name, "typeSprint") = 1) {
            return [["81%", "90%"], ["85%", "93%"]]
        }
        return [["86%", "90%"], ["90%", "93%"]]
    }

    MakeArea2() {
        for name in this.chargeList {
            if (name = this.party.name) {
                return [["87%", "87%"], ["89%", "89%"]]
            }
        }
        return []
    }

    Log(message) {
        if IsObject(this.logger) {
            this.logger.Info(message)
        }
    }
}
