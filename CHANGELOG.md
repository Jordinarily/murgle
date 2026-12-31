# Changelog

## 1.5.3 — 2026-12-31

- Removed the `hooksecurefunc(SettingsPanel, "DisplayCategory", ...)` hook in `Settings.lua` to avoid touching `SettingsPanel` / `DefaultsButton` directly.

## 1.5.2 — 2026-12-31

- **About Page Canvas Layout (`Settings.lua`):** Switched the **Murgle** root About tab to `Settings.RegisterCanvasLayoutCategory` with proper word-wrapping (`SetWordWrap(true)`) and compact spacing so the entire page fits cleanly on one screen with zero scrolling and zero horizontal clipping.

## 1.5.1 — 2026-12-31

- **About Tab Redesign (`Settings.lua`, `Locale.lua`):** Added native subtitle/version line, friendly intro paragraph, plain-text GitHub/CurseForge links, TOS-safe `Copy` button on Support / Donate only, dedicated **Author & In-Game** section (`Uruk Guy`, `EU - PVP (WoW Forever)`, `UrukGuy#2561`), closing feedback note, and hid `DefaultsButton` on the About page.
- **Category & Feature Streamlining:**
  - Removed retail-only `Block pet battle duels` (`blockPetDuels`).
  - Removed `Copy chat` (`/murgle copy`).
  - Removed the `Graphics` tab (and `disableDrunkEffect` / extra graphics sliders), keeping **Sharpen game image** (`sharpen`) in **CVars → World & Rendering**.
  - Moved **CVars** to the bottom of the category list.
  - Exposed **Open flight maps directly** (`skipServiceGossip`) under **Map & Quests**.

## 1.5.0 — 2026-12-31

- **About & CVars Tabs (`Settings.lua`):** Made **Murgle** the root About landing tab with copyable GitHub, CurseForge, and Support links (`MURGLE_COPY_URL`), moved `General` into its own subcategory, and grouped CVar-driven controls into a dedicated **CVars** tab (`Camera & Nameplates`, `World & Rendering`, `Combat Text`, `Raid performance`).
- **Social & Invite Blockers (`Modules/Social.lua`):** Added `Social` subcategory with toggles to decline duels, pet-battle duels, party invites, Battle.net friend requests, and shared quests (with Shift-key bypass).
- **Chat QoL (`Modules/Chat.lua`):** Added `Class colors in chat` and `Copy chat` (`/murgle copy` and settings button).
- **Map Cleanup (`Modules/Minimap.lua`):** Added `Remove world map blackout` to hide `WorldMapFrame` blackout backdrop on open.
- **Easier Item Destroy (`Modules/LootVendors.lua`):** Added `Auto-fill DELETE on item destroy` (`DELETE_ITEM_CONFIRM` editbox pre-fill).
- **Party/Raid Frame & Dispel Polish (`Modules/Frames.lua`):** Added `Flat party/raid frames` (`WHITE8x8` bars/dark backing) and `Highlight dispellable debuffs` on `CompactUnitFrame`, guarded by `IsForbidden()` and `InCombatLockdown()`.
- **UI Polish:** Shortened `Important & dispellable raid debuffs` to prevent truncation.

## 1.4.9 — 2026-12-21

- Fixed untoggling General CVar options (`maxCameraZoom`, `instantQuestText`, `disableTutorials`, `maxNameplateDistance`) in `Modules/Interface.lua` so native Blizzard defaults are restored even after `/reload`.
- Fixed `/murgle reset` (`Murgle.ResetDB()` in `Core.lua`) to restore active Graphics CVars, `cameraZoomSpeed`, and General CVar toggles even after `/reload`.
- Fixed `Hide bag bar` and `Hide micro menu` in `Modules/Interface.lua` to still capture late-created `KeyRingButton`, bag slots, or `MICRO_BUTTONS` after initial frames are already hidden without overwriting replacement globals.
- Updated `Modules/Frames.lua` to re-hide `HotKey` and `Name` action bar text on `UPDATE_BINDINGS` while active (and unregister when disabled).
- Gutted retired merchant `restock` code (`restockTargets`, `MurgleRestockButton`, confirmation popup, and unused localization/test fixtures) from `Modules/Commerce.lua`, `Defaults.lua`, `Locale.lua`, and `tests/test_commerce.lua`, preserving `bulkBuy`.

