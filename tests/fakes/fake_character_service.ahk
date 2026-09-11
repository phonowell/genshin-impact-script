#Requires AutoHotkey v2.0

class FakeCharacterService {
    __New() {
        this.data := Map()
        this.loaded := false
        this.loadCount := 0
    }

    Is(name, keyword) {
        if (keyword = "5-star") {
            return this.Get(name, "star") = 5
        }
        entry := this.data.Has(name) ? this.data[name] : ""
        if !IsObject(entry) {
            return false
        }
        if entry.Has("vision") && entry["vision"] = keyword {
            return true
        }
        return entry.Has("weapon") && entry["weapon"] = keyword
    }

    EnsureLoaded() {
        return this
    }

    Load() {
        this.loaded := true
        this.loadCount += 1
        return this
    }

    Get(name, key := "") {
        if (name = "" || !this.data.Has(name)) {
            return ""
        }

        entry := this.data[name]
        if (key = "") {
            return entry
        }
        return entry.Has(key) ? entry[key] : ""
    }
}
