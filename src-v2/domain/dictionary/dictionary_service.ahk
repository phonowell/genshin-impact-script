class DictionaryService {
    __New(rootDir, logger := "") {
        this.rootDir := rootDir
        this.logger := logger
        this.data := Map()
    }

    Load() {
        this.data := Map()
        for name in ["character", "misc"] {
            path := this.rootDir "\data\dictionary\" name ".yaml"
            if !FileExist(path) {
                continue
            }

            for key, group in ReadYamlLite(path) {
                this.data[key] := group
            }
        }

        if IsObject(this.logger) {
            this.logger.Debug("Dictionary loaded")
        }
        return this
    }

    Get(name) {
        if !this.data.Has(name) {
            return name
        }

        group := this.data[name]
        if !IsObject(group) || group.Length = 0 {
            return name
        }

        message := group[1]
        if (A_Language = "0804" && group.Length >= 2) {
            message := group[2]
        }
        return StrReplace(message, "<br>", "`n")
    }

    GetVariant(name, index) {
        if !this.data.Has(name) {
            return ""
        }

        group := this.data[name]
        if !IsObject(group) || index < 1 || index > group.Length {
            return ""
        }
        return StrLower(group[index])
    }
}
