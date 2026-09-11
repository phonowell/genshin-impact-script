#Requires AutoHotkey v2.0

RegisterFeatureTests2(runner) {
    runner.Add("Key spec helpers map legacy names and modifiers", TestKeySpecMapping)
    runner.Add("PickerFeature fast-pickup presses f on prompt", TestPickerFastPickup)
    runner.Add("PickerFeature quick-skip clicks a dialogue option", TestPickerQuickSkip)
    runner.Add("JumpAssistFeature re-jumps on a quick tap", TestJumpAssistDoubleTap)
    runner.Add("UnholdFeature holds x while not free", TestUnholdFeature)
    runner.Add("MenuAssistFeature sends Esc on right click in menus", TestMenuAssist)
    runner.Add("FishingFeature toggles and pulls on the moving shape", TestFishingWatch)
    runner.Add("ReplayerFeature parses and executes a script", TestReplayerRuns)
    runner.Add("RecorderFeature records keys and saves the script", TestRecorderSaves)
}

TestKeySpecMapping() {
    Assert.Equal("{f down}{f up}", KeySpecToSequence("f"))
    Assert.Equal("{Alt down}{f down}", KeySpecToSequence("alt + f:down"))
    Assert.Equal("{f up}{Alt up}", KeySpecToSequence("alt + f:up"))
    Assert.Equal("{Ctrl down}{v down}{v up}{Ctrl up}", KeySpecToSequence("ctrl + v"))
    Assert.Equal("!f", KeySpecToHotkeyName("alt + f"))
    Assert.Equal("^Numpad5", KeySpecToHotkeyName("ctrl + numpad-5"))
    Assert.Equal("LButton", NormalizeKeyName("l-button"))
    Assert.Equal("Esc", NormalizeKeyName("esc"))
}

MakeConfig(lines := "") {
    path := A_Temp "\gis-ahkv2-config-" A_TickCount "-" Random(1, 100000) ".ini"
    FileAppend(lines, path, "UTF-8")
    config := ConfigStore(path)
    config.Load()
    return config
}

TestPickerFastPickup() {
    color := FakeColorService()
    color.SetFindAnyCallback(PickerFastFindAny)

    input := FakeInputService()
    picker := PickerFeature(
        A_Temp,
        FakeHotkeys(),
        FakeTimers(),
        color,
        FakeWindowService(),
        FakeSceneService("normal"),
        FakeStateService(),
        input,
        MakeConfig(),
        FakeHud(),
        FakeLogger()
    )

    picker.Tick()

    Assert.ArrayEqual(["press|f"], input.events)
}

PickerFastFindAny(colors, area, step := 2) {
    if (colors = 0x323232) {
        return [1400, 500, 0x323232]
    }
    if IsObject(colors) {
        return [1500, 505, 0xACFF45]
    }
    return false
}

TestPickerQuickSkip() {
    color := FakeColorService()
    color.SetFindAnyCallback(PickerSkipFindAny)

    input := FakeInputService()
    picker := PickerFeature(
        A_Temp,
        FakeHotkeys(),
        FakeTimers(),
        color,
        FakeWindowService(),
        FakeSceneService("dialogue"),
        FakeStateService(),
        input,
        MakeConfig(),
        FakeHud(),
        FakeLogger()
    )

    picker.Tick()

    Assert.ArrayEqual(["press|space", "clickat|1600|600"], input.events)
}

PickerSkipFindAny(colors, area, step := 2) {
    if IsObject(colors) {
        return [1600, 600, colors[1]]
    }
    return false
}

TestJumpAssistDoubleTap() {
    config := MakeConfig("[misc]`nuse-better-jump=1`n")
    timers := FakeTimers()
    input := FakeInputService()
    state := FakeStateService()
    state.flags["free"] := true

    feature := JumpAssistFeature(
        FakeHotkeys(), timers, input, FakeSceneService("normal"), state, config, FakeLogger()
    )
    feature.Initialize()

    feature.HandleSpaceDown()
    feature.HandleSpaceUp()

    Assert.True(timers.Has("jump-assist/jump"))
    timers.entries["jump-assist/jump"].callback.Call()
    Assert.ArrayEqual(["press|space"], input.events)

    state.flags["frozen"] := true
    feature.Tick()
    Assert.Equal(2, input.events.Length)
    Assert.Equal("press|space", input.events[2])
}

class StubParty {
    __New(aiming := false) {
        this.aiming := aiming
    }
    IsAiming() {
        return this.aiming
    }
}

TestUnholdFeature() {
    input := FakeInputService()
    state := FakeStateService()
    feature := UnholdFeature(
        FakeHotkeys(), input, FakeSceneService("normal"), state, StubParty(), FakeLogger()
    )
    feature.Initialize()

    feature.HandleDown()
    feature.HandleUp()
    Assert.ArrayEqual(["press|x:down", "press|x:up"], input.events)

    state.flags["free"] := true
    feature.HandleDown()
    Assert.Equal(2, input.events.Length)
}

