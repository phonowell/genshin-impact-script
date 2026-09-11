#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\src-v2\runtime\events.ahk
#Include ..\src-v2\runtime\config.ahk
#Include ..\src-v2\runtime\services.ahk
#Include ..\src-v2\runtime\logger.ahk
#Include ..\src-v2\runtime\timer.ahk
#Include ..\src-v2\runtime\hotkeys.ahk
#Include ..\src-v2\runtime\hud.ahk
#Include ..\src-v2\platform\graphics\gdip_backend.ahk
#Include ..\src-v2\platform\graphics\capture_service.ahk
#Include ..\src-v2\platform\graphics\color_service.ahk
#Include ..\src-v2\platform\storage\yaml_store.ahk
#Include ..\src-v2\domain\character\character_service.ahk
#Include ..\src-v2\domain\dictionary\dictionary_service.ahk
#Include ..\src-v2\domain\party\party_detector.ahk
#Include ..\src-v2\domain\skill\skill_service.ahk
#Include ..\src-v2\domain\scene\scene_detector.ahk
#Include ..\src-v2\domain\state\state_rules.ahk
#Include ..\src-v2\domain\state\state_detector.ahk
#Include ..\src-v2\platform\windows\input_service.ahk
#Include ..\src-v2\platform\windows\window_service.ahk
#Include ..\src-v2\platform\windows\sound_service.ahk
#Include ..\src-v2\platform\windows\tray_service.ahk
#Include ..\src-v2\features\combat\skill_dashboard.ahk
#Include ..\src-v2\features\misc\caps_guard.ahk
#Include ..\src-v2\features\combat\tactic_service.ahk
#Include ..\src-v2\features\fishing\fishing.ahk
#Include ..\src-v2\features\menu\menu_assist.ahk
#Include ..\src-v2\features\movement\auto_forward.ahk
#Include ..\src-v2\features\movement\camera_control.ahk
#Include ..\src-v2\features\movement\jump_assist.ahk
#Include ..\src-v2\features\movement\unhold.ahk
#Include ..\src-v2\features\pickup\picker.ahk
#Include ..\src-v2\features\party\party_switch.ahk
#Include ..\src-v2\features\recorder\recorder.ahk
#Include ..\src-v2\features\recorder\replayer.ahk
#Include ..\src-v2\features\window\window_position.ahk

#Include lib\assert.ahk
#Include lib\test_runner.ahk
#Include fakes\fake_capture_service.ahk
#Include fakes\fake_character_service.ahk
#Include fakes\fake_color_service.ahk
#Include fakes\fake_dictionary_service.ahk
#Include fakes\fake_gdip_backend.ahk
#Include fakes\fake_hotkeys.ahk
#Include fakes\fake_hud.ahk
#Include fakes\fake_input_service.ahk
#Include fakes\fake_logger.ahk
#Include fakes\fake_scene_service.ahk
#Include fakes\fake_sound_service.ahk
#Include fakes\fake_timers.ahk
#Include fakes\fake_window_service.ahk
#Include cases\runtime_tests.ahk
#Include cases\scene_tests.ahk
#Include cases\state_tests.ahk
#Include cases\capture_tests.ahk
#Include cases\data_tests.ahk
#Include cases\party_tests.ahk
#Include cases\feature_tests.ahk
#Include cases\feature_tests2.ahk
#Include cases\combat_tests.ahk

runner := TestRunner()
RegisterRuntimeTests(runner)
RegisterSceneTests(runner)
RegisterStateTests(runner)
RegisterCaptureTests(runner)
RegisterDataTests(runner)
RegisterPartyTests(runner)
RegisterFeatureTests(runner)
RegisterFeatureTests2(runner)
RegisterCombatTests(runner)
ExitApp(runner.Run())
