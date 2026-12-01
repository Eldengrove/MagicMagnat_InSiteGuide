# Changelog

All notable changes to **Magic Magnat In-Site Guide** are documented here.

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
