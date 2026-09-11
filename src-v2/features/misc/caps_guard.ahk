class CapsGuardFeature {
    __New(hotkeys, scene, events, sound, logger := "") {
        this.hotkeys := hotkeys
        this.scene := scene
        this.events := events
        this.sound := sound
        this.logger := logger
        this.started := false
    }

    Initialize() {
        if this.started {
            return
        }

        this.started := true
        this.hotkeys.Register("CapsLock", ObjBindMethod(this, "HandleCapsLock"))
        this.events.On("scene:changed", ObjBindMethod(this, "HandleSceneChanged"))
    }

    HandleCapsLock(*) {
        if !this.scene.Is("normal") {
            return
        }

        if IsObject(this.sound) {
            this.sound.Beep()
        }
    }

    HandleSceneChanged(*) {
        if this.scene.Is("normal") {
            SetCapsLockState("Off")
        }
    }
}