## 1.4.8 — 2026-12-21

- Fixed **Auto world refresh** (`acceptAndHide` / `hideOnly`) in `Modules/Automation.lua` so popup acceptance still fires when `ShardTransferImminentFrame` exists without firing `OnEvent`, retries late-loaded toast frames when `HandleShardTransferImminentEvent` triggers, and hides visible toast/minimize frames cleanly.

## 1.4.7 — 2026-12-21

- Fixed **Hide player rest & combat icons** and **Hide portrait damage** to also target modern WoW Forever `PlayerFrameContentMain` / `PlayerFrameContentContextual` regions (`PlayerRestLoop`, `RestIcon`, `AttackIcon`, `StatusTexture`, `HitIndicator`) with a `PLAYER_ENTERING_WORLD` retry.
- Added **Remove drunk visual effects** (`ffxNether = 0` + `ffxGlow = 0`, sharing `ffxGlow` cleanly with **Disable screen glow**).
- Renamed latency preset button text to **Auto Suggest MS** and raid debuff toggle to **Show important raid and dispellable debuffs only** (with clear notes on Blizzard boss-aura flags).
- Removed direct `SettingsPanel.Container.SettingsList.ScrollBox` manipulation and adopted `C_SettingsUtil.OpenSettingsPanel` when available to reduce Settings panel taint.

## 1.4.6 — 2026-12-14

- **Auto-select single gossip:** Added default-on toggle under `Map & Quests -> Quests` supporting `C_GossipInfo` and legacy gossip APIs when 0 active/available quests and 1 gossip option exist (with Shift and combat bypass).
- **Persistent Micro Menu & Bag Bar hiding:** Enforced hidden state across `Show`/`OnShow`, `UpdateMicroButtons`, `MainMenuBar_UpdateKeyRing`, `ActionBarController_UpdateAll`, `PLAYER_ENTERING_WORLD`, `UPDATE_BINDINGS`, `BAG_UPDATE_DELAYED`, `ZONE_CHANGED_NEW_AREA`, and `CINEMATIC_STOP` without mutating secure anchors.
- **Graphics & Raid Clarity CVars:** Added `Hide floating combat damage`, `Hide floating combat healing`, `Raid ground & spell clarity`, and `Raid dispellable debuffs only` toggles under `Graphics` with native CVar default restoration on untoggle.
- **Combat & Frames additions:** Re-added zero-anchor `Hide portrait damage` and `Hide player rest & combat icons` toggles under `Unit Frames`, plus static `Action Bars` toggles (`Hide macro names`, `Hide hotkey text`).
- **Settings UI Polish:** Standardized labels to Sentence case, deduplicated child/stepper labels (`Action`, `Anchor position`, `Queue window`, `Latency preset`, `Filter level`), shortened `Auto-release in battlegrounds`, disabled/grayed out child controls when parent toggles are off, and removed the redundant `Graphics` sub-header.

## 1.4.5 — 2026-12-06

- Fixed **Loot and quest sparkles** so classic sparkle particles actually render (`Outline = 3` + `outlineModeShowLootEffectWhenDisabled = 1` with outline shading disabled, since WoW only renders classic sparkles when outlines are off).
- Gutted retired legacy modules and dead code paths (`Modules/SpellRanks.lua`, `Modules/MarkedJunk.lua`, retired `ApplyXP`/`ApplyStatusBar1` in `Modules/Interface.lua`, and retired loot confirmation hooks in `Modules/Interactions.lua`).

## 1.4.4 — 2026-12-06

- Pruned 98 unused localization strings from `Locale.lua`.
- Synced `CHANGELOG.md` and release packaging with `main`.

## 1.4.3 — 2026-12-01

- Removed **Move bag window** (`Modules/Bags.lua`) to eliminate `UseContainerItem` / `ADDON_ACTION_BLOCKED` taint when right-clicking usable bag items.
- Fixed minimap clock anchor persistence across `/reload` when **Clean square minimap** is enabled.
- Moved graphics CVar options into their own **Graphics** subcategory with `Default / Low / Medium / High` sliders, updated hover descriptions, automatic CVar default restoration on untoggle/reset, and an inline reload notice.
- Renamed the root settings category to **Murgle (General)** and added a **Camera zoom speed** slider.
- Fixed **Auto-release spirit in Battlegrounds** toggling dynamically in Settings without requiring a reload.
- Removed leftover `hideInCombat` tooltip-hooking code from `Modules/Tooltip.lua` and updated `README.md`.

