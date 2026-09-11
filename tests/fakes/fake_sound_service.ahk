#Requires AutoHotkey v2.0

class FakeSoundService {
    __New() {
        this.beeps := []
    }

    Beep(n := 1, callback := "") {
        this.beeps.Push(n)
        if IsObject(callback) {
            callback.Call()
        }
    }

    SetGameActive(active) {
        this.beeps.Push(active ? "unmute" : "mute")
    }
}
