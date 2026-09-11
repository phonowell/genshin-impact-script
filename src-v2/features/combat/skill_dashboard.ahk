class SkillDashboardFeature {
    static FIRST_SLOT := 11

    __New(hud, timers, skill, party, state, config, logger := "") {
        this.hud := hud
        this.timers := timers
        this.skill := skill
        this.party := party
        this.state := state
        this.config := config
        this.logger := logger
        this.started := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        if !this.config.GetBool("misc", "use-skill-timer") {
            return
        }

        this.timers.Add("skill-dashboard/watch", 200, ObjBindMethod(this, "Update"))
    }

    Update() {
        if !this.state.Has("single") {
            this.HideAll()
            return
        }

        now := A_TickCount
        loop 5 {
            n := A_Index

            cd := this.skill.CountdownAt(n)
            dur := this.skill.DurationAt(n)
            if (!cd && !dur) {
                continue
            }

            if (now >= cd) {
                this.skill.countdown[n] := 0
                cd := 0
            }
            if (now >= dur) {
                this.skill.duration[n] := 0
                dur := 0
            }

            tag := (n = this.party.current) ? " [x]" : ""
            listMessage := []

            if cd {
                cache := this.skill.cache[n]
                progress := this.RenderProgress(cache[1] - (cd - now), cache[1], "floor")
                listMessage.Push(progress " " this.FormatDuration(now - cd) tag)
            } else {
                listMessage.Push("=====" tag)
            }

            if dur {
                progress := this.RenderProgress(dur - now, this.skill.cache[n][2], "ceil")
                listMessage.Push(progress " [" this.FormatDuration(dur - now) "]")
            }

            slot := SkillDashboardFeature.FIRST_SLOT + n - 1
            if (Abs(cd) + dur = 0) {
                this.hud.Hide(slot)
                continue
            }

            text := ""
            for index, line in listMessage {
                if (index > 1) {
                    text .= "`n"
                }
                text .= line
            }
            this.hud.Show(slot, text, 0)
        }
    }

    HideAll() {
        this.hud.HideRange(
            SkillDashboardFeature.FIRST_SLOT,
            SkillDashboardFeature.FIRST_SLOT + 4
        )
    }

    FormatDuration(n) {
        if (Abs(n) > 1000) {
            return Floor(n * 0.001) "s"
        }
        return Round(n * 0.001, 1) "s"
    }

    RenderProgress(n, m, method) {
        if !(m > 0) {
            return "====="
        }

        percent := n * 5 / m
        if (method = "ceil") {
            percent := Ceil(percent)
        } else if (method = "floor") {
            percent := Floor(percent)
        } else {
            percent := Round(percent)
        }

        result := ""
        loop 5 {
            i := A_Index
            if (percent > i) {
                result .= "#"
            } else if (percent = i) {
                result .= ">"
            } else {
                result .= "-"
            }
        }
        return result
    }
}