## 1.4.2 — 2026-11-30

- Clean chat frame now hides `ChatFrame1ButtonFrame`.
- Added pure-CVar toggles (`maxCameraZoom`, `instantQuestText`, `disableTutorials`, `maxNameplateDistance`) and **Auto-release spirit in Battlegrounds**.
- Consolidated deferred visibility boilerplate in `Modules/Interface.lua`.

## 1.4.1 — 2026-11-30

- Renamed **Hide Status Bar 1** to **Hide XP bar** and removed **Compact frames**.
- Expanded **Loot and quest sparkles** to enable native object outlines and sparkles across all interactables.
- Added verified sound mutes for wand shoot, bow pullback, and gun shots, and renamed **Error messages** `All` option to **Hide All**.

## 1.4.0 — 2026-11-23

- Streamlined options into 5 focused subcategories under Blizzard Settings.
- Unit frames condensed to Hide player name, Hide player frame, and unified Compact frames.
- Minimap streamlined with Clean square minimap toggle bundling decorative frame suppression.
- Added classic loot and quest sparkles toggle for interactable nodes and corpses.
- Fixed voice button visibility hooks causing taint in Keybindings and Audio settings.
- Scrapped action paging and retired disenchanting, nameplates, and obsolete options.

## 1.3.8 — 2026-11-08

- Moved Murgle options into Blizzard Settings > AddOns with native controls and preserved saved choices.
- Spell Queue Window now displays its current value in milliseconds.
- Removed vendor-marking and restock controls, the click-casting shortcut, bulk sound buttons and spell-ID tooltips.
- Removed automatic quest-starter item use; containers and quest starters use the native manual item-use path. The intermittent inventory/Settings blocked-action report remains under investigation.

## 1.3.7 — 2026-11-08

- Removed automatic container opening after blocked-action reports. Containers use Blizzard's normal manual opening; old saved container settings are inert.

## 1.3.6 — 2026-11-08

- Expanded Automatically open containers to all carried items Blizzard identifies as loot containers, replacing the clam-only restriction. Existing toggle choices and combat/interaction safeguards remain; unlocking and confirmations stay manual.

## 1.3.5 — 2026-11-07

- Restored action paging to the v1.3.3 behavior after fixing the v1.3.4 secure-snippet regression; manual pages 2-6 suspend modifier paging until page 1 is selected.
- Removed the Native setup page and its camera, dispel and panel tools.
- Added separate default-off Items options for opening four known clam types and using newly acquired direct quest-starting items. Quest acceptance stays manual; combat, casting and native item interactions pause use.

## 1.3.4 — 2026-11-07

- Held action-paging modifiers now override manually selected pages; releasing restores the selected native page. Paging can resume after a temporary attribute conflict clears, while preserving foreign overrides and native special bars.
- Removed automatic enchant-replacement confirmation so enchants and armor kits retain Blizzard's normal confirmation dialog. Old saved flags no longer activate it.
- Added a Native setup page with on-demand wheel-binding diagnosis and an explicit camera-wheel repair for minimap or unbound assignments, preserving custom bindings and active overrides.
- Added explicit native dispel-indicator setup and shortcuts to Blizzard party/raid settings, Edit Mode, click casting and camera bindings. Existing debuffs remain visible; spell bindings stay manual.
- Added an independent, default-off spell ID option for the main Blizzard spell tooltip using native tooltip callbacks.
- Corrected portable README image and document URLs and added the WowUp Hub link.

## 1.3.3 — 2026-11-06

- Fixed the action-paging checkbox reading an obsolete saved setting, preventing reliable enable and disable behavior.

## 1.3.2 — 2026-11-06

- Restored default-off modifier paging with page 1 as its starting page and synchronized displayed page numbers. Hold Shift for page 2 by default; releasing returns to page 1.
- Manual page selection suspends modifier paging until page 1 is selected again. Native bonus/vehicle bars retain their behavior; forms without a bonus bar can use modifier paging.

## 1.3.1 — 2026-11-06

