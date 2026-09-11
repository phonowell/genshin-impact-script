#Requires AutoHotkey v2.0

class FakeDictionaryService {
    __New() {
        this.entries := Map()
    }

    Get(name) {
        return this.entries.Has(name) ? this.entries[name] : name
    }

    GetVariant(name, index) {
        return ""
    }
}
