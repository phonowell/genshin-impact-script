class TacticService {
    static INTERVAL_LONG := 100
    static INTERVAL_SHORT := 50

    __New(hotkeys, timers, input, scene, state, party, skill, characters, autoForward, jumpAssist, events, config, logger := "") {
        this.hotkeys := hotkeys
        this.timers := timers
        this.input := input
        this.scene := scene
        this.state := state
        this.party := party
        this.skill := skill
        this.characters := characters
        this.autoForward := autoForward
        this.jumpAssist := jumpAssist
        this.events := events
        this.config := config
        this.logger := logger
        this.started := false
        this.isActive := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        if !this.config.GetBool("misc", "use-tactic") {
            this.Log("Tactic disabled by config")
            return
        }

        this.hotkeys.Register("~LButton", ObjBindMethod(this, "HandleAttackStart"))
        this.hotkeys.Register("~LButton Up", ObjBindMethod(this, "HandleEnd"))
        this.hotkeys.Register("~XButton1", ObjBindMethod(this, "HandleSide1Start"))
        this.hotkeys.Register("~XButton1 Up", ObjBindMethod(this, "HandleEnd"))
        this.hotkeys.Register("~XButton2", ObjBindMethod(this, "HandleSide2Start"))
        this.hotkeys.Register("~XButton2 Up", ObjBindMethod(this, "HandleEnd"))
        this.events.On("party:switch", ObjBindMethod(this, "HandleEnd"))
        this.events.On("party:changed", ObjBindMethod(this, "HandleEnd"))
    }

    HandleAttackStart(*) {
        this.StartFor("onLongPress")
    }

    HandleSide1Start(*) {
        this.StartFor("onSideButton1")
    }

    HandleSide2Start(*) {
        this.StartFor("onSideButton2")
    }

    HandleEnd(*) {
        this.Stop()
    }

    StartFor(key) {
        if !this.state.Has("single") {
            return
        }

        name := this.party.name
        if (name = "") {
            return
        }

        this.Start(this.characters.Get(name, key))
    }

    Start(line, callback := "") {
        this.Stop()

        if !this.scene.Is("normal") {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        if (IsObject(this.autoForward) && this.autoForward.enabled) {
            this.autoForward.Stop("tactic")
        }

        list := TacticService.Format(line)
        if (list.Length = 0) {
            if IsObject(callback) {
                callback.Call()
            }
            return
        }

        this.isActive := true
        this.Execute(list, 0, 0, callback)
    }

    Stop() {
        this.isActive := false
        this.timers.Remove("tactic/next")
    }

    static Format(ipt) {
        if (ipt = "") {
            return []
        }

        ipt := StrReplace(ipt, " ", "")
        listAll := []
        for group in StrSplit(ipt, ";") {
            listGroup := []
            for item in StrSplit(group, ",") {
                listGroup.Push(item)
            }
            listAll.Push(listGroup)
        }
        return listAll
    }

    Get(list, g, i) {
        if (g >= list.Length) {
            return ""
        }
        group := list[g + 1]
        if (i >= group.Length) {
            return ""
        }
        return group[i + 1]
    }

    Delay(time, callback) {
        if !IsObject(callback) {
            return
        }
        this.timers.Once("tactic/next", time, callback)
    }

    Execute(list, g, i, callback := "") {
        if !this.isActive {
            this.Stop()
            return
        }

        if !this.scene.Is("normal") {
            this.Stop()
            return
        }

        item := this.Get(list, g, i)
        if (item = "") {
            this.Delay(
                TacticService.INTERVAL_LONG,
                ObjBindMethod(this, "End", list, callback)
            )
            return
        }

        next := ObjBindMethod(this, "Execute", list, g, i + 1, callback)
        nextGroup := ObjBindMethod(this, "Execute", list, g + 1, 0, callback)

        if (item = "@e") {
            this.AtDuration(next, nextGroup, false)
            return
        }
        if (item = "!@e") {
            this.AtDuration(next, nextGroup, true)
            return
        }
        if (item = "@e?") {
            this.AtReady(next, nextGroup, false)
            return
        }
        if (item = "!@e?") {
            this.AtReady(next, nextGroup, true)
            return
        }
        if (item = "@m") {
            this.AtMovement(next, nextGroup, false)
            return
        }
        if (item = "!@m") {
            this.AtMovement(next, nextGroup, true)
            return
        }

        if (SubStr(item, 1, 1) = "#") {
            nextGroup.Call()
            return
        }

        if (SubStr(item, 1, 1) = "$") {
            this.input.Press(SubStr(item, 2))
            this.Delay(TacticService.INTERVAL_SHORT, next)
            return
        }

        if RegExMatch(item, "^\d+$") {
            this.Delay(Integer(item), next)
            return
        }

        switch item {
            case "a":
                this.DoAttack(false, next)
            case "a~":
                this.DoAttack(true, next)
            case "e":
                this.DoUseE(false, next)
            case "ee":
                this.DoUseEE(next)
            case "e~":
                this.DoUseE(true, next)
            case "j":
                this.DoJump(next)
            case "q":
                this.DoUseQ(next)
            case "s":
                this.DoSprint(next)
            case "t":
                this.DoAim(next)
            case "tt":
                this.DoAimTwice(next)
            default:
                return
        }
    }

    End(list, callback := "") {
        if !IsObject(callback) {
            this.Execute(list, 0, 0, "")
            return
        }

        this.Stop()
        callback.Call()
    }

    AtDuration(onTrue, onFalse, isNot) {
        hit := this.skill.DurationAt(this.party.current) > A_TickCount
        if isNot {
            hit := !hit
        }
        this.Delay(TacticService.INTERVAL_SHORT, hit ? onTrue : onFalse)
    }

    AtReady(onTrue, onFalse, isNot) {
        cd := this.skill.CountdownAt(this.party.current)
        hit := (cd = 0 || cd <= A_TickCount)
        if isNot {
            hit := !hit
        }
        this.Delay(TacticService.INTERVAL_SHORT, hit ? onTrue : onFalse)
    }

    AtMovement(onTrue, onFalse, isNot) {
        hit := this.IsMoving()
        if isNot {
            hit := !hit
        }
        this.Delay(TacticService.INTERVAL_SHORT, hit ? onTrue : onFalse)
    }

    IsMoving() {
        if (this.input.IsPressing("w") && !this.input.IsPressing("alt")) {
            return true
        }
        for keyName in ["a", "s", "d"] {
            if this.input.IsPressing(keyName) {
                return true
            }
        }
        return false
    }

    DoAttack(isCharged, callback) {
        if !isCharged {
            this.input.Press("LButton")
            this.Delay(200, callback)
            return
        }

        this.input.Press("LButton:down")

        delay := 400
        name := this.party.name
        weapon := this.characters.Get(name, "weapon")
        if (weapon = "bow") {
            delay := 1500
            if (name = "ganyu") {
                delay := 1800
            }
            if (name = "tartaglia") {
                delay := 400
            }
            if (name = "yoimiya") {
                delay := 2600
            }
        }
        if (weapon = "sword" && name = "xingqiu") {
            delay := 600
        }

        this.Delay(delay, ObjBindMethod(this, "ReleaseAttack", callback))
    }

    ReleaseAttack(callback, *) {
        this.input.Press("LButton:up")
        this.Delay(TacticService.INTERVAL_LONG, callback)
    }

    DoJump(callback) {
        if IsObject(this.jumpAssist) {
            this.jumpAssist.Jump()
        } else {
            this.input.Press("space")
        }
        this.Delay(this.IsMoving() ? 550 : 450, callback)
    }

    DoSprint(callback) {
        this.input.Click("Right")
        this.Delay(TacticService.INTERVAL_LONG, callback)
    }

    DoUseE(isHolding, callback) {
        if this.OnCooldown() {
            this.Delay(TacticService.INTERVAL_SHORT, callback)
            return
        }
        this.skill.UseE(isHolding, callback)
    }

    DoUseEE(callback) {
        if this.OnCooldown() {
            this.Delay(TacticService.INTERVAL_SHORT, callback)
            return
        }

        this.skill.UseE()
        this.Delay(600, ObjBindMethod(this, "UseESecond", callback))
    }

    OnCooldown() {
        cd := this.skill.CountdownAt(this.party.current)
        return cd != 0 && cd > A_TickCount
    }

    UseESecond(callback, *) {
        this.skill.UseE(false, callback)
    }

    DoUseQ(callback) {
        this.skill.UseQ()
        this.Delay(TacticService.INTERVAL_LONG, callback)
    }

    DoAim(callback) {
        this.input.Press("r")
        this.Delay(TacticService.INTERVAL_LONG, callback)
    }

    DoAimTwice(callback) {
        this.input.Press("r")
        this.Delay(
            TacticService.INTERVAL_LONG,
            ObjBindMethod(this, "AimSecond", callback)
        )
    }

    AimSecond(callback, *) {
        this.input.Press("r")
        this.Delay(TacticService.INTERVAL_LONG, callback)
    }

    Log(message) {
        if IsObject(this.logger) {
            this.logger.Info(message)
        }
    }
}
