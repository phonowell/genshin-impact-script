## Notes

### Decision

最终技术方向定为：

- 短期不继续加码 `coffee-ahk`
- 中长期维护主线为 `AutoHotkey v2`
- 旧仓库作为行为参考，不作为未来架构基础

### Why This Direction

- 现有代码的主要不确定性来自自研编译链和自研运行时，而不是业务功能本身
- `AHK v2` 已经覆盖许多当年 `coffee-ahk` 需要补齐的语法与语言能力
- 当前仓库构建失败首先暴露的是工具链与外部依赖问题，而不是单纯业务 bug

### Existing Architecture Summary

- 语言层：CoffeeScript
- 编译层：`coffee-ahk`
- 运行时：`shell-ahk` + vendored `.ahk` libs + 全局单例
- 装配方式：[`source/index.coffee`](/Users/mimiko/Projects/genshin-impact-script/source/index.coffee) 统一导入，[`source/misc.coffee`](/Users/mimiko/Projects/genshin-impact-script/source/misc.coffee) 统一初始化
- 配置/数据：`ini` + `yaml -> json`
- 感知路径：窗口 -> GDI 截图 -> 像素/颜色判断 -> scene/state -> feature

### Smells To Remove In v2

- 巨型全局 `$` API
- 初始化顺序依赖 `task/sort.ts`
- 跨模块隐式单例引用
- 直接在业务模块中写 `Native '...'`
- 兄弟仓库输入作为构建前提
- 场景判断和功能执行耦合过深

### Proposed Target Layout

```text
src-v2/
  main.ahk
  bootstrap/
    app.ahk
    wiring.ahk
  runtime/
    logger.ahk
    config.ahk
    timer.ahk
    events.ahk
    hotkeys.ahk
    services.ahk
  platform/
    windows/
      window_service.ahk
      input_service.ahk
      tray_service.ahk
    graphics/
      capture_service.ahk
      color_service.ahk
      image_regions.ahk
    storage/
      ini_store.ahk
      json_store.ahk
  domain/
    scene/
      scene_detector.ahk
      state_detector.ahk
      party_detector.ahk
    combat/
      skill_service.ahk
      tactic_runner.ahk
    movement/
      movement_service.ahk
      camera_service.ahk
  features/
    pickup.ahk
    fishing.ahk
    recorder.ahk
    replayer.ahk
    hud.ahk
```

### Module Mapping Heuristics

- `window`, `config`, `json`, `timer`, `console`, `sound`: runtime/platform
- `gdip`, `color-manager`, `point`, `area`: platform/graphics
- `scene`, `scene2`, `state`, `party`, `party2`, `character`: domain
- `skill`, `tactic`, `movement`, `camera`, `picker`, `fishing`: features/domain service

### Migration Order Rationale

- 先平台，后识别，最后功能
- 不先迁 `skill` / `tactic`，因为它们依赖 scene/state/party
- 不先迁 `hud` / `menu`，因为它们不决定核心功能可用性

### Validation Strategy

- 建立截图样本库
- 对 `scene/state/party` 做可重复回归
- 每个阶段保留 smoke script，而不是等整库完成再联调

### Open Questions

- `Gdip_All.ahk` 和 `XInput.ahk` 是否存在可靠的 AHK v2 版本，待实现时确认
- `state.yaml` 是否应转为仓库内静态数据，还是通过新工具脚本生成，待确认
- 是否保留 Node 辅助工具处理 `yaml/json` 与发布，当前倾向保留最小 Node 工具链

### Fallback Record

- 因无专用 `AHK v2 migration` skill，本次计划基于仓库结构手工设计
- 若后续在 GDI/XInput/v2 兼容上遇到阻塞，再单独补充验证子计划

### Working Assumptions

- 允许新建独立 `src-v2/`，不强制就地改 `.coffee`
- 允许旧版在 `master` 或 legacy 分支冻结
- 允许先恢复主路径功能，不追求首版 100% 功能覆盖

### Execution Progress

Completed in the current implementation pass:

- wrote `docs/architecture-ahkv2.md`
- wrote `docs/legacy-inventory.md`
- created the first `src-v2` app skeleton
- created runtime services for logging, config, timers, events, hotkeys, and service wiring
- created initial Windows platform wrappers for tray and window management
- added the first input, scene, and state service boundaries in `src-v2`
- added a minimal color-based detection loop for `scene` and `state`
- added cached capture support through vendored `Gdip_All.ahk`
- recovered legacy element colors into repo-owned `data/state-colors.ini`
- migrated the first user-facing features: auto-forward, camera control, and window positioning
- added an initial AHK v2 test harness under `tests/`
- extended the AHK v2 tests to cover migrated feature logic with fake services

Immediate next code target:

