class CharacterService {
    static VISIONS := Map(
        "anemo", true, "cryo", true, "dendro", true, "electro", true,
        "geo", true, "hydro", true, "pyro", true
    )
    static WEAPONS := Map(
        "bow", true, "catalyst", true, "claymore", true,
        "polearm", true, "sword", true
    )

    __New(rootDir, dictionary, logger := "") {
        this.rootDir := rootDir
        this.dictionary := dictionary
        this.logger := logger
        this.data := Map()
        this.loaded := false
    }

    EnsureLoaded() {
        if !this.loaded {
            this.Load()
        }
        return this
    }

    Load() {
        indexPath := this.rootDir "\data\character\index.yaml"
        index := ReadYamlLite(indexPath)
        names := index.Has("data") ? index["data"] : []

        data := Map()
        for name in names {
            path := this.rootDir "\data\character\" name ".yaml"
            if !FileExist(path) {
                this.Log("Missing character data file: " name)
                continue
            }
            data[name] := this.Normalize(name, ReadYamlLite(path))
        }

        this.data := data
        this.loaded := true
        this.Log("Characters loaded: " data.Count)
        return this
    }

    Names() {
        this.EnsureLoaded()
        names := []
        for name, _entry in this.data {
            names.Push(name)
        }
        return names
    }

    Get(name, key := "") {
        this.EnsureLoaded()
        if (name = "" || !this.data.Has(name)) {
            return ""
        }

        entry := this.data[name]
        if (key = "") {
            return entry
        }
        return entry.Has(key) ? entry[key] : ""
    }

    Is(name, keyword) {
        if (keyword = "5-star") {
            return this.Get(name, "star") = 5
        }

        if CharacterService.VISIONS.Has(keyword) {
            return this.Get(name, "vision") = keyword
        }

        if CharacterService.WEAPONS.Has(keyword) {
            return this.Get(name, "weapon") = keyword
        }

        return false
    }

    Normalize(name, raw) {
        weapon := raw.Has("weapon") ? raw["weapon"] : ""

        entry := Map(
            "cdE", this.PadPair(this.AsNumberList(raw, "cd-e")),
            "cdQ", raw.Has("cd-q") ? raw["cd-q"] : 0,
            "color", raw.Has("color") ? raw["color"] : [],
            "constellation", 0,
            "durationE", this.PadPair(this.AsNumberList(raw, "duration-e")),
            "durationQ", raw.Has("duration-q") ? raw["duration-q"] : 0,
            "onLongPress", "",
            "onSideButton1", "",
            "onSideButton2", "",
            "onSwitch", "",
            "star", raw.Has("star") ? raw["star"] : 0,
            "typeE", raw.Has("type-e") ? raw["type-e"] : 0,
            "typeSprint", raw.Has("type-sprint") ? raw["type-sprint"] : 0,
            "vision", raw.Has("vision") ? raw["vision"] : "",
            "weapon", weapon
        )

        entry["constellation"] := this.PickOverride(name, weapon, "constellation") + 0
        entry["onLongPress"] := this.PickOverride(name, weapon, "on-long-press")
        entry["onSideButton1"] := this.PickOverride(name, weapon, "on-side-button-1")
        entry["onSideButton2"] := this.PickOverride(name, weapon, "on-side-button-2")
        entry["onSwitch"] := this.PickOverride(name, weapon, "on-switch")

        if (name = "traveler") {
            vision := this.PickOverride(name, weapon, "vision")
            if (vision != "" && vision != "0") {
                entry["vision"] := vision
            }
        }

        return entry
    }

    AsNumberList(raw, key) {
        if !raw.Has(key) {
            return [0]
        }
        value := raw[key]
        if IsObject(value) {
            return value
        }
        return [value + 0]
    }

    PadPair(list) {
        if !IsObject(list) || list.Length = 0 {
            return [0, 0]
        }
        if (list.Length = 2) {
            return [list[1], list[2]]
        }
        return [list[1], list[1]]
    }

    PickOverride(name, weapon, key) {
        iniPath := this.rootDir "\data\character.ini"

        for section in this.SectionCandidates(name, weapon) {
            if (section = "" || !this.HasIniSection(iniPath, section)) {
                continue
            }
            return IniRead(iniPath, section, key, "0")
        }

        return "0"
    }

    SectionCandidates(name, weapon) {
        candidates := [name]

        if IsObject(this.dictionary) {
            enName := this.dictionary.GetVariant(name, 1)
            if (enName != "" && enName != name) {
                candidates.Push(enName)
            }
            if (A_Language = "0804") {
                zhName := this.dictionary.GetVariant(name, 2)
                if (zhName != "" && zhName != name) {
                    candidates.Push(zhName)
                }
            }
        }

        if (weapon != "") {
            candidates.Push(weapon)
        }
        candidates.Push("all")
        return candidates
    }

    HasIniSection(path, section) {
        if !FileExist(path) {
            return false
        }
        try {
            return IniRead(path, section) != ""
        } catch {
            return false
        }
    }

    Log(message) {
        if IsObject(this.logger) {
            this.logger.Debug(message)
        }
    }
}
