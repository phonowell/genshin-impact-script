#Requires AutoHotkey v2.0

RegisterCombatTests(runner) {
    runner.Add("SkillService tracks E cooldown on release", TestSkillTracksCooldown)
    runner.Add("SkillService stays inert when disabled by config", TestSkillDisabled)
    runner.Add("TacticService formats combo lines", TestTacticFormat)
    runner.Add("TacticService executes attack steps and loops", TestTacticExecute)
    runner.Add("TacticService honors @e? ready gates", TestTacticReadyGate)
}

class StubPartyState {
    __New() {
        this.current := 2
        this.name := "albedo"
    }
}

class StubSkillState {
    __New() {
        this.countdown := 0
        this.duration := 0
        this.usedE := []
        this.usedQ := 0
    }

    CountdownAt(slot) {
        return this.countdown
    }

    DurationAt(slot) {
        return this.duration
    }

    UseE(isHolding := false, callback := "") {
        this.usedE.Push(isHolding)
        if IsObject(callback) {
            callback.Call()
        }
    }

    UseQ() {
        this.usedQ += 1
    }
}

MakeCharacters() {
    characters := FakeCharacterService()
    characters.data["albedo"] := Map(
        "cdE", [4, 4],
        "cdQ", 12,
        "durationE", [30, 30],
        "typeE", 0,
        "typeSprint", 0,
        "weapon", "sword",
        "vision", "geo",
        "star", 5,
        "constellation", 0
    )
    return characters
}

TestSkillTracksCooldown() {
    dir := A_Temp "\gis-ahkv2-skill-" A_TickCount
    DirCreate(dir "\data\misc")
    FileAppend(
        "list:`n  - amber`n  - ganyu`n",
        dir "\data\misc\character-e-charge.yaml",
        "UTF-8"
    )

    config := MakeConfig("[misc]`nuse-skill-timer=1`n")
    input := FakeInputService()
    timers := FakeTimers()
    party := StubPartyState()

    skill := SkillService(
        dir, FakeHotkeys(), timers, FakeColorService(), party,
        MakeCharacters(), FakeSceneService("normal"), FakeStateService(),
        input, EventBus(), config, FakeLogger()
    )
    skill.Initialize()

    Assert.True(skill.enabled)
    Assert.Equal(2, skill.chargeList.Length)

    skill.StartE()
    Assert.True(skill.record[2] > 0)

    skill.EndE()
    Assert.True(skill.countdown[2] >= A_TickCount + 3900)
    Assert.True(skill.duration[2] >= A_TickCount + 29900)
    Assert.Equal(0, skill.record[2])

    skill.HandlePartyChanged()
    Assert.Equal(0, skill.countdown[2])

    try DirDelete(dir, true)
}

TestSkillDisabled() {
    config := MakeConfig()
    skill := SkillService(
        A_Temp, FakeHotkeys(), FakeTimers(), FakeColorService(), StubPartyState(),
        MakeCharacters(), FakeSceneService("normal"), FakeStateService(),
        FakeInputService(), EventBus(), config, FakeLogger()
    )
    skill.Initialize()

    Assert.False(skill.enabled)
}

TestTacticFormat() {
    Assert.Equal(2, TacticService.Format("e,q;a~,100").Length)
    groups := TacticService.Format("e , q; a~, 100")
    Assert.Equal("e", groups[1][1])
    Assert.Equal("q", groups[1][2])
    Assert.Equal("a~", groups[2][1])
    Assert.Equal("100", groups[2][2])
    Assert.Equal(0, TacticService.Format("").Length)
}

MakeTactic(state, scene, input, timers, skill) {
    config := MakeConfig("[misc]`nuse-tactic=1`n")
    return TacticService(
        FakeHotkeys(), timers, input, scene, state,
        StubPartyState(), skill, MakeCharacters(), "", "", EventBus(), config, FakeLogger()
    )
}

TestTacticExecute() {
    input := FakeInputService()
    timers := FakeTimers()
    skill := StubSkillState()

    tactic := MakeTactic(FakeStateService(), FakeSceneService("normal"), input, timers, skill)
    tactic.Start("a")

    Assert.True(tactic.isActive)
    Assert.Equal("press|LButton", input.events[1])
    Assert.True(timers.Has("tactic/next"))

    timers.entries["tactic/next"].callback.Call()
    timers.entries["tactic/next"].callback.Call()

    Assert.Equal("press|LButton", input.events[2])
    Assert.True(tactic.isActive)

    tactic.Stop()
    Assert.False(tactic.isActive)
}

TestTacticReadyGate() {
    input := FakeInputService()
    timers := FakeTimers()
    skill := StubSkillState()
    skill.countdown := A_TickCount + 5000

    tactic := MakeTactic(FakeStateService(), FakeSceneService("normal"), input, timers, skill)
    tactic.Start("@e?,q")

    Assert.True(timers.Has("tactic/next"))

    timers.entries["tactic/next"].callback.Call()
    Assert.Equal(0, skill.usedQ)

    skill.countdown := 0
    timers.entries["tactic/next"].callback.Call()
    timers.entries["tactic/next"].callback.Call()

    Assert.Equal(1, skill.usedQ)
}