- party and character detection (Phase 4): port `party.coffee` / `character.coffee` behavior onto `data/character.ini` + `data/character/*.yaml`
- screenshot sample regression set for scene/state detectors
- Windows smoke test: `src-v2/main.ahk` startup + `tests/run_all.ahk`

### Fix Pass: Capture Chain And Test Entry (2026-09-11)

Findings that invalidated the earlier "bootable" claim (never run on Windows):

- `vendor/Gdip_All.ahk` was an AHK v2-alpha-era lib; its syntax does not load on current v2.
- Pixel sampling mixed window-frame bounds with client-area coordinates.
- A failed capture kept serving the previous frame.
- `Map`/`Object` member access used v1 `obj["key"]` on plain objects in events/hotkeys/timer/test-runner.
- `Hotkey(name, "Off")` treated `"Off"` as a callback name, so disables silently failed.
- Test runner exit code was a failure count and results only went to `OutputDebug`.

Decisions taken in this pass:

- Replaced the vendored lib with `platform/graphics/gdip_backend.ahk`: a minimal `GdipBackend` class using raw `DllCall` (GdiplusStartup, client-area `PrintWindow` with screen `BitBlt` fallback, `GdipBitmapGetPixel`, `GdipDisposeImage`).
- `CaptureService` now takes an injectable backend (DI) so tests can fake GDI+; failed captures dispose the stale bitmap; `GetColor` masks `argb & 0xFFFFFF` instead of subtracting `0xFF000000`.
- All pixel coordinates are now client-area consistent: `WindowService.GetClientBounds()`, `CoordMode Pixel/Mouse Client`, percent resolution against client bounds.
- Tests run on macOS cannot execute AHK; runtime verification stays marked as pending Windows execution.

### Party And Character Pass (2026-09-11)

Ported Phase 4 foundations:

- `platform/storage/yaml_store.ahk` — strict yaml-lite reader for the repo's generated yaml (`key: scalar`, `[list]`, `[[nested]]`, block `- item` lists). Throws on unrecognized lines so format drift is loud, not silent. This keeps `data/**/*.yaml` as the single source of truth with no codegen step.
- `domain/dictionary/dictionary_service.ahk` — localized names from `data/dictionary/*.yaml` (`A_Language = "0804"` selects zh).
- `domain/character/character_service.ahk` — `data/character/index.yaml` + per-character yaml + `data/character.ini` override chain (name → dict-en → dict-zh → weapon → `all`), including legacy `padPair`/`pickFromFile` quirks (`"0"` defaults are falsy in AHK, matching legacy truthiness).
- `domain/party/party_detector.ahk` — `party.coffee` port: member count via the 97–98% white-name strip, per-slot name via character color groups (≥3 colors), current-slot via narrow-area deselect colors, `F12` scan / `!F12` clear / auto-scan when `ready`+`single`, clear on `party` scene, press `1` when current is unknown.
- `ColorService.FindColor` is now an exhaustive pixel search (`GdipBitmapLockBits` scan on the frozen bitmap, `PixelSearch` fallback) matching legacy `Gdip_PixelSearch` semantics; the step-2 grid scan was dropped.
- `CaptureService` gained `Freeze`/`Unfreeze` so party scans sample one frame consistently.
- `HudService` gained persistent slots (`timeoutMs = 0`), `HideRange`, and slots 1–8 cleanup; party members render on slots 3–7.

Not ported:

- `party2.coffee` — its `init` is dead code upstream (`return` as first statement); slot-switch watch/retry skipped deliberately.
- `skill`/`tactic`/`buff` hooks referenced by party (`Skill.reset`, `endEAsType3`, `Buff.update`) — deferred to the combat pass.

### Feature Pass (2026-09-11)

Ported all live upstream features:

- `hotkeys.ahk` rewritten: multi-callback dispatch per key (several features share `f`/`l-button`), `HotIf` scoping so feature hotkeys only fire while the game window is active (legacy used `Suspend` on idle — same effect, plus core hotkeys stay global).
- `input_service.ahk` gained legacy key-spec support: `Press("alt + f:down")`, `IsPressing`, `ClickAt`, `MouseMoveTo`, `MousePosition`, and module-level `NormalizeKeyName`/`KeySpecToHotkeyName`/`KeySpecToSequence` (shared with fakes and unit-tested).
- `SoundService` — beep sequences gated by `use-beep`; per-app mute deferred (ShiftAppVolume is a v1 COM library, needs a separate port decision).
- Features ported 1:1 on semantics: `picker` (fast-pickup/quick-skip/auto-gadget + `shape-forbidden.yaml`), `jump_assist` (quick-tap re-jump + frozen auto-jump), `unhold` (l-button→x while not free/aiming), `menu_assist` (r-button→Esc in menus), `fishing` (F11 toggle + shape/pull/recast loop), `recorder`/`replayer` (`replay/*.txt` format compatible, `@input/@paste/@run/@sleep` marks, stack-based `@run` nesting).
- `window:active` events replace `Client.useActive`/`idle` (recorder/replayer stop on inactive; mute hook).
- `StateDetector.IsGadgetUsable`, `PartyService.IsAiming` ported as on-demand checks.