- Removed the broken graphics settings page and modifier action-bar paging. These features remain unavailable pending fixes.

## 1.3.0 — 2026-11-06

- Added opt-in hold-to-page controls for Blizzard main action buttons, with configurable Shift/Ctrl/Alt pages and reversible temporary modified key bindings.
- Native stance, form, bonus, vehicle, override and other special action bars retain their normal paging.

## 1.2.0 — 2026-11-06

- Added explicit HDR and world-effect controls using native graphics preferences, including ground-effect density and distance.
- Added access to native quest-level labels, equipped-ammunition counts and item ID/vendor-value tooltip details.
- Added manual marking of eligible non-equipment vendor items and reviewed sales at an open merchant; existing automatic grey-junk sales are unchanged.

## 1.1.1 — 2026-11-06

- Replaced bag-hover and Edit Mode hooks with removable native callbacks, preserving combat safeguards and native opacity restoration.

## 1.1.0 — 2026-11-05

- Added an opt-in Convenience page for native bag disenchanting, class Train All, bulk buying and cost-reviewed restock targets.
- Added selected loot and enchant confirmations, direct flight-map opening, spell-rank warnings and highest-value quest reward markers.
- Added a shortcut to Blizzard click-casting settings; new options start disabled and preserve native combat and confirmation boundaries.

## 1.0.5 — 2026-11-05

- Fixed the combined bag drag control to cover the native title and receive mouse input above its frame layers.

## 1.0.4 — 2026-11-05

- Added optional dragging and saved positioning for the combined bag window, with a reset to Blizzard placement.
- Shortened the quest-header setting label to prevent overlap.

## 1.0.3 — 2026-10-26

- Added Wago distribution support for tagged releases.

## 1.0.2 — 2026-10-14

- Added optional action-bar fading during combat, with 0%, 25%, 50% and 75% opacity.
- Bars return to their normal opacity outside combat and in Edit Mode. Keybinds and mouse clicks remain active at 0%.

## 1.0.1 — 2026-10-14

- Updated project branding, distribution links and optional support information.
- Added CurseForge project metadata for addon managers.
- Gameplay features are unchanged from 1.0.0.

## 1.0.0 — 2026-10-12

WoW Forever only.

### Features

- Account-wide settings, draggable window, page-specific bulk controls and
  confirmed reset. `/murgle`, version/reset subcommands and `/rl` when available.
- Optional hiding of Micro Menu, bag bar, XP bar, macro names and totem timers;
  buff-arrow hover; Talking Head, boss-banner and zone-text suppression.
- Objective Tracker header cleanup, font sizes and Always / Out of Combat / Hidden
  visibility. Optional blocking of new help tips and standard loot-reward toasts.
- Square minimap with a thin border and native ring cleanup; independent controls
  for the rim, day/night artwork, header, zone text, clock and minimap buttons.
- Compact player, target and target-of-target artwork; independent player-name
  and enemy-faction controls; native nameplate modes.
- Chat utility/voice button and Combat Log hiding, with Hide / Fade / Default
  choices for regular and custom chat tabs.
- Tooltip cursor placement and combat hiding for unit, object and corpse tooltips.
- Native quest-object sparkles and automatic watching of recognized reputation gains.
- Optional quest acceptance and turn-in without reward choices or money costs.
  World Refresh Just hide / Accept & hide modes with Shift/combat bypass.
- Native Spell Queue Window slider and an on-demand latency-based suggestion.
- Fast Loot respecting native Auto Loot; optional affordable repair, guild-fund
  preference and unlocked poor-quality item selling on merchant opening.
- All / Important only error modes and 13 sound mute controls, with
  Mute all listed / Unmute all listed buttons.

### Recent changes

- Cursor positions, World Refresh modes and guild repair preferences appear below
  their parent option only when enabled, preserving saved choices while hidden.
- Removed ineffective tooltip spacing reduction and the duplicate minimap
  coordinates option. The current native coordinates preference is preserved.
- Hide minimap rim appears only outside square mode. Help marks sit beside captions.
- Removed unsupported class-colour and independent quest-area-circle controls.
  Compact frames retain native bar shapes and target curvature.
- Updated player level/resting-state restoration and target faction/leader artwork
  handling; added independent compact target-of-target frames.
