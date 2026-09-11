class PartySwitchFeature {
    static CHECK_LIMIT_MS := 500
    static CHECK_INTERVAL_MS := 25
    static WAIT_LIMIT_MS := 500
    static WAIT_INTERVAL_MS := 15

    __New(hotkeys, timers, input, party, state, scene, characters, skill, tactic, sound, events, config, logger := "") {
        this.hotkeys := hotkeys
        this.timers := timers
        this.input := input
        this.party := party
        this.state := state
        this.scene := scene
        this.characters := characters
        this.skill := skill
        this.tactic := tactic
        this.sound := sound
        this.events := events
        this.config := config
        this.logger := logger
        this.started := false
        this.checkSlot := 0
        this.checkDone := ""
        this.tsCheck := 0
        this.waitSlot := 0
        this.waitDone := ""
        this.tsWait := 0
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        if !this.config.GetBool("misc", "use-skill-timer") {
            this.Log("Party switch disabled by config")
            return
        }

        loop PartyService.MAX_SLOTS {
            slot := A_Index
            this.hotkeys.Register("~" slot, ObjBindMethod(this, "HandlePressStart", slot))
            this.hotkeys.Register("~" slot " Up", ObjBindMethod(this, "HandlePressEnd", slot))
            this.hotkeys.Register("~!" slot " Up", ObjBindMethod(this, "HandleAltPress", slot))
        }

        this.timers.Add("party-switch/watch", 200, ObjBindMethod(this, "Watch"))
    }

    IsFreeContext() {
        return this.state.Has("free") && !this.state.Has("domain")
    }

    HandlePressStart(slot, *) {
        if !this.IsFreeContext() {
            return
        }

        this.timers.Remove("party-switch/is-current-as")
        this.timers.Remove("party-switch/wait-for")

        if !this.party.IsSlotValid(slot) {
            return
        }

        this.IsCurrentAs(slot, ObjBindMethod(this, "CompleteSwitch", slot))
    }

    HandlePressEnd(slot, *) {
        if !this.IsFreeContext() {
            return
        }

        if !this.party.IsSlotValid(slot) {
            return
        }

        this.WaitFor(slot, ObjBindMethod(this, "HandleSwitchEnd"))
    }

    HandleAltPress(slot, *) {
        if !this.IsFreeContext() {
            return
        }
        this.skill.SwitchQ(slot)
    }

    CompleteSwitch(slot, *) {
        this.events.Emit("party:switch", slot)
        this.HandleSwitchStart()
    }

    HandleSwitchStart() {
        onSwitch := this.characters.Get(this.party.name, "onSwitch")
        if (onSwitch = "" || onSwitch = "0") {
            return
        }

        if (onSwitch = "e") {
            this.skill.StartE()
        }
    }

    HandleSwitchEnd(*) {
        onSwitch := this.characters.Get(this.party.name, "onSwitch")
        if (onSwitch = "" || onSwitch = "0") {
            return
        }

        if (onSwitch = "e") {
            this.skill.EndE()
            return
        }

        if IsObject(this.tactic) {
            this.tactic.Start(onSwitch)
        }
    }

    IsCurrentAs(slot, callback) {
        delay := (slot = this.party.current) ? 25 : 100
        this.checkSlot := slot
        this.checkDone := callback
        this.tsCheck := A_TickCount
        this.timers.Once(
            "party-switch/is-current-as",
            delay,
            ObjBindMethod(this, "ArmCheck")
        )
    }

    ArmCheck(*) {
        this.timers.Add(
            "party-switch/is-current-as",
            PartySwitchFeature.CHECK_INTERVAL_MS,
            ObjBindMethod(this, "PollCheck")
        )
    }

    PollCheck() {
        diff := A_TickCount - this.tsCheck

        if this.party.IsCurrent(this.checkSlot) {
            this.timers.Remove("party-switch/is-current-as")
            if IsObject(this.checkDone) {
                this.checkDone.Call()
            }
            this.checkDone := ""
            return
        }

        if (diff <= PartySwitchFeature.CHECK_LIMIT_MS) {
            return
        }

        this.timers.Remove("party-switch/is-current-as")
        this.Log(Format("party-switch/is-current-as: [{1}] failed after {2} ms", this.checkSlot, diff))
    }

    WaitFor(slot, callback) {
        this.waitSlot := slot
        this.waitDone := callback
        this.tsWait := A_TickCount
        this.timers.Add(
            "party-switch/wait-for",
            PartySwitchFeature.WAIT_INTERVAL_MS,
            ObjBindMethod(this, "PollWait")
        )
    }

    PollWait() {
        if this.timers.Has("party-switch/is-current-as") {
            return
        }

        if (this.waitSlot = this.party.current) {
            this.timers.Remove("party-switch/wait-for")
            if IsObject(this.waitDone) {
                this.waitDone.Call()
            }
            this.waitDone := ""
            return
        }

        if (A_TickCount - this.tsWait < PartySwitchFeature.WAIT_LIMIT_MS) {
            return
        }

        this.timers.Remove("party-switch/wait-for")
    }

    Watch() {
        if !this.scene.Is("normal") {
            return
        }

        if !this.party.size {
            return
        }

        if !(this.state.Has("free") && this.state.Has("single")) {
            return
        }

        if (A_TickCount - this.party.tsSwitch <= 1000) {
            return
        }

        if this.party.IsCurrent(this.party.current) {
            return
        }

        slot := this.party.FindCurrent()
        if !this.party.IsSlotValid(slot) {
            return
        }
        if (slot = this.party.current) {
            return
        }

        this.Beep()
        this.Log(Format(
            "party-switch/watch: should be {1} but got {2}",
            this.party.current,
            slot
        ))
        this.Retry(slot)
    }

    Retry(slot) {
        this.HandlePressStart(slot)
        this.timers.Once(
            "party-switch/retry",
            50,
            ObjBindMethod(this, "HandlePressEnd", slot)
        )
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
