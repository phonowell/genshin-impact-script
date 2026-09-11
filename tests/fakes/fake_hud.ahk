#Requires AutoHotkey v2.0

class FakeHud {
    __New() {
        this.messages := []
    }

    Show(slot, message, timeoutMs := 2000) {
        this.messages.Push(Format("{1}|{2}", slot, message))
    }

    Hide(slot) {
        this.messages.Push(Format("hide|{1}", slot))
    }

    HideRange(firstSlot, lastSlot) {
        slot := firstSlot
        while (slot <= lastSlot) {
            this.Hide(slot)
            slot += 1
        }
    }

    HideAll() {
        this.HideRange(1, 15)
    }
}
