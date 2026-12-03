# Changelog

All notable changes to **Magic Magnat In-Site Guide** are documented here.

---

## [1.4.6] - 2026-12-03

### Changed
- **Unified Polestar Control Deck Palette & Uniform Button Grid (`/mg`):**
  - Standardized all difficulty, toggle, and action buttons to a clean, uniform `146x24` grid with consistent alignment.
  - Replaced mixed accent colors (green, purple, orange, teal) with a cohesive **Polestar Blue (inactive) / Polestar Champagne Gold (active)** palette across all buttons, LED indicators, sort pill, and underline tabs.

---

## [1.4.5] - 2026-12-03

### Changed
- **Removed tracker `?` overlay buttons** for a cleaner, clutter-free Polestar tracker appearance (the `/mg why` slash command remains available in chat whenever you want a step explanation).

---

## [1.4.4] - 2026-12-03

### Added
- **Individual Per-Mission `?` Micro-Buttons on Polestar's Tracker (`PolestarGuideFrame`):**
  - Replaced the single corner `?` button with individual `16x16` cosmic `?` micro-buttons docked cleanly along the outer right edge of **each visible mission row** in Polestar's tracker (100% skin-safe, zero Polestar core edits).
  - Hovering over any mission's `?` dynamically explains **that specific quest/objective** in your client's language (English / Spanish + native WoW zone names):
    - Quest level & difficulty color (`Green`, `Yellow`, `Orange`, `Grey`).
    - Exact action & NPC/target (`Pick up`, `Kill`, `Collect`, `Turn in`).
    - Cross-border explanation if the objective sits across a same-continent zone border.
    - Polestar travel shortcut explanation if Polestar's router suggests flying through a neighboring zone.
    - Chain prerequisite, Optional/Elite, or Auto-Adopted status notes.
  - Clicking any `?` prints that mission's explanation cleanly to chat.

---

## [1.4.3] - 2026-12-03

### Changed
- **Moved the `[ ? ]` ("Why this step?") micro-button directly onto Polestar's Tracker (`PolestarGuideFrame`):**
  - Removed the `[ ? ]` button from the `/mg` control deck (restoring `Open current guide >` to its clean full width).
  - Docked a discreet `20x20` cosmic `?` micro-button right outside the top-right corner of Polestar's tracker window (100% skin-safe, zero Polestar core edits).
  - Moves and hides automatically with `PolestarGuideFrame` and only appears when a Magic Magnat guide is active.
  - Works dynamically on every step of every map with automatic client localization (English / Spanish + native WoW zone names).

---

## [1.4.2] - 2026-12-03

### Added
- **Dynamic `[ ? ]` ("Why this step?") Button & `/mg why` Command:**
  - Located right beside `Open current guide >` inside `/mg` (hover for an instant tooltip, or click / type `/mg why` to print in chat).
  - Dynamically inspects your currently active Polestar guide, step, and waypoint for **any map and any step**:
    - **Polestar Travel Shortcuts:** Clearly explains when Polestar's flight/travel router suggests flying through a neighboring zone (e.g., Booty Bay -> Sentinel Hill -> North Stranglethorn Vale) just to reach the next hub inside your current map faster — confirming it is *not* a quest in another zone and that you can ride there instead.
    - **Cross-Border Objectives:** Explains when a quest accepted in your zone has mobs/items just across the border on the same continent (e.g., Hillsbrad Foothills -> Alterac Mountains) and will turn back in at your home zone.
    - **Step & Hub Summary:** Summarizes the exact actions (`pick up`, `complete`, `turn in`), quest level range, quest names, and reminds you why other `!` marks in town may be hidden by your filters.

### Why this update?
On huge maps like Stranglethorn Vale, Polestar's travel router sometimes suggests a flight shortcut through an adjacent zone to reach the opposite end of the map faster, which could make players think the addon was sending them out of the zone. The new `[ ? ]` button explains any step on the spot in plain language.

---

## [1.4.1] - 2026-12-02

### Changed
- **Refined Cosmic Control Deck UI (`/mg`):**
  - Replaced the 3 separate difficulty boxes with a unified recessed **Segmented Control Track** featuring a 2px luminous top accent bar for the active mode.
  - Upgraded `Auto-open zone`, `Here arrow`, and `Opt / Elites` into sleek **LED Indicator Toggles** (glowing status dot + clean label, removing `ON/OFF` text clutter).
  - Styled `Abandon current zone quests` as a subtle ghost danger button (quiet at rest, vivid crimson on hover) next to the primary champagne-gold `Open current guide >` button with a thin hairline divider above.
  - Upgraded `Map Radar` and `Active Here` into borderless **Polestar-style Underline Tabs** with a 2px glowing bottom bar.

---

## [1.4.0] - 2026-12-02

### Added
- **Rich Hover Tooltips on Every Map Radar Card:** Hovering over any zone in `/mg` before traveling there now displays:
  - **Real Zone Completion Progress** (e.g., `Progress: 14 / 34 (41%)`).
  - **Active Quests Reminder:** Highlights in bright cyan if you already have quests in your Quest Log belonging to that zone (e.g., `You already have 3 active quests in this zone!`).
  - **Hidden Quests Breakdown:** Exact counts hidden by your current filters (`Opt / Elites`, `High-level`, `Grey`, and `Missing pre`).
