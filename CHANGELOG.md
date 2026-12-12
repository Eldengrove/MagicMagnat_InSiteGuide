# Changelog

All notable changes to **Magic Magnat In-Site Guide** are documented here.

---

## [1.5.15] - 2026-12-12

### Fixed
- **Blizzard Tracker Conflict Popup Lua Error ([#2](https://github.com/Eldengrove/MagicMagnat_InSiteGuide/issues/2)):**
  - Fixed a Lua error (`bad argument #3 to 'SetFormattedText'`) when clicking `Hide Blizz tracker` while another addon such as **Questie** was managing the quest tracker.
  - The conflict warning popup and the hover tooltip now correctly display the name of the managing addon and its full description.
  - Added a safe fallback message so the conflict notice can never receive an empty value again.
  - Huge thanks to **[@Syntax555](https://github.com/Syntax555)** for the excellent, detailed bug report and for pinpointing the exact root cause.

---

## [1.5.14] - 2026-12-10

### Added
- **Optional Blizzard Quest Tracker Toggle (`Hide Blizz tracker`):**
  - Independently hide or restore Blizzard's right-side quest tracker in one click directly from `/mg`, with full combat-lockdown safety (uses smooth alpha fading during combat and cleanly restores when combat ends).
  - 100% standalone and optional — zero modifications to Polestar core files, and completely hands-off while disabled.
- **Smart Addon Conflict Guard:**
  - Automatically detects if **Polestar** (*Hide the game's quest tracker*), **Questie**, **Kaliel's Tracker**, **MonkeyQuest**, **Sorha Quest Log**, or **Butter Quest Tracker** is already managing Blizzard's tracker.
  - Yields control automatically so addons never fight over the tracker frame, signaling the active manager with a subtle amber LED + descriptive tooltip and a polite confirmation notice if clicked.

### Improved
- **Redesigned 3-Section `/mg` Control Deck:**
  - Reorganized the control panel into three clean, compact, symmetrical sections:
    1. **Quest Filters:** Unified recessed segmented difficulty bar (`Green + Yellow` | `+ Orange (+4)` | `All (+Grey)`) paired with the 3 guide filter toggles (`Opt / Elites`, `My-level mobs`, `Auto-open zone`).
    2. **Navigation & HUD:** Balanced 2×2 grid (`3D Navigation` / `Auto-aim 'Here'` and `Hide Polestar arrow` / `Hide Blizz tracker`) right above the live **Here radius** slider.
    3. **Action Bar:** Primary `Open current zone guide` button cleanly separated from the isolated red `Abandon zone` button.
  - Every new segmented bar, divider, LED dot, and amber conflict indicator automatically syncs with your active Polestar theme and font.

---

## [1.5.13] - 2026-12-09

### Added
- **Live Polestar Theme & Font Auto-Sync:**
  - Magic Magnat now automatically mirrors your active Polestar skin, colors, and font in real time (Hearth, Polestar, Halo, Classic, Forever, Class Color, Custom Accent, and EllesmereUI) — switching themes in Polestar updates `/mg` instantly with no `/reload` required.
- **Live "While You're Here" Radius Slider (`60–500 yd`):**
  - Added a sleek, modern rounded slider right inside `/mg` to live-adjust how close Polestar detects nearby turn-ins, repair NPCs, and objectives without needing `/reload`.
  - Features a highlighted **Recommended (`240–340 yd`)** town zone directly on the slider track plus dynamic labels (*Short*, *Default*, *Recommended*, *Wide*).

### Improved
- **Combat Safety:** 3D Navigation and radius adjustments now wait safely until combat ends if toggled mid-fight, preventing any combat action-blocked warnings.

---

## [1.5.12] - 2026-12-08

### Fixed
- **Pre-Farm Mob Identifier Accuracy:**
  - Fixed an issue where mobs could display a `[Magic Magnat — Pre-farm]` tooltip for quest-locked items belonging to upcoming quests you have not accepted yet (which cannot drop before accepting the quest).
  - The Pre-Farm Mob Identifier now strictly highlights only true pre-farmable drops that can actually be looted before accepting their quest.

---

## [1.5.11] - 2026-12-08

### Fixed
- **Solo Quests With Nearby Patrolling Elites (e.g. *Foreman's Plight* in Riverglades):**
  - Fixed an issue where normal solo quests that only had an *"elite nearby"* warning on a collect/kill step could have their objective hidden while `Opt / Elites` was OFF, sending you to turn in the quest before collecting its item.
  - Quest filtering is now 100% consistent across all steps of a quest (accept, objectives, and turn-in), and manually accepting any hidden optional/elite quest in your current zone immediately adopts all of its steps into your live guide.

---

## [1.5.10] - 2026-12-08

### Fixed
- **Dungeon & Instance Tooltip Errors (Hotfix):**
  - Fixed an issue where hovering over mobs or party members inside dungeons and instances (such as Scarlet Monastery) could trigger repeated errors.
  - Outdoor pre-farm mob tooltips and nameplate highlights now automatically pause while inside dungeons, raids, and instances for smooth, error-free group play.

---

## [1.5.9] - 2026-12-08

### Improved
- **Safer `/mg` Control Deck Layout:**
  - Moved the **Abandon zone** button into its own isolated bottom-right slot with a distinct subtle red warning style so it is never clicked by accident.
  - Grouped **3D Navigation** and **Hide arrow** cleanly side-by-side next to **Open current guide**, with **My-level mobs** cleanly aligned on the bottom-left.

---

## [1.5.8] - 2026-12-08

### Added
- **Smart Auction House Preview in `/mg` Map Tooltips:**
  - Hovering over any zone card in the `/mg` Map Radar (or the current zone footer) now shows a **Suggested AH buys (your quests)** section whenever that zone has tradeable quest items worth grabbing before you fly out (such as crafted items, gathering materials you can't gather, or long drops).
  - **100% filter-aware:** Only checks quests actually planned for you right now under your active filters (level range, mode, `Opt / Elites` toggle, prerequisites, and uncompleted quests) — it will never tell you to buy items for quests you have hidden or already finished.
  - Automatically subtracts items you already own in your bags and bank, excludes vendor-sold items, and stays hidden on Self-Found characters.

---

## [1.5.7] - 2026-12-08

### Fixed
- **Minimap Button Compatibility (Square, Resized & Custom Minimaps):**
  - The Magic Magnat minimap button now automatically adapts to square, round, corner-shaped, and resized minimaps instead of overlapping inside square minimaps.
  - Full compatibility with popular minimap addons and button collectors (such as ElvUI, SexyMap, HidingBar, and Minimap Button Bag).
  - Left-Click, Right-Click, hover tooltip, dragging around the minimap border, and `/mg minimap` toggle all continue to work seamlessly.

---

## [1.5.6] - 2026-12-08

### Fixed
- **Group & Elite Quest Filtering on WoW Forever Zones (`Opt / Elites` toggle):**
  - Newer WoW Forever zone guides in Polestar (such as *Riverglades* — e.g. `Snargl's Snout`) mark group/elite quests using `step.when = { { k = "group" } }` and `goal.group = { kind = "elite" }` rather than `goal.optional`.
  - Magic Magnat now detects all three flags (`goal.optional`, `step.when` with `k = "group"`/`"elite"`, and `goal.group`) in both the Map Radar quest counts and live filtered guide steps.
  - When **`Opt / Elites`** is OFF, group/elite quests are now strictly hidden across all zones (unless you have already manually accepted them in your Quest Log); toggling **`Opt / Elites`** ON immediately restores them live.

---

## [1.5.5] - 2026-12-08

### Added
- **Pre-Farm Mob Identifier (Mouseover Tooltip + Optional Plater Highlight):**
  - Automatically reads upcoming & *"While you're here"* `collect` pre-farm steps from Polestar and indexes every dropping mob by **exact numeric NPC ID** via `Polestar.QuestDB.GetItemDroppers` (read-only, zero Polestar edits).
  - Works across **all client languages** (automatic Spanish/English UI text: `[Magic Magnat — Pre-farmeo]` / `[Magic Magnat — Pre-farm]`), even on new WoW Forever zones where Polestar displays English mob names on non-English clients.
  - Displays item drop name, live bag+bank progress `(have/need)`, and drop chance `%` right in the mob's mouseover `GameTooltip`, and optionally highlights those pre-farm mobs in gold on Plater until the required count is reached.

---

## [1.5.4] - 2026-12-07

### Added
- **Pre-Farm Step Warnings (`[Pre-farm]` / `[Pre-farmeo]`):** Whenever a `collect` step asks you to loot quest items for a quest you haven't accepted yet (or whose turn-in happens in a later level block), Magic Magnat automatically annotates the step so you know to keep those items in your bags instead of wondering where the quest went.
- **Smart End-of-Zone Summary (`Zone Completed` / `Mapa completado`):** Before you leave a finished zone, the final banner now automatically lists:
  - Any **completed active quests** from that zone still ready to turn in (highlighted in green).
  - Any **pre-farmed quest items** collected in that zone so you don't accidentally sell or destroy them (highlighted in gold).

---

## [1.5.3] - 2026-12-07

### Added
- **Independent `Hide arrow` (`Ocultar flecha`) Toggle in `/mg`:** Decoupled Polestar's arrow visibility from `3D Navigation` so you can freely choose between Polestar's arrow only, Blizzard's 3D pin only, or **both together**.

### Fixed
- **3D Navigation Pin Visibility & Flicker Fix (`WoW Forever 16001`):**
  - Switched CVar activation to `C_CVar.SetCVar` + `ConsoleExec` for full compatibility with `16001`.
  - Syncs directly via Blizzard's native `UserWaypoint` (`C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint`), preventing Classic quest POI overrides from clearing the 3D diamond after half a second.
  - Added a taint-free `SuperTrackedFrame` alpha guard (`UpdateAlpha` / `SetAlpha`) so the 3D diamond stays rock-solid at full opacity without fading out or flickering while moving.

---

## [1.5.2] - 2026-12-07

### Added
- **Native 3D Navigation (`3D Navigation` / `Navegacion 3D` toggle in `/mg`):**
  - Enables Blizzard's built-in Retail 3D navigation (`showInGameNavigation 1`) and automatically keeps it synced to your active guide step — zero manual clicking or pin placement needed.
  - Uses `C_SuperTrack.SetSuperTrackedQuestID` when the active step's quest has a native Blizzard 3D POI (elevation, caves, and moving targets), and automatically places a native `UserWaypoint` (`C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint`) at Polestar's exact coordinates for accept/vendor/non-POI steps.
  - Automatically hides Polestar's 2D arrow (`PolestarNavArrow`) while 3D Navigation is enabled, and restores it immediately when toggled back off (100% inside Magic Magnat, zero edits to Polestar).

---

## [1.5.1] - 2026-12-06

### Added
- **World Map Click-to-Focus (Exact Spawn Zone Targeting):** Left-clicking any Polestar quest marker (`!`, `?`, objective icon, or shaded mob area) on the World Map (`M`) while running a Magic Magnat guide jumps your active guide, route line, and Polestar's 3D arrow straight to that quest — including smart multi-zone targeting when a quest has multiple spawn areas. Built 100% on Polestar's taint-free `Polestar.Pins.OnWorldClick` hook (zero core edits, zero interference with Free Mode).
- **My-Level Mobs Only Filter (`My-level mobs` toggle in `/mg`):** Enabled by default (saved in `MagicMagnatDB.safeMobs`). Automatically filters out higher-level or unsafe alternative spawn zones on multi-spot quests so the arrow and *"While you're here"* always send you to mobs around your current level, and automatically unlocks higher-level spots as you level up.

### Changed
- **Map Radar Card Click Behavior:** Clicking a zone card row no longer opens the guide accidentally — only the dedicated `Open` button opens that zone's guide (rich hover tooltips remain active across the entire row).

---

## [1.5.0] - 2026-12-03

### Changed
- **Live `Polestar_Guides` Runtime Sync (98% Smaller Footprint):**
  - Removed the bundled static quest copies (`Data\RawAlliance.lua` and `Data\RawHorde.lua`, ~4.5 MB).
  - Magic Magnat now reads your installed `Polestar_Guides` live at runtime via Polestar's public `Polestar.Guides` API (`List`, `Get`, `Steps`, `Release`), immediately releasing deferred guides to keep memory usage minimal.
  - Whenever Polestar updates its leveling routes, Magic Magnat automatically stays in sync with zero manual updates needed.
  - Download size reduced from **1.57 MB** down to **~32 KB**.
  - Added `Polestar_Guides` to `## Dependencies` in `MagicMagnat_InSiteGuide.toc`.

### Added
- **`/mg minimap` Slash Command:** Show or hide the draggable minimap button at any time (saved across sessions in `MagicMagnatDB.hideMinimap`).

---

## [1.4.6] - 2026-12-03

### Changed
- **Unified Polestar Blue & Gold Control Deck (`/mg`):**
  - Standardized all difficulty, toggle, and action buttons into a clean, uniform `146x24` grid with consistent alignment.
  - Replaced mixed accent colors with a cohesive **Polestar Midnight Blue (inactive) / Polestar Champagne Gold (active)** palette across all buttons, LED status indicators, sort pill, and underline tabs.
  - Upgraded `Map Radar` and `Active Here` into borderless **Polestar-style Underline Tabs** with a 2px glowing bottom bar.

### Added
- **`/mg why` Slash Command:** Prints a dynamic explanation of your current step in chat (detects Polestar flight/travel shortcuts, cross-border objectives, and quest level ranges).

---

## [1.4.0] - 2026-12-02

### Added
- **Rich Hover Tooltips on Every Map Radar Card:** Hovering over any zone in `/mg` before traveling there now displays:
  - **Real Zone Completion Progress** (e.g., `Progress: 14 / 34 (41%)`).
  - **Active Quests Reminder:** Highlights in bright cyan if you already have quests in your Quest Log belonging to that zone (e.g., `You already have 3 active quests in this zone!`).
  - **Hidden Quests Breakdown:** Exact counts hidden by your current filters (`Opt / Elites`, `High-level`, `Grey`, and `Missing pre`).
- **Ready-to-Turn-In Highlight & 1-Click `Turn in ready` (`Entregar listas`) Button:**
  - When you finish quests in your current zone, the `Active Here` tab pill shows how many are ready (e.g., `Active Here (4 | 2!)`).
  - A dedicated **`Turn in ready (N)`** button appears in the `Active Here` tab that immediately jumps Polestar's guide and 3D arrow straight to your first ready turn-in.
  - The **Minimap Button tooltip** now also displays how many quests are ready to turn in right in your current zone.

---

## [1.3.0] - 2026-12-02

### Added
- **New `Active Here` Tab (`Mis Misiones`) inside `/mg`:** Filters your Quest Log down to **only the active quests belonging to your current map**, with ready-to-turn-in quests at the top, live objective tooltips, 1-click **`Go` (`Ir`)** to jump Polestar's 3D arrow to that quest, 1-click single-quest abandon (`X`), and live auto-refresh.
- **Clickable Map Radar Sort Toggle:** Switch in one click between `Sort: My continent` and `Sort: Most quests` (always highest to lowest quest count).

---

## [1.2.1] - 2026-12-01

### Added
- **Smart QuestFrame Info Strip:** Appears cleanly beneath WoW's quest window whenever you open an NPC quest offer that Magic Magnat intentionally hid (`Opt / Elites`, `High-level`, `Grey`, or off-route side quest).
- **Hidden Quests Tooltip on Map Radar Footer:** Hovering over `Current map` shows exact `Done`, `Active`, `Available`, and hidden quest counts.

### Changed
- **Renamed `Elites` to `Opt / Elites` (with tooltip)** to clarify it covers both optional side chains and elite/group quests.

---

## [1.2.0] - 2026-11-30

### Added
- **Cosmic Map Radar UI (`/mg` or Minimap Button)**, **1-Click Difficulty Modes**, **Auto-Open on Zone Entry**, **Zone Completed Top-3 Recommender**, **Auto-Aim "While you're here"**, **Abandon Current Zone Quests**, and **Automatic Client Language**.

### Fixed
- **Level-up stability** via `Polestar.API.ReplaceSteps`, **goal-level map extraction**, **same-continent quest cohesion**, starting-zone deduplication, and full travel-goal stripping.