TestMenuAssist() {
    config := MakeConfig("[better-pickup]`nuse-quick-skip=1`n")
    input := FakeInputService()
    scene := FakeSceneService("menu")

    feature := MenuAssistFeature(
        FakeHotkeys(), scene, input, FakeColorService(), FakeWindowService(), config, FakeLogger()
    )
    feature.Initialize()
    feature.HandleRightClick()
    Assert.ArrayEqual(["press|Esc"], input.events)

    scene.current := "normal"
    feature.HandleRightClick()
    Assert.Equal(1, input.events.Length)
}

TestFishingWatch() {
    color := FakeColorService()
    color.SetFindAllCallback(FishingFindAll)
    color.SetFindAnyCallback(FishingFindAny)

    timers := FakeTimers()
    input := FakeInputService()
    state := FakeStateService()
    sound := FakeSoundService()
    hud := FakeHud()

    feature := FishingFeature(
        FakeHotkeys(), timers, color, FakeWindowService(),
        FakeSceneService("normal"), state, input, sound, hud, FakeLogger()
    )
    feature.Initialize()

    state.flags["free"] := true
    feature.Toggle()
    Assert.False(feature.isActive)
    Assert.Equal(1, sound.beeps.Length)

    state.flags.Delete("free")
    feature.Toggle()
    Assert.True(feature.isActive)
    Assert.True(timers.Has("fishing/watch"))
    Assert.Equal("1|auto fish [ON]", hud.messages[1])

    feature.Watch()
    Assert.True(feature.isPulling)
    Assert.ArrayEqual(["press|LButton:down"], input.events)
    Assert.True(timers.Has("fishing/pull-up"))

    feature.Toggle()
    Assert.False(feature.isActive)
    Assert.False(timers.Has("fishing/watch"))
}

FishingFindAll(colors, area, step := 2) {
    if (colors = 0xFFFFFF && area[1][1] = "94%") {
        return true
    }
    if (colors = 0xFFE92C) {
        return false
    }
    return false
}

FishingFindAny(colors, area, step := 2) {
    if (colors != 0xFFFFC0) {
        return false
    }
    if (area[1][2] = "8%") {
        return [800, 100, colors]
    }
    return [840, 120, colors]
}

TestReplayerRuns() {
    dir := A_Temp "\gis-ahkv2-replay-" A_TickCount
    DirCreate(dir "\replay")
    FileAppend(
        "100 f`n200 l-button 50%,60%`n@sleep 10`n",
        dir "\replay\5.txt",
        "UTF-8"
    )

    timers := FakeTimers()
    input := FakeInputService()
    hud := FakeHud()
    replayer := ReplayerFeature(
        dir, FakeHotkeys(), timers, input, FakeWindowService(),
        EventBus(), hud, FakeSoundService(), FakeDictionaryService(), FakeLogger()
    )
    replayer.Initialize()

    replayer.Start(5)
    Assert.True(replayer.isActive)
    Assert.Equal(3, replayer.queue.Length)
    Assert.True(timers.Has(ReplayerFeature.TOKEN))

    timers.entries[ReplayerFeature.TOKEN].callback.Call()
    Assert.Equal("press|f", input.events[1])
    Assert.True(timers.Has(ReplayerFeature.TOKEN))

    timers.entries[ReplayerFeature.TOKEN].callback.Call()
    Assert.Equal("moveto|800|540", input.events[2])
    Assert.Equal("press|l-button", input.events[3])

    timers.entries[ReplayerFeature.TOKEN].callback.Call()
    timers.entries[ReplayerFeature.TOKEN].callback.Call()

    Assert.False(replayer.isActive)
    Assert.Equal("8|end_replaying", hud.messages[hud.messages.Length])

    try DirDelete(dir, true)
}

TestRecorderSaves() {
    dir := A_Temp "\gis-ahkv2-record-" A_TickCount

    hotkeys := FakeHotkeys()
    input := FakeInputService()
    input.mousePos := [800, 450]
    hud := FakeHud()

    recorder := RecorderFeature(
        dir, hotkeys, input, FakeWindowService(),
        EventBus(), hud, FakeSoundService(), FakeDictionaryService(), FakeLogger()
    )
    recorder.Initialize()

    recorder.Start()
    Assert.True(recorder.isActive)
    Assert.Equal(1 + RecorderFeature.KEY_LIST.Length * 3 * 2, hotkeys.entries.Length)

    recorder.RecordKey("f:down")
    recorder.RecordKey("l-button:down")
    recorder.Stop()

    Assert.False(recorder.isActive)

    path := dir "\replay\0.txt"
    Assert.True(FileExist(path) != 0)
    content := FileRead(path, "UTF-8")
    Assert.True(InStr(content, "1000 f:down") = 1)
    Assert.True(InStr(content, "l-button:down 50%,50%") > 0)

    try DirDelete(dir, true)
}
