# Murgle

<img src="https://raw.githubusercontent.com/Jordinarily/murgle/main/assets/branding/murgle-social-preview.png" alt="Murgle logo" width="128" height="128">

Lightweight, native-first quality-of-life improvements for WoW Forever.

[GitHub releases](https://github.com/Jordinarily/murgle/releases/latest) · [CurseForge](https://www.curseforge.com/wow/addons/murgle) · [WowUp Hub](https://wowup.io/addons/2797949)

Murgle is for players who like Blizzard's UI, but want it cleaner, less intrusive and a little smarter.

It removes unnecessary clutter, automates repetitive interactions and exposes useful native functionality without replacing the game's interface with a large addon framework.

> Blizzard, just cleaner.

Open **Settings → AddOns → Murgle**, or type `/murgle`.

Options use Blizzard's standard controls baked directly into native settings across seven focused sections:
**Murgle (General)**, **Combat & Frames**, **Map & Quests**, **Items & Services**, **Chat & Tooltips**, **Errors & Sound**, and **Graphics**.
Saved choices are preserved. Blizzard's Defaults action resets settings in the selected category.

---

## Lightweight by design

Performance is a core part of Murgle's design rather than an afterthought.

The in-game profiler reported 0% average CPU and approximately 459 KB memory
during testing. These are reported measurements, not a claim of zero CPU cost.

Murgle has:

- No external runtime libraries
- No Ace3 or LibStub
- No permanent polling loops
- Native settings controls instantiated by Blizzard when displayed

Murgle prefers Blizzard's own APIs, CVars and UI elements wherever possible.

Its general approach is:

Native Blizzard functionality → one-time change → event → narrow hook

Continuous background processing and replacement systems are deliberately avoided.

> Performance figures were measured during in-game testing and may vary depending on enabled features and client state.

![Murgle in-game performance profiler](https://raw.githubusercontent.com/Jordinarily/murgle/main/assets/screenshots/02-performance-profiler.png)

---

## Highlights

### Clean up Blizzard's interface

Remove the parts of the default UI you don't need while keeping Blizzard's underlying interface intact.

- Hide micro menu (persists across reloads, zone changes, cinematics, and UI updates)
- Hide bag bar (persists across reloads, zone changes, cinematics, and UI updates)
- Hide XP bar
- Hide talking head
- Hide boss banner
- Hide large zone text
- Instant quest text, disable tutorials, max nameplate distance
- Max camera zoom and adjustable camera zoom speed slider
- Hide objective tracker headers
- Control objective tracker visibility
- Show the buff collapse arrow only on hover
- Auto-release in battlegrounds (when no Soulstone is available)

---

### Combat & Frames

Keep combat clean, responsive, and uncluttered.

#### Spell Queue Window

Adjust WoW's native Spell Queue Window directly from Murgle.

- Adjustable 0–400 ms slider
- Blizzard default clearly marked at 400 ms
- On-demand latency-based auto-detection button
- Built-in help explaining how to tune the value
- No continuous latency monitoring

#### Blizzard Unit Frames & Action Bars

Murgle cleans up Blizzard's existing secure unit frames and action bars without replacing them:

- **Hide player name:** Suppresses the player name text above the player frame.
- **Hide player frame:** Cleanly hides the player frame (with combat deferral).
- **Hide portrait damage:** Suppresses floating damage and healing numbers on player and pet portraits.
- **Hide player rest & combat icons:** Hides resting and combat corner icons and glows on the player frame.
- **Hide macro names & hotkey text:** One-time static cleanup across Blizzard action bar buttons on login and toggle.

---

### Map & Quests

#### Clean Square Minimap

- **Clean square minimap:** Single toggle bundling the square minimap shape, clean edges, and removal of decorative borders, day/night wheel, zone text, calendar, addon compartment, and zoom buttons.
- **Hide clock:** Independent toggle to show or hide the minimap clock.
- **Hide tracking:** Independent toggle to show or hide the tracking button.

#### Quests & Interactables

- **Loot & quest sparkles:** Re-enables Blizzard's classic sparkle effect across herbs, mining nodes, quest objects, corpses, and interactables (`Outline = 3` with outline shading off, since WoW only renders classic sparkles when outlines are disabled).
- **Objective tracker headers:** Toggle to hide or show tracker headers.
- **Objective tracker visibility:** Always show, hide in combat, or only show out of combat.
- **Show reward values:** Marks quest reward items with their vendor value to pick the most profitable reward.
- **Auto-select single gossip:** Automatically selects the sole gossip option when an NPC or object has zero active or available quests (enabled by default; Shift/combat bypass).
- **Auto-accept & auto-turn-in:** Conservative quest automation for routine quests without reward choices or costs; bypassed in combat or when holding Shift.

---

### Items & Services

Small native conveniences for inventory, merchants, and services.

- **Fast Loot:** Instant, sequential looting following native Auto Loot rules and modifiers.
- **Ammo count:** Displays equipped ammunition totals above the backpack button.
- **Auto repair & Guild repair:** Automatically repairs gear at capable merchants with optional guild bank funding.
- **Sell junk:** Sells eligible poor-quality items on merchant visit.
- **Bulk buy:** Shift-click merchant items to purchase across stacks.
- **Train all:** Train all available spells at class trainers with a single click.
- **Skip service gossip:** Opens flight maps and services directly when only one option exists.

---

### Chat & Tooltips

#### Chat Frame

- **Clean chat frame:** Hides the chat menu, channel buttons, residual chat button frame, Quick Join button, and voice buttons into a clean, minimal chat window.
- **Hide combat log:** Suppresses the Combat Log tab.
- **Chat tabs:** Configure tab visibility behavior (Show, Fade, or Hide).

#### Tooltips

- **Anchor to cursor:** Anchors tooltips to the mouse cursor (left, right, or centered).

---

### Errors & Sound

#### Error Messages

- Filter repetitive error spam (Hide All vs. Important only).

#### Selective Sound Muting

- Mute specific repetitive sound groups (Spell fizzles, Error speech, Train emotes, Mechanical footsteps, Wand shoot, Bow pullback, Gun shots, Mounts, Zeppelins, Clock chimes, etc.) without muting the whole game.

---

### World Refresh Handling

Handles WoW Forever's World Refresh warning prompts safely:

- **Just hide:** Hides the automatic warning prompt without cancelling the scheduled transfer.
- **Accept & hide:** Accepts the transfer and hides the prompt (not recommended for Hardcore characters).

---

### Graphics

Console-backed visual and performance tuning without background polling:

- **Default / Low / Medium / High sliders:** Grass & ground clutter, View & draw distance, Small object detail, Water reflections, Weather density, Shadows & lighting, and Particles & physics.
- **Toggles:** Image sharpening (`ResampleAlwaysSharpen`), Disable screen glow (`ffxGlow`), Remove drunk visual effects (`ffxNether` + `ffxGlow`), Fast loading screens (`worldPreloadNonCritical`), Low frame latency (`gxMaxFrameLatency`), Hide floating combat damage/healing, Raid ground & spell clarity, and Show important raid and dispellable debuffs only.
- **Clean restoration:** Setting any slider to **Default**, untoggling an option, or clicking **Reset to default** restores native Blizzard CVar defaults and shows an inline reload notice.

---

## Why Murgle?

Murgle is deliberately not a complete UI replacement.

It's designed for players who:

- like Blizzard's default UI
- want less visual clutter
- want useful automation without losing control
- don't want ten separate addons for ten small fixes
- care about addon CPU and memory usage
- prefer native game functionality over replacement systems

If you're looking for hundreds of appearance controls or a complete UI framework, Murgle probably isn't trying to be that.

If you want Blizzard, just cleaner, that's the point.

---

Murgle in normal gameplay — Blizzard's UI, with less clutter.

![Murgle during normal gameplay](https://raw.githubusercontent.com/Jordinarily/murgle/main/assets/screenshots/05-murgle-gameplay.png)

## Installation

### GitHub

Download the packaged Murgle ZIP from:

[Latest GitHub Release](https://github.com/Jordinarily/murgle/releases/latest)

Use the release attachment rather than GitHub's automatically generated source-code archives.

Extract it so the addon is located at:

```text
World of Warcraft/_classic_beta_/Interface/AddOns/Murgle
```

The manifest should be at `Murgle/Murgle.toc`, without another nested Murgle folder.
Enable Murgle in the addon list, then enter `/murgle`. Use `/reload` after updating.
WoW Forever only; other WoW clients are not supported.

### CurseForge

[View Murgle on CurseForge](https://www.curseforge.com/wow/addons/murgle)

### WowUp

[View Murgle on WowUp Hub](https://wowup.io/addons/2797949)

Use Get Addons → Install from URL with:

`https://github.com/Jordinarily/murgle`

## Commands

- `/murgle` — open or close settings.
- `/murgle v` or `/murgle version` — show the installed version.
- `/murgle r` or `/murgle reset` — reset settings after confirmation.
- `/rl` — reload the UI, if the alias was free when Murgle loaded.

## Important behaviour

- Settings are account-wide. Combat-sensitive changes wait until combat ends.
- Hold Shift to bypass quest automation, World Refresh handling, automatic
  repair and junk selling. These actions also skip combat.
- Talking Head, boss-banner and large zone-text suppression, Fast Loot and World
  Refresh are enabled by default. World Refresh starts in Just hide mode;
  error filtering starts at Important only. Other feature toggles start off.
- Reset Murgle resets all pages after confirmation and sets Spell Queue Window
  to 400 ms. Opening settings or first installation leaves the native queue value alone.
- Auto repair requires enough funds for the full cost. Permitted guild funds can
  cover part of the cost, with personal gold covering the remainder.
- Disabling Clean square minimap restores the native round appearance, ring values,
  and original clock anchor.
- Quest-object sparkles change native graphics preferences. Turn the option off
  before disabling Murgle to restore them. Graphics presets can override the effect;
  toggle it off and on to reapply.
- Footstep and hoof muting includes nearby units. Piccolo muting also silences
  warlock Seduction. Unmute before disabling Murgle. Native file unmuting cannot
  preserve overlapping mutes from other addons.
- Error filtering also suppresses the filtered message's audio.

Use the ? beside a setting for additional details.

## Feedback and feature requests

Found a bug or have a suggestion? Use [GitHub Issues](https://github.com/Jordinarily/murgle/issues).
For bugs, include your Murgle version, what happened and how to reproduce it.

Suggestions that use native Blizzard functionality with little or no idle overhead
fit Murgle's focus best.

See the [changelog](https://github.com/Jordinarily/murgle/blob/main/CHANGELOG.md) for release details.

## Support Murgle

Murgle is free to use and its functionality is never paywalled.

[![Support Murgle on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/jordinarily)

Support is completely optional and does not unlock any features.

## Licence

Copyright (c) 2026 Jordinarily. All rights reserved.

Murgle is proprietary software available for personal, non-commercial use.
See [LICENSE](https://github.com/Jordinarily/murgle/blob/main/LICENSE) for the full terms.