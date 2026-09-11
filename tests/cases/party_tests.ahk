#Requires AutoHotkey v2.0

RegisterPartyTests(runner) {
    runner.Add("PartyService counts members from the name strip", TestPartyCountsMembers)
    runner.Add("PartyService scan resolves names and current slot", TestPartyScanDetectsNamesAndCurrent)
    runner.Add("PartyService presses 1 when current slot is unknown", TestPartyScanPresses1WhenUnknown)
    runner.Add("PartyService applies party:switch events", TestPartySwitchEvent)
}

MakePartyService(color, characters) {
    state := FakeStateService()
    state.flags["ready"] := true
    state.flags["single"] := true

    return PartyService(
        FakeHotkeys(),
        FakeTimers(),
        color,
        FakeWindowService(),
        FakeCaptureService(),
        FakeSceneService("normal"),
        state,
        characters,
        FakeDictionaryService(),
        EventBus(),
        FakeHud(),
        FakeInputService(),
        FakeLogger()
    )
}

TestPartyCountsMembers() {
    color := FakeColorService()
    color.SetFindAnyCallback(PartyCountFindAny)

    party := MakePartyService(color, FakeCharacterService())
    party.CountMembers()

    Assert.Equal(4, party.size)
    Assert.True(party.IsSlotValid(4))
    Assert.False(party.IsSlotValid(5))

    wide := party.MakeArea(1, false)
    Assert.Equal("92%", wide[1][1])
    Assert.Equal("18%", wide[1][2])
    Assert.Equal("96%", wide[2][1])
    Assert.Equal("28%", wide[2][2])

    narrow := party.MakeArea(2, true)
    Assert.Equal("96%", narrow[1][1])
    Assert.Equal("27%", narrow[1][2])
    Assert.Equal("98%", narrow[2][1])
    Assert.Equal("37%", narrow[2][2])
}

PartyCountFindAny(colors, area, step := 2) {
    if (colors != 0xFFFFFF || area[1][1] != "97%") {
        return false
    }

    hits := Map(135, 200, 245, 300, 345, 400)
    y1 := area[1][2]
    if hits.Has(y1) {
        return [1500, hits[y1], 0xFFFFFF]
    }
    return false
}

TestPartyScanDetectsNamesAndCurrent() {
    characters := FakeCharacterService()
    characters.data["albedo"] := Map(
        "color", [[11, 22, 33]],
        "vision", "geo",
        "constellation", 0
    )
    characters.data["klee"] := Map(
        "color", [[44, 55, 66]],
        "vision", "pyro",
        "constellation", 0
    )

    color := FakeColorService()
    color.SetFindAnyCallback(PartyScanFindAny)
    color.SetFindColorCallback(PartyScanFindColor)
    color.SetFindAllCallback(PartyScanFindAll)

    input := FakeInputService()
    bus := EventBus()
    probe := SceneChangeProbe()

    party := MakePartyService(color, characters)
    party.input := input
    party.events := bus
    bus.On("party:changed", ObjBindMethod(probe, "Record"))

    members := party.Scan("test")

    Assert.Equal(2, party.size)
    Assert.Equal("albedo", party.slots[1])
    Assert.Equal("klee", party.slots[2])
    Assert.Equal(2, party.current)
    Assert.Equal("klee", party.name)
    Assert.ArrayEqual(["albedo", "klee"], members)
    Assert.Equal(1, probe.count)
    Assert.Equal(0, input.events.Length)
    Assert.Equal("3|albedo", party.hud.messages[6])
    Assert.Equal("4|klee *", party.hud.messages[7])
    Assert.Equal(1, characters.loadCount)
}

PartyScanFindAny(colors, area, step := 2) {
    if (colors != 0xFFFFFF || area[1][1] != "97%") {
        return false
    }
    return area[1][2] = 135 ? [1500, 200, 0xFFFFFF] : false
}

PartyScanFindColor(color, area) {
    if (area[1][1] != "92%") {
        return false
    }

    if (area[1][2] = "27%") {
        for candidate in [11, 22, 33] {
            if (candidate = color) {
                return [1400, 300, color]
            }
        }
        return false
    }

    if (area[1][2] = "36%") {
        for candidate in [44, 55, 66] {
            if (candidate = color) {
                return [1400, 380, color]
            }
        }
        return false
    }

    return false
}

PartyScanFindAll(colors, area, step := 2) {
    if (area[1][1] != "96%") {
        return false
    }
    return area[1][2] = "27%"
}

TestPartyScanPresses1WhenUnknown() {
    characters := FakeCharacterService()
    characters.data["albedo"] := Map(
        "color", [[11, 22, 33]],
        "vision", "geo",
        "constellation", 0
    )

    color := FakeColorService()
    color.SetFindAnyCallback(PartyScanFindAny)
    color.SetFindColorCallback(PartyScanFindColor)
    color.SetFindAllCallback(PartyAllFindAll)

    input := FakeInputService()
    party := MakePartyService(color, characters)
    party.input := input
    party.SetSound(FakeSoundService())

    party.Scan("test")

    Assert.Equal(2, party.size)
    Assert.Equal(0, party.current)
    Assert.ArrayEqual(["down|1", "up|1"], input.events)
}

PartyAllFindAll(colors, area, step := 2) {
    return true
}

TestPartySwitchEvent() {
    color := FakeColorService()
    characters := FakeCharacterService()
    characters.data["albedo"] := Map("name", "Albedo")
    characters.data["fischl"] := Map("name", "Fischl")

    party := MakePartyService(color, characters)
    party.Initialize()
    party.size := 2
    party.slots := ["albedo", "fischl"]
    party.current := 1
    party.name := "albedo"

    party.events.Emit("party:switch", 2)

    Assert.Equal(2, party.current)
    Assert.Equal("fischl", party.name)
    Assert.True(party.tsSwitch > 0)
    Assert.Equal("fischl", party.SlotName(2))
    Assert.Equal("", party.SlotName(9))
}
