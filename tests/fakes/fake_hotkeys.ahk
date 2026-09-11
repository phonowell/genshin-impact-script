#Requires AutoHotkey v2.0

class FakeHotkeys {
    __New() {
        this.entries := []
    }

    Register(name, callback, options := "", scoped := true) {
        this.entries.Push({
            name: name,
            callback: callback,
            options: options,
            scoped: scoped,
        })
        return this.entries.Length
    }

    Unregister(token) {
        if (token < 1 || token > this.entries.Length) {
            return false
        }
        this.entries[token] := ""
        return true
    }
}
