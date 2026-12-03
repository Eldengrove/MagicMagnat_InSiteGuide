# Changelog

All notable changes to **Magic Magnat In-Site Guide** are documented here.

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
