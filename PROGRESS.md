# Murgle Audit & Refactor Progress

## Priority 0 / 1: `taint.log` Audit
- **Uploaded `taint.log`:** Checked `/home/jordinarily/.gemini/antigravity/brain/1095ae7f-11b0-492e-aad6-7de2905e73ab/.user_uploaded/media_1798723402447_42158c15.log` — file is 0 bytes (empty).
- **Placeholder / Check:** Re-verify with a populated `taint.log` in-game (`/console taintLog 2` -> open Options -> Social) if Social/Discord taint persists.
- **Codebase Taint Audit:**
  - `Settings.lua`: Uses native `Settings.RegisterVerticalLayoutCategory`, `RegisterVerticalLayoutSubcategory`, `RegisterProxySetting`, `CreateCheckbox`, `CreateDropdown`, `CreateSlider`, `RegisterAddOnCategory`, `C_SettingsUtil.OpenSettingsPanel`. No direct `SettingsPanel.Container.SettingsList.ScrollBox` manipulation.
  - `Modules/Interface.lua`, `Modules/Frames.lua`, `Modules/Chat.lua`, `Modules/Minimap.lua`, `Modules/Automation.lua`, `Modules/Commerce.lua`, `Modules/LootVendors.lua`, `Modules/Tooltip.lua`: All `hooksecurefunc` calls are post-hooks; combat-protected operations defer via `Murgle.DeferUntilOutOfCombat` (`PLAYER_REGEN_ENABLED`); protected frames are guarded by `IsProtected()`.

## Phase 1: Landing Tab, CVars Tab & Raid Performance Grouping
- [x] Make **About** (`Murgle`) the root landing tab with addon info, version, author, GitHub, CurseForge, and copyable support/donation links (no clickable URL taint).
- [x] Move `General` into a subcategory and move CVar-driven controls into a dedicated **CVars** tab (`Camera & Nameplates`, `World & Rendering`, `Combat Text`, `Raid performance`).
- [x] Fix `Show important raid and dispellable...` truncation (`Important & dispellable raid debuffs`).
- [x] Verify all checks (`stylua --check .`, `luac5.1`, `lua5.1 tests/run.lua`: 266/266 passed) and commit & push Phase 1.

## Phase 2: New Minimalist Toggles, Party/Raid Polish & Docs
- [ ] **Social & Invite Blockers** (duels, pet-battle duels, party invites, friend requests, quest shares) with sensible bypasses.
- [ ] **Chat QoL**: native class colors in chat + minimal `/murgle copy` (or button) opening a selectable copy box (zero `OnUpdate`).
- [ ] **Map Cleanup**: toggle to remove `WorldMapFrame` dark blackout backdrop on open (cleanly reversible).
- [ ] **Easier Item Destroy**: on `DELETE_ITEM_CONFIRM`, auto-fill `DELETE` in the confirmation editbox only.
- [ ] **Party / Raid Frame & Dispel Polish**: optional flat `WHITE8x8` bars, dark backing, subtle borders, clean text, and optional **Highlight dispellable debuffs** on `CompactUnitFrame` (guarded by `IsForbidden()` and `InCombatLockdown()`).
- [ ] Final minimalism pass, update `README.md` & GitHub About description, verify all checks, commit & push Phase 2.
