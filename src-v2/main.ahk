#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

#Include platform\graphics\gdip_backend.ahk
#Include bootstrap\app.ahk
#Include bootstrap\wiring.ahk
#Include runtime\logger.ahk
#Include runtime\events.ahk
#Include runtime\timer.ahk
#Include runtime\config.ahk
#Include runtime\hud.ahk
#Include runtime\hotkeys.ahk
#Include runtime\services.ahk
#Include platform\graphics\capture_service.ahk
#Include platform\graphics\color_service.ahk
#Include platform\storage\yaml_store.ahk
#Include platform\windows\window_service.ahk
#Include platform\windows\input_service.ahk
#Include platform\windows\sound_service.ahk
#Include platform\windows\tray_service.ahk
#Include domain\character\character_service.ahk
#Include domain\dictionary\dictionary_service.ahk
#Include domain\party\party_detector.ahk
#Include domain\scene\scene_detector.ahk
#Include domain\skill\skill_service.ahk
#Include domain\state\state_rules.ahk
#Include domain\state\state_detector.ahk
#Include features\combat\skill_dashboard.ahk
#Include features\combat\tactic_service.ahk
#Include features\fishing\fishing.ahk
#Include features\menu\menu_assist.ahk
#Include features\misc\caps_guard.ahk
#Include features\party\party_switch.ahk
#Include features\movement\auto_forward.ahk
#Include features\movement\camera_control.ahk
#Include features\movement\jump_assist.ahk
#Include features\movement\unhold.ahk
#Include features\pickup\picker.ahk
#Include features\recorder\recorder.ahk
#Include features\recorder\replayer.ahk
#Include features\window\window_position.ahk

rootDir := RegExReplace(A_ScriptDir, "[\\/]+src-v2$")
app := BuildApp(rootDir)
OnExit(ObjBindMethod(app, "HandleExit"))
app.Start()
