#Requires AutoHotkey v2.0

RegisterDataTests(runner) {
    runner.Add("ReadYamlLite parses scalars, lists and block lists", TestYamlLiteParsesValues)
    runner.Add("DictionaryService loads localized groups", TestDictionaryServiceLoadsGroups)
    runner.Add("CharacterService loads yaml data and ini overrides", TestCharacterServiceLoadsAndOverrides)
}

TestYamlLiteParsesValues() {
    path := A_Temp "\gis-ahkv2-yaml-" A_TickCount ".yaml"
    FileAppend(
        "scalar: 4`n"
        . "list: [5, 10]`n"
        . "nested: [[1, 2], [3, 4]]`n"
        . "block:`n"
        . "  - one`n"
        . "  - two`n"
        . "name: hello world`n",
        path,
        "UTF-8"
    )

    data := ReadYamlLite(path)

    Assert.Equal(4, data["scalar"])
    Assert.ArrayEqual([5, 10], data["list"])
    Assert.Equal(2, data["nested"].Length)
    Assert.ArrayEqual([1, 2], data["nested"][1])
    Assert.ArrayEqual(["one", "two"], data["block"])
    Assert.Equal("hello world", data["name"])

    try FileDelete(path)
}

TestDictionaryServiceLoadsGroups() {
    dir := A_Temp "\gis-ahkv2-dict-" A_TickCount
    DirCreate(dir "\data\dictionary")

    FileAppend(
        "albedo:`n  - Albedo`n  - 阿贝多`n",
        dir "\data\dictionary\character.yaml",
        "UTF-8"
    )
    FileAppend(
        "party_is_cleared:`n  - Party is cleared`n  - 已清空小队`n",
        dir "\data\dictionary\misc.yaml",
        "UTF-8"
    )

    dictionary := DictionaryService(dir, FakeLogger())
    dictionary.Load()

    expectedAlbedo := A_Language = "0804" ? "阿贝多" : "Albedo"
    Assert.Equal(expectedAlbedo, dictionary.Get("albedo"))
    Assert.Equal("albedo", dictionary.GetVariant("albedo", 1))
    Assert.Equal("missing_key", dictionary.Get("missing_key"))

    try DirDelete(dir, true)
}

TestCharacterServiceLoadsAndOverrides() {
    dir := A_Temp "\gis-ahkv2-char-" A_TickCount
    DirCreate(dir "\data\character")

    FileAppend(
        "data:`n  - albedo`n  - klee`n",
        dir "\data\character\index.yaml",
        "UTF-8"
    )
    FileAppend(
        "cd-e: 4`n"
        . "cd-q: 12`n"
        . "color: [[13682354, 13747629, 13616563]]`n"
        . "duration-e: 30`n"
        . "star: 5`n"
        . "vision: geo`n"
        . "weapon: sword`n",
        dir "\data\character\albedo.yaml",
        "UTF-8"
    )
    FileAppend(
        "cd-e: [8, 10]`n"
        . "cd-q: 15`n"
        . "color: [[1, 2, 3], [4, 5, 6]]`n"
        . "star: 5`n"
        . "vision: pyro`n"
        . "weapon: catalyst`n",
        dir "\data\character\klee.yaml",
        "UTF-8"
    )
    FileAppend(
        "[albedo]`nconstellation = 2`non-switch = skill`n",
        dir "\data\character.ini",
        "UTF-8"
    )

    characters := CharacterService(dir, FakeDictionaryService(), FakeLogger())
    characters.Load()

    albedo := characters.Get("albedo")
    Assert.Equal(5, albedo["star"])
    Assert.Equal("geo", albedo["vision"])
    Assert.Equal("sword", albedo["weapon"])
    Assert.ArrayEqual([4, 4], albedo["cdE"])
    Assert.Equal(12, albedo["cdQ"])
    Assert.ArrayEqual([30, 30], albedo["durationE"])
    Assert.Equal(2, albedo["constellation"])
    Assert.Equal("skill", albedo["onSwitch"])
    Assert.Equal(1, albedo["color"].Length)
    Assert.ArrayEqual([13682354, 13747629, 13616563], albedo["color"][1])

    klee := characters.Get("klee")
    Assert.ArrayEqual([8, 10], klee["cdE"])
    Assert.Equal(2, klee["color"].Length)
    Assert.ArrayEqual([0, 0], klee["durationE"])

    Assert.True(characters.Is("albedo", "5-star"))
    Assert.True(characters.Is("albedo", "geo"))
    Assert.True(characters.Is("albedo", "sword"))
    Assert.False(characters.Is("albedo", "bow"))
    Assert.False(characters.Is("klee", "4-star"))

    Assert.Equal(2, characters.Names().Length)
    Assert.Equal("", characters.Get("missing"))

    try DirDelete(dir, true)
}
