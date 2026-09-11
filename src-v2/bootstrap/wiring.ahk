BuildApp(rootDir := "") {
    if (rootDir = "") {
        rootDir := RegExReplace(A_ScriptDir, "[\\/]+src-v2$")
    }

    services := ServiceContainer()
    RegisterCoreServices(services, rootDir)

    return GenshinApp(rootDir, services)
}

RegisterCoreServices(services, rootDir) {
    services.Register("logger", LoggerFactory.Bind(rootDir))
    services.Register("events", EventBusFactory)
    services.Register("timers", TimerRegistryFactory)
    services.Register("config", ConfigFactory.Bind(rootDir))
    services.Register("hud", HudServiceFactory)
    services.Register("hotkeys", HotkeyRegistryFactory)
    services.Register("capture", CaptureServiceFactory)
    services.Register("color", ColorServiceFactory)
    services.Register("window", WindowServiceFactory)
    services.Register("input", InputServiceFactory)
    services.Register("sound", SoundServiceFactory)
    services.Register("tray", TrayServiceFactory.Bind(rootDir))
    services.Register("scene", SceneDetectorFactory)
    services.Register("state-rules", StateRulesFactory.Bind(rootDir))
    services.Register("state", StateDetectorFactory)
    services.Register("dictionary", DictionaryServiceFactory.Bind(rootDir))
    services.Register("characters", CharacterServiceFactory.Bind(rootDir))
    services.Register("party", PartyServiceFactory)
    services.Register("skill", SkillServiceFactory.Bind(rootDir))
    services.Register("feature:auto-forward", AutoForwardFeatureFactory)
    services.Register("feature:camera-control", CameraControlFeatureFactory)
    services.Register("feature:window-position", WindowPositionFeatureFactory)
    services.Register("feature:picker", PickerFeatureFactory.Bind(rootDir))
    services.Register("feature:jump-assist", JumpAssistFeatureFactory)
    services.Register("feature:unhold", UnholdFeatureFactory)
    services.Register("feature:menu-assist", MenuAssistFeatureFactory)
    services.Register("feature:fishing", FishingFeatureFactory)
    services.Register("feature:recorder", RecorderFeatureFactory.Bind(rootDir))
    services.Register("feature:replayer", ReplayerFeatureFactory.Bind(rootDir))
    services.Register("feature:caps-guard", CapsGuardFeatureFactory)
    services.Register("feature:tactic", TacticServiceFactory)
    services.Register("feature:party-switch", PartySwitchFeatureFactory)
    services.Register("feature:skill-dashboard", SkillDashboardFeatureFactory)
}

LoggerFactory(rootDir, services) {
    logDir := rootDir "\logs"
    if !DirExist(logDir) {
        DirCreate(logDir)
    }
    return Logger(logDir "\gis-ahkv2.log", false)
}

EventBusFactory(services) {
    return EventBus()
}

TimerRegistryFactory(services) {
    return TimerRegistry()
}

ConfigFactory(rootDir, services) {
    return ConfigStore(rootDir "\data\config.ini", services.Get("logger"))
}

HudServiceFactory(services) {
    return HudService(services.Get("timers"), services.Get("logger"))
}

HotkeyRegistryFactory(services) {
    return HotkeyRegistry(services.Get("logger"))
}

ColorServiceFactory(services) {
    return ColorService(
        services.Get("window"),
        services.Get("capture"),
        services.Get("logger")
    )
}

WindowServiceFactory(services) {
    return WindowService(services.Get("config"), services.Get("logger"))
}

CaptureServiceFactory(services) {
    return CaptureService(services.Get("window"), services.Get("logger"))
}

InputServiceFactory(services) {
    return InputService(services.Get("logger"))
}

SoundServiceFactory(services) {
    return SoundService(
        services.Get("config"),
        services.Get("timers"),
        services.Get("logger")
    )
}

TrayServiceFactory(rootDir, services) {
    return TrayService(rootDir, services.Get("logger"))
}

SceneDetectorFactory(services) {
    return SceneDetector(
        services.Get("color"),
        services.Get("window"),
        services.Get("events"),
        services.Get("logger")
    )
}

StateRulesFactory(rootDir, services) {
    rules := StateRules(rootDir "\data\state-colors.ini", services.Get("logger"))
    rules.Load()
    return rules
}

StateDetectorFactory(services) {
    return StateDetector(
        services.Get("color"),
        services.Get("scene"),
        services.Get("state-rules"),
        services.Get("events"),
        services.Get("logger")
    )
}