Deliberately not ported:

- `skill.coffee`, `tactic.coffee`, `party2.coffee` — all dead code upstream (`init` returns immediately). Config keys `use-skill-timer`/`use-tactic` remain for a later opt-in port.
- `controller.coffee` (XInput gamepad), `console.coffee` (debug overlay — our logger covers it), `indicator` (perf overlay), `alice` (voice), `alt+f9` color picker (debug).

### Switch And Dashboard Pass (2026-09-11)

- `party2` ported as `features/party/party_switch.ahk` (gated by `use-skill-timer`, same as upstream). `PartyService` owns switch state via `party:switch` events; `SkillService` listens to `party:switched` for the `type-e: 3` fixup on the vacated slot.
- `$.trigger` verified in `shell-ahk/dist` as handler-only (no physical key) — `on-switch = e` maps to `skill.StartE()`/`EndE()` directly.
- `dashboard` ported as `features/combat/skill_dashboard.ahk` on HUD slots 11-15; `hud.baseId` set to 0 because ToolTip ids only go 1-20.
- party2's upstream "retry" on check timeout was commented out — v2 logs the failure only, matching live upstream behavior.

### Final Audit Pass (2026-09-11)

- Replayer `@run`/`@play` no longer loses the parent queue: `Start` (fresh) → `Stop` clears the stack, `Begin` (shared) keeps it; child completion calls `Finish` (no stack wipe) then `ResumeParent`.
- `state_detector` restored upstream short-circuit: `frozen` suppresses `free`/`ready` (legacy `state.coffee` returns early once frozen).
- Passthrough parity for non-blocking keys: `~F11` fishing toggle, `~F12`/`~!F12` party scan/clear, `~Left/Right/Up/Down` camera (was `*`, which would have swallowed arrow keys from the game).
- `menu_assist` gained the two missing upstream handlers: `space` in `map` scene (click found point or 96%/94%) and `space` in `mini-menu` (click 0xFFCC33 hit or Esc).
- `window_position` gained upstream window-manager bits: `~!Enter` → 50 ms style refresh, `window:active` → `SetStyle(-SIZEBOX,-CAPTION)` + `ProcessSetPriority Normal/Low`.
- `tactic_service` `@e?`/`!@e?`/`@e`/`!@e` and E-use gating are expiry-aware (`<= A_TickCount`), fixing a latent stuck-state bug (upstream only cleared expired values via dashboard).
- `FakeStateService` lives inline in `feature_tests.ahk` (load-time global); fakes got `FindPixel`/`FindColor`/`Is`/`Clear` for interface parity.
- `caps_guard` blocks CapsLock whenever the game is focused (legacy only in normal scene) — a static hotkey cannot conditionally pass through; behavior drift is acceptable.

### Skill And Tactic Pass (2026-09-11)

Ported the two dormant-upstream combat layers behind their existing config gates (`use-skill-timer`, `use-tactic` — both default `0`):

- `domain/skill/skill_service.ahk` — E press/release tracking, all four `type-e` cooldown branches, charge list from `data/misc/character-e-charge.yaml`, 1s-throttled pixel verify (`checkIsEUsed`), `UseE`/`UseQ`/`SwitchQ`. The `impetuous winds` buff modifier is dropped — `Buff` was never populated upstream. `endEAsType3`'s odd `now + seconds` math is preserved verbatim.
- `features/combat/tactic_service.ahk` — the full combo DSL (`a/a~/e/ee/e~/j/q/s/t/tt`, `@e/@e?/@m` + `!` negation, `#` group-skip, `$key`, numeric delays), hold-to-loop semantics (`End` restarts the list when no callback), l-button/x-button-1/x-button-2 triggers reading `onLongPress`/`onSideButton1`/`onSideButton2` from `character.ini`, and stops on `party:switch`/`party:changed`.
- Confirmed from `shell-ahk/dist`: `$.on` hotkeys are `~`-passthrough unless `preventDefaultKey` — matches our `~`-based monitoring + blocking control keys.
- `StateDetector.CheckIsReady` regained the legacy short-circuit (`ready` is forced true when not-single or `party.size <= 1`) via an injected `readyGate` — keeps the domain layer free of a state→party dependency.
- `state_rules`/`yaml` numeric parsing now uses `Integer()`/`Float()` — `+ 0` does not reliably convert `0x` strings in v2.
- Tray icon toggles `on.ico`/`off.ico` on `window:active` like legacy `Client.setIcon`.