- **Ready-to-Turn-In Highlight & 1-Click `Turn in ready` (`Entregar listas`) Button:**
  - When you finish quests in your current zone, the `Active Here` tab pill lights up in emerald showing how many are ready (e.g., `Active Here (4 | 2!)`).
  - A dedicated emerald **`Turn in ready (N)`** button appears in the `Active Here` tab that immediately jumps Polestar's guide and 3D arrow straight to your first ready turn-in.
  - The **Minimap Button tooltip** now also displays how many quests are ready to turn in right in your current zone.

### Why this update?
Makes deciding your next zone completely transparent before you spend time traveling, prevents forgetting quests you already accepted for another map, and gives you an instant one-click path back to town once you have completed quests ready to hand in.

---

## [1.3.0] - 2026-12-02

### Added
- **New `Active Here` Tab (`Mis Misiones`) inside `/mg`:** A clean second tab right next to `Map Radar` that filters your Quest Log down to **only the active quests belonging to your current map**:
  - **Ready-to-turn-in quests** float to the top highlighted in green (`Ready!`), followed by in-progress quests showing live objective counters (e.g., `7/10`).
  - **Rich Objective Tooltip:** Hovering over any quest card displays its exact live objectives with completion checkmarks.
  - **1-Click `Go` (`Ir`) Button:** Jumps Polestar's active zone guide and 3D arrow straight to that quest's work step (or turn-in step if ready!) using `Polestar.Engine.Goto`, giving you full freedom to pick whichever quest in the zone you want to do next.
  - **1-Click Single-Quest Abandon (`X`):** Abandon any individual quest with a confirmation dialog, without abandoning the whole zone.
  - **Live Auto-Refresh:** Automatically updates while `/mg` is open whenever your quest progress or zone changes.
- **Clickable Map Radar Sort Toggle:** Switch in one click between `Sort: My continent` (current continent first, highest to lowest quest count) and `Sort: Most quests` (all of Azeroth sorted strictly from highest to lowest quest count). Saved in `MagicMagnatDB`.

### Why this update?
Players wanted an uncluttered way to see only their active quests for the map they are currently playing and freely choose which objective to tackle next without digging through WoW's full Quest Log. Combining **Map Radar** (where to go next) with **Active Here** (full freedom inside your current map) makes single-zone leveling smoother than ever.

---

## [1.2.1] - 2026-12-01

### Added
- **Smart QuestFrame Info Strip:** When you talk to an NPC and open a quest offer that Magic Magnat intentionally hid, a clean cosmic-styled info strip now appears right below WoW's quest window explaining *why* it was skipped:
  - **Opt / Elites:** Hidden by the Optional & Elite filter (accepting it adopts it into your active guide, or enable `Opt / Elites` in `/mg`).
  - **High-level (Orange / Red):** Hidden because it is above your current difficulty filter (switch to `+ Orange (+4)` in `/mg` or accept it manually).
  - **Low-level (Grey):** Hidden as grey for your level (switch to `All (+Grey)` in `/mg` or accept it manually).
  - **Off-route side quest:** Explains that the quest is not part of Polestar's leveling routes and suggests Polestar's Free Mode if you want it routed.
  - Automatically disappears when closing the quest window and never shows for quests that are already part of your active guide.
- **Hidden Quests Tooltip on Map Radar Footer:** Hovering over the `Current map` bar at the bottom of `/mg` now shows a full breakdown of your current zone (`Done`, `Active`, `Available`, and hidden counts by `Opt / Elites`, `High-level`, `Grey`, and `Missing prerequisite`).

### Changed
- **Renamed `Elites` button to `Opt / Elites` (with tooltip):** Clarifies that this toggle controls both optional side/breadcrumb quests (such as *Talk of the Town* or profession-item quests) and elite/group quest chains that Polestar marks as `optional = true`.

### Why this update?
Players occasionally saw an available `!` on an NPC in town after finishing a zone's guide and wondered whether it was a bug or a missing quest. With the new QuestFrame hint strip and footer breakdown tooltip, you immediately see *why* a quest was filtered out and how to include it in one click if you want to do it.

---

## [1.2.0] - 2026-11-30

### Added
- **Cosmic Map Radar UI (`/mg` or Minimap Button):** Polestar-styled floating panel ranking every zone for your faction by available quests (same continent first) with 1-click launch into Polestar.
- **1-Click Difficulty Modes & Elites Toggle:** Switch live between `Green + Yellow`, `+ Orange (+4)`, and `All (+Grey)`, plus optional Elite/Group chains (`SavedVariables: MagicMagnatDB`).
- **Auto-Open on Zone Entry (`/mg auto`)** and **Zone Completed Top-3 Recommender** (suggests the best next maps on your current continent).
- **Auto-Aim "While you're here" (`Here arrow`):** Automatically aims Polestar's 3D arrow toward emerging *"While you're here..."* popups and hands the arrow back to your main step when done.
- **Abandon Current Zone Quests:** 1-click cleanup button (with confirmation dialog) abandoning only active quests belonging to your current map.
- **Automatic Client Language:** Zone names from WoW's native `C_Map.GetMapInfo` API, UI automatically localized in English and Spanish.

### Fixed
- **Level-up stability:** Switched dynamic step refreshes to Polestar's official `Polestar.API.ReplaceSteps` API with zero-stutter staggered updates.
- **Goal-level map extraction & same-continent quest cohesion:** Extracted every quest by its actual `goal.map` across all Polestar guides while keeping same-continent cross-border work objectives with their accept zone, deduplicating starting-zone work goals, and stripping all cross-zone travel `goto` stops.
