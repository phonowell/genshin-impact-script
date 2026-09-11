class HotkeyRegistry {
    __New(logger := "") {
        this.logger := logger
        this.entries := Map()
        this.bindings := Map()
        this.nextToken := 1
        this.enabled := false
        this.scope := ""
    }

    SetScope(predicate) {
        this.scope := predicate
        if this.enabled {
            for name, _list in this.bindings {
                this.ApplyBinding(name)
            }
        }
    }

    Register(name, callback, options := "", scoped := true) {
        token := this.nextToken
        this.nextToken += 1

        this.entries[token] := {
            name: name,
            callback: callback,
            options: options,
            scoped: scoped,
        }

        if !this.bindings.Has(name) {
            this.bindings[name] := []
        }
        this.bindings[name].Push(token)

        if this.enabled {
            this.ApplyBinding(name)
        }

        return token
    }

    Unregister(token) {
        if !this.entries.Has(token) {
            return false
        }

        entry := this.entries[token]
        this.entries.Delete(token)

        if this.bindings.Has(entry.name) {
            list := this.bindings[entry.name]
            for index, item in list {
                if (item = token) {
                    list.RemoveAt(index)
                    break
                }
            }
            if (list.Length = 0) {
                this.bindings.Delete(entry.name)
                this.SetEntryState(entry, "Off")
            }
        }

        return true
    }

    EnableAll() {
        for name, _list in this.bindings {
            this.ApplyBinding(name)
        }
        this.enabled := true
    }

    DisableAll() {
        for name, list in this.bindings {
            if (list.Length > 0 && this.entries.Has(list[1])) {
                this.SetEntryState(this.entries[list[1]], "Off")
            }
        }
        this.enabled := false
    }

    ApplyBinding(name) {
        list := this.bindings[name]
        if (list.Length = 0 || !this.entries.Has(list[1])) {
            return
        }

        entry := this.entries[list[1]]
        if (entry.scoped && IsObject(this.scope)) {
            HotIf(this.scope)
        }
        try {
            Hotkey(name, ObjBindMethod(this, "Dispatch", name), entry.options " On")
        } finally {
            HotIf()
        }

        if IsObject(this.logger) {
            this.logger.Debug("Registered hotkey: " name)
        }
    }

    SetEntryState(entry, state) {
        if (entry.scoped && IsObject(this.scope)) {
            HotIf(this.scope)
        }
        try {
            Hotkey(entry.name, , state)
        } finally {
            HotIf()
        }
    }

    Dispatch(name, *) {
        if !this.bindings.Has(name) {
            return
        }
        for token in this.bindings[name].Clone() {
            if this.entries.Has(token) {
                this.entries[token].callback.Call()
            }
        }
    }
}