DictionaryServiceFactory(rootDir, services) {
    service := DictionaryService(rootDir, services.Get("logger"))
    service.Load()
    return service
}

CharacterServiceFactory(rootDir, services) {
    return CharacterService(
        rootDir,
        services.Get("dictionary"),
        services.Get("logger")
    )
}

PartyServiceFactory(services) {
    return PartyService(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("color"),
        services.Get("window"),
        services.Get("capture"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("characters"),
        services.Get("dictionary"),
        services.Get("events"),
        services.Get("hud"),
        services.Get("input"),
        services.Get("logger")
    )
}

AutoForwardFeatureFactory(services) {
    return AutoForwardFeature(
        services.Get("hotkeys"),
        services.Get("input"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("events"),
        services.Get("hud"),
        services.Get("logger")
    )
}

CameraControlFeatureFactory(services) {
    return CameraControlFeature(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("input"),
        services.Get("scene"),
        services.Get("logger")
    )
}

WindowPositionFeatureFactory(services) {
    return WindowPositionFeature(
        services.Get("hotkeys"),
        services.Get("window"),
        services.Get("hud"),
        services.Get("events"),
        services.Get("timers"),
        services.Get("logger")
    )
}

PickerFeatureFactory(rootDir, services) {
    return PickerFeature(
        rootDir,
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("color"),
        services.Get("window"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("input"),
        services.Get("config"),
        services.Get("hud"),
        services.Get("logger")
    )
}

JumpAssistFeatureFactory(services) {
    return JumpAssistFeature(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("input"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("config"),
        services.Get("logger")
    )
}

UnholdFeatureFactory(services) {
    return UnholdFeature(
        services.Get("hotkeys"),
        services.Get("input"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("party"),
        services.Get("logger")
    )
}

MenuAssistFeatureFactory(services) {
    return MenuAssistFeature(
        services.Get("hotkeys"),
        services.Get("scene"),
        services.Get("input"),
        services.Get("color"),
        services.Get("window"),
        services.Get("config"),
        services.Get("logger")
    )
}

FishingFeatureFactory(services) {
    return FishingFeature(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("color"),
        services.Get("window"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("input"),
        services.Get("sound"),
        services.Get("hud"),
        services.Get("logger")
    )
}

RecorderFeatureFactory(rootDir, services) {
    return RecorderFeature(
        rootDir,
        services.Get("hotkeys"),
        services.Get("input"),
        services.Get("window"),
        services.Get("events"),
        services.Get("hud"),
        services.Get("sound"),
        services.Get("dictionary"),
        services.Get("logger")
    )
}

ReplayerFeatureFactory(rootDir, services) {
    return ReplayerFeature(
        rootDir,
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("input"),
        services.Get("window"),
        services.Get("events"),
        services.Get("hud"),
        services.Get("sound"),
        services.Get("dictionary"),
        services.Get("logger")
    )
}

CapsGuardFeatureFactory(services) {
    return CapsGuardFeature(
        services.Get("hotkeys"),
        services.Get("scene"),
        services.Get("events"),
        services.Get("sound"),
        services.Get("logger")
    )
}

SkillServiceFactory(rootDir, services) {
    return SkillService(
        rootDir,
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("color"),
        services.Get("party"),
        services.Get("characters"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("input"),
        services.Get("events"),
        services.Get("config"),
        services.Get("logger")
    )
}

TacticServiceFactory(services) {
    return TacticService(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("input"),
        services.Get("scene"),
        services.Get("state"),
        services.Get("party"),
        services.Get("skill"),
        services.Get("characters"),
        services.Get("feature:auto-forward"),
        services.Get("feature:jump-assist"),
        services.Get("events"),
        services.Get("config"),
        services.Get("logger")
    )
}

PartySwitchFeatureFactory(services) {
    return PartySwitchFeature(
        services.Get("hotkeys"),
        services.Get("timers"),
        services.Get("input"),
        services.Get("party"),
        services.Get("state"),
        services.Get("scene"),
        services.Get("characters"),
        services.Get("skill"),
        services.Get("feature:tactic"),
        services.Get("sound"),
        services.Get("events"),
        services.Get("config"),
        services.Get("logger")
    )
}

SkillDashboardFeatureFactory(services) {
    return SkillDashboardFeature(
        services.Get("hud"),
        services.Get("timers"),
        services.Get("skill"),
        services.Get("party"),
        services.Get("state"),
        services.Get("config"),
        services.Get("logger")
    )
}
