ReadYamlLite(path) {
    if !FileExist(path) {
        throw Error("YAML file not found: " path)
    }

    result := Map()
    lines := StrSplit(FileRead(path, "UTF-8"), "`n", "`r")
    index := 1

    while (index <= lines.Length) {
        line := Trim(lines[index])
        index += 1

        if (line = "" || SubStr(line, 1, 1) = "#") {
            continue
        }

        if !RegExMatch(line, "^([\w-]+):\s*(.*)$", &match) {
            throw Error(Format("Unsupported YAML line in {1}: {2}", path, line))
        }

        key := match[1]
        raw := Trim(match[2])

        if (raw != "") {
            result[key] := YamlLiteValue(raw)
            continue
        }

        items := []
        while (index <= lines.Length) {
            sub := Trim(lines[index])
            if (sub = "") {
                index += 1
                continue
            }
            if (SubStr(sub, 1, 1) != "-") {
                break
            }
            items.Push(Trim(SubStr(sub, 2)))
            index += 1
        }
        result[key] := items
    }

    return result
}

YamlLiteValue(raw) {
    if (SubStr(raw, 1, 1) = "[") {
        inner := Trim(SubStr(raw, 2, StrLen(raw) - 2))

        if (SubStr(inner, 1, 1) = "[") {
            groups := []
            pos := 1
            while RegExMatch(inner, "\[([^\]]*)\]", &match, pos) {
                groups.Push(YamlLiteNumbers(match[1]))
                pos := match.Pos + match.Len
            }
            return groups
        }

        return YamlLiteNumbers(inner)
    }

    return YamlLiteScalar(raw)
}

YamlLiteNumbers(text) {
    values := []
    for part in StrSplit(text, ",") {
        part := Trim(part)
        if (part != "") {
            values.Push(part + 0)
        }
    }
    return values
}

YamlLiteScalar(text) {
    if RegExMatch(text, "^-?\d+(\.\d+)?$") {
        return text + 0
    }
    return text
}
