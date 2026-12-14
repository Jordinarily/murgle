# Murgle Refactor & Polish Progress

## Codebase Audit Summary
- **Conventions:** Private `local _, Murgle = ...` namespace, `Murgle.DEFAULTS` + `Murgle.ApplyDefaults(db)` in `Defaults.lua`, native Blizzard `Settings` proxies/controls in `Settings.lua`, `Murgle.DeferUntilOutOfCombat(key, fn)` in `Core.lua`, zero external libraries, zero `OnUpdate`/polling loops, and zero secure-anchor mutations.
- **Phase 1 Audit Findings:**
  - `Modules/Interactions.lua` currently only implements `skipServiceGossip` (restricted to `TaxiGossipIcon` `132057` under `Items & Services`). There is no general **Auto-select single gossip** toggle under `Map & Quests -> Quests`.
  - `Modules/Interface.lua` hides `MicroMenu` and `BagsBar` once at startup and once on `PLAYER_ENTERING_WORLD`, without `Show`/`OnShow` hooks, `UpdateMicroButtons` / `MainMenuBar_UpdateKeyRing` / `ActionBarController_UpdateAll` hooks, Classic-era `MicroButtonAndBagsBar` / `MICRO_BUTTONS` / `MainMenuBarBackpackButton` / `CharacterBag0Slot..3Slot` / `KeyRingButton` coverage, or persistent `PLAYER_ENTERING_WORLD` / `UPDATE_BINDINGS` / `BAG_UPDATE_DELAYED` re-enforcement.
- **Phase 2 Audit Findings:**
  - `Graphics` tab lacks `floatingCombatTextCombatDamage` and `floatingCombatTextCombatHealing` CVar toggles.
  - `Modules/Frames.lua` lacks portrait hit indicators (`PlayerHitIndicator`, `PetHitIndicator`) and player resting/combat corner icon/glow hides (`PlayerRestIcon`, `PlayerRestGlow`, `PlayerAttackIcon`, `PlayerAttackGlow`).
  - `Combat & Frames` lacks an `Action Bars` section for static one-time `Name` and `HotKey` hiding on `ActionButton1..12` and `MultiBar*Button1..12`.
  - `Settings.lua` and `Locale.lua` need Sentence-case standardization, deduplicated child/stepper labels (`Action`, `Anchor position`, `Queue window`, `Latency preset`, `Filter level`), removal of the redundant `Graphics` sub-header, shortened `Auto-release in battlegrounds`, and clean parent-disabled gating on indented child controls.

---

## Phase 1: Single-Option Gossip Auto-Select + Bag/Micro Bar Persistence Fix
- [x] **1.1** Added `autoSingleGossip = true` under `Map & Quests -> Quests` (`Defaults.lua`, `Locale.lua`, `Settings.lua`, `Modules/Interactions.lua`), supporting both `C_GossipInfo` and legacy `GetNumGossipOptions` / `SelectGossipOption` with `0` active/available quests, strictly `1` gossip option, Shift-bypass, and combat-lockdown safety.
- [x] **1.2** Fixed `Hide bag bar` and `Hide micro menu` persistence in `Modules/Interface.lua` across `Show`/`OnShow`, `UpdateMicroButtons`, `MainMenuBar_UpdateKeyRing`, `ActionBarController_UpdateAll`, `PLAYER_ENTERING_WORLD`, `UPDATE_BINDINGS`, `BAG_UPDATE_DELAYED`, `ZONE_CHANGED_NEW_AREA`, and `CINEMATIC_STOP`, covering Forever and Classic-era frames taint-free and restoring cleanly on disable.
- [x] **1.3** Consolidated shared bar-visibility and gossip helpers with lazy, disabled-inert event registration.
- [x] **1.4** Verified `stylua --check .`, `luac5.1 -p`, and `lua5.1 tests/run.lua` (263 passed, 0 failed); committed and pushed Phase 1.

---

## Phase 2: FCT CVars, Conditional Re-Adds, UI Polish, Repo Cleanup & GitHub Description
- [ ] **2.1** Add `floatingCombatTextCombatDamage` and `floatingCombatTextCombatHealing` CVar toggles in `Graphics`.
- [ ] **2.2** Add zero-anchor `Show`/`SetAlpha(0)` hides for `PlayerHitIndicator` / `PetHitIndicator` and `PlayerRestIcon` / `PlayerRestGlow` / `PlayerAttackIcon` / `PlayerAttackGlow` under `Combat & Frames -> Unit Frames`.
- [ ] **2.3** Add one-time `PLAYER_LOGIN` / on-toggle action bar `Name` and `HotKey` hides under `Combat & Frames -> Action Bars`.
- [ ] **2.4** Polish `Settings.lua` & `Locale.lua` labels, Sentence case, parent-disabled indented child controls, and remove redundant `Graphics` sub-header.
- [ ] **2.5** Codebase-wide redundancy/dead-code cleanup, `README.md` + `CHANGELOG.md` + GitHub About description update, run all checks, commit, and push Phase 2.
