# Magic Magnat In-Site Guide (for Polestar)

**Situational Zone-by-Zone Leveling Pack & Live Map Radar UI for Polestar**
*WoW Forever — Alliance & Horde, Levels 1–60 | 100% Standalone | Zero Polestar Core Modifications*

![Magic Magnat In-Site Guide Hero Showcase](images/01_MagicMagnat_Hero_Overview.png)

---

## First of All — Huge Thanks to the Polestar Team

Before anything else, a massive thank you to the creators and maintainers of **[Polestar](https://polestar.guide/)**. Polestar is genuinely one of the best-engineered, cleanest, and most enjoyable leveling addons ever made for WoW. Its 3D arrow, smart navigation, automatic progress detection, *"While you're here"* system, and open public API are nothing short of extraordinary.

None of this project would exist without their incredible work and their generosity in giving the community clean tools to build on top of it. If you haven't already, please check out the official Polestar website and support their project here: **[https://polestar.guide/](https://polestar.guide/)**

---

## Where the Idea Came From

I always loved the relaxed feeling you get with **Questie** when you can simply pick a map you feel like playing today, stay inside that single zone, and clear quests at your own pace. Traditional speedrun routes are great for raw efficiency, but constantly being told to hearthstone, take a boat, or fly across continents just to hand in one quest and fly right back can pull you out of the immersion.

When I discovered **Polestar**, I was genuinely blown away by how fast, clean, and smart its engine is. The 3D arrow, navigation, automatic progress detection, and features like *"While you're here"* are on another level. **Magic Magnat In-Site Guide** was built to combine the best of both worlds: the laid-back, stay-in-one-zone freedom of Questie powered by Polestar's incredible engine.

Everything in this addon is **100% standalone** and built exclusively on top of Polestar's public API (`Polestar.RegisterPack`, `Polestar.RegisterGuide`, `Polestar.Guides`, `Polestar.API.ReplaceSteps`, and `Polestar.Engine`) without modifying a single line of Polestar's core files. It reads your installed `Polestar_Guides` live at runtime (~32 KB download), so whenever Polestar updates its routes, Magic Magnat stays automatically in sync forever.

---

## How It Complements Polestar's Free Mode

Polestar's new **Free Mode** is fantastic, and the two modes complement each other naturally rather than competing:

- **Polestar Free Mode** works from your existing quest log: you explore and accept whatever quests you want, and Free Mode plans the smartest order through the quests you are already carrying.
- **Magic Magnat In-Site Guide** gives you a complete, self-contained guide for any single map from start to finish: leading you to pick up every available quest in that zone, completing them in a smooth loop, and turning them in, all without ever forcing you to leave the map.

Use **Magic Magnat** when you want to pick a zone and play through it seamlessly without hunting for quest givers; switch to **Free Mode** whenever you are running dungeons, questing off-route with friends, or clearing miscellaneous quests scattered across your quest log.

---

## Live Map Radar & Filter Insight

![Live Map Radar and Filter Insight](images/02_Live_Map_Radar_And_Filters.png)

## Native 3D Navigation & Dual Tracking

![Native 3D Navigation and Dual Tracking](images/03_Native_3D_Navigation.png)

## Precision Route Controls & WoW Forever Ready

![Precision Route and Safety Controls](images/04_Precision_Route_Controls.png)

![Crafted for WoW Forever and Polestar](images/05_WoW_Forever_And_PreFarm.png)

## Live Polestar Theme Auto-Sync & Here Radius Slider

![Live Polestar Theme Sync and Here Radius](images/06_Theme_Sync_And_Here_Radius.png)

## Redesigned Control Deck & Blizzard Tracker Conflict Guard

![Redesigned Control Deck and Blizzard Tracker Guard](images/07_Control_Deck_And_Tracker_Guard.png)

---

## Features in Detail (v1.5.14) — [Full Changelog](CHANGELOG.md)

### 1. One Unified Guide Per Map (Alliance & Horde, 1–60)
All multi-zone leveling fragments are cleanly merged into **one self-contained guide per map**. Cross-border objectives on the same continent (for example, quests accepted in Hillsbrad Foothills whose mobs live just across the border in Alterac Mountains) automatically stay together in the quest's home zone so chains never break or ask you to turn in before killing.

### 2. Zero Cross-Zone Travel
Flights, boats, zeppelins, portals, trams, hearthstones, trainer detours, and cross-continent trips are stripped automatically. If you open Arathi Highlands, you stay in Arathi Highlands. When no more available quests remain in your current zone, the guide finishes cleanly on a **Zone Completed** step so you can freely choose where to go next.

### 3. Automatic Progress Detection & Manual Quest Adoption
Open any zone at any level and Polestar immediately detects everything you have already completed or accepted, picking up right where you left off. If you manually pick up a quest in your current zone that was previously hidden by your level filter (such as a grey or orange quest), Magic Magnat detects it via `QUEST_ACCEPTED` and automatically adopts it into your active guide.

### 4. Dynamic Level Filtering (Auto-Updates on Level-Up)
Guides automatically refresh as you level up using Polestar's official `Polestar.API.ReplaceSteps` API (preserving your active tab, check-offs, and skips with zero stutter):
- Newly unlocked yellow quests automatically appear in your current zone.
- Quests that turn grey are cleanly hidden so you never waste time on low-XP errands.
- Any quest already active in your quest log is always preserved until you turn it in or abandon it.

### 5. Cosmic Map Radar UI (`/mg` or Minimap Button)
Click the draggable **Minimap Button** (or type `/mg` / `/magnat`) to open a Polestar-styled floating panel featuring:
- **Live Zone Ranking:** Every map for your faction that has available quests for your current level, ranked with **your current continent first** (`[EK]` / `[KAL]`).
- **Color-Coded Quest Counts:** See exact counts broken down by Orange, Yellow, Green, and Grey quests before you travel there, respecting prerequisite chains (`pre`) and class/race restrictions (`only`).
- **1-Click Launch:** Click the `Open` button on any zone card to open that zone's guide directly in Polestar (hovering anywhere on the row displays real zone completion %, active quest alerts, and hidden quest breakdowns).
- **World Map Click-to-Focus (`M`):** Left-click any Polestar quest marker (`!`, `?`, objective icon, or shaded mob area) on the World Map while running a Magic Magnat guide to instantly jump your guide, route line, and 3D arrow straight to that quest — including smart multi-zone targeting when a quest has multiple spawn zones.
- **My-Level Mobs Only Filter (`My-level mobs`):** Enabled by default; filters out higher-level or unsafe alternative spawn zones on multi-spot quests so Polestar's arrow and *"While you're here"* always send you to mobs around your current level.
- **Native 3D Navigation (`3D Navigation`) & Independent `Hide arrow` Toggle:** Automatically syncs Blizzard's native 3D diamond pin (`showInGameNavigation`) to your current guide step (handling elevation, caves, and landmarks without manual pin placement), while letting you independently keep or hide Polestar's arrow (`Hide arrow`) with zero edits to Polestar.

### 6. 1-Click Difficulty Modes & Optional Elites Toggle
All preferences are saved automatically in `MagicMagnatDB` and update both the Map Radar and your active guides live:
- **Green + Yellow (Default):** Classic relaxed solo leveling (`greyMax + 1` up to `playerLevel + 2`).
- **+ Orange (+4):** Challenge mode for players who want to enter higher-level zones early (`up to playerLevel + 4`).
- **All (+Grey):** Completionist mode for clearing every quest in a zone regardless of level.
- **Elites Toggle (ON / OFF):** Hide optional elite/group quest chains when playing solo (OFF by default), or turn them ON when leveling with friends or looking for a challenge.

### 7. Smart Automation & Quality of Life
- **Auto-Open on Zone Entry (`Auto-open`):** Optionally open a zone's Magic Magnat guide automatically the moment you ride or fly into a new map. When OFF, it simply prints a clean one-line notice in chat showing how many quests are available there.
- **Auto-Aim "While you're here" (`Here arrow`):** Enabled by default. Whenever Polestar's *"While you're here..."* popup triggers for a nearby pickup, turn-in, or objective, Magic Magnat automatically aims Polestar's 3D arrow toward it (`Polestar.Engine.AimWhileHere`), and Polestar hands the arrow right back to your main step once completed.
- **Pre-Farm Warnings & Smart End-of-Zone Summary:** Annotates pre-farm `collect` steps so you know to keep early quest drops in your bags, and displays a smart summary on the **Zone Completed** banner listing any completed active quests ready to turn in and any pre-farmed items from that zone.
- **Zone Completed Recommender:** When you turn in the last available quest in your current map, Magic Magnat celebrates and suggests the **Top 3 next maps on your same continent**.
- **Abandon Current Zone Quests:** A one-click cleanup button (protected by a confirmation dialog) that abandons only the active quests belonging to your current map if you decide to move on to another zone.
- **Automatic Client Language:** All zone names are resolved directly from WoW's native `C_Map.GetMapInfo` API (working automatically in English, Spanish, German, French, etc.), and the interface automatically adapts to English or Spanish.

---

## Installation

1. Make sure **Polestar** and **Polestar_Guides** are installed and enabled in **WoW Forever**.
2. Download `MagicMagnat_InSiteGuide.zip` (~32 KB) from the [Releases](https://github.com/Eldengrove/MagicMagnat_InSiteGuide/releases/latest) page.
3. Extract the `MagicMagnat_InSiteGuide` folder into your AddOns directory:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\MagicMagnat_InSiteGuide
   ```
4. Launch WoW (or log out to Character Select), enable **Polestar**, **Polestar_Guides**, and **Magic Magnat In-Site Guide**, and enter the world.
5. Click the **Minimap Button** (Left-Click: open Map Radar UI, Right-Click: open current zone guide) or type `/mg` in chat.

---

## Slash Commands

| Command | Description |
| --- | --- |
| `/mg` or `/magnat` | Toggle the visual Map Radar & Options UI |
| `/mg list` | Print ranked maps in chat (same continent first) |
| `/mg open` | Open your current zone's guide in Polestar |
| `/mg auto` | Toggle auto-open guide when entering a new zone |
| `/mg mode [normal\|orange\|all]` | Switch difficulty filter (`normal`, `orange`, or `all`) |
| `/mg elites` | Toggle optional elite/group quest chains |
| `/mg minimap` | Show or hide the minimap button |
| `/mg why` | Explain the current step (shortcuts, cross-border goals, level range) |
| `/mg debug` | Detailed quest breakdown for your current zone |
| `/mg help` | Show command summary in chat |

---

## Frequently Asked Questions

**Does this modify any Polestar core files?**
No. It is a 100% standalone companion addon. Updating Polestar will never overwrite or break Magic Magnat.

**Why does a zone show fewer quests than the total number of exclamation marks I see in-game?**
Two common reasons: (1) Some quests in the world are Orange (`+3/+4`), Grey, or Optional Elite chains — you can toggle `+ Orange (+4)`, `All (+Grey)`, or `Elites: ON` in one click inside `/mg` to include them. (2) Magic Magnat builds its zone guides from Polestar's leveling route data, so certain profession-item quests or side quests not included in Polestar's leveling routes will not appear as numbered steps.

**Why did my current map disappear from the Map Radar list?**
The Map Radar only lists maps that still have unaccepted quests remaining for you to pick up. Once you have accepted or completed every available quest in your current zone, its remaining count drops to `0` (you can still see it in the footer bar and open it anytime with the **Open current guide** button).

**Found a bug or have a feature idea?**
Please open an [Issue](https://github.com/Eldengrove/MagicMagnat_InSiteGuide/issues) here on GitHub (or ping me on Discord) and I will get it fixed as soon as possible.

---

## Credits & License

- Licensed under **GPL-3.0-only** (see [LICENSE.txt](LICENSE.txt)).
- Huge thanks to the **Polestar** team for creating an extraordinary leveling engine and providing a clean public API for the community to build on.
- Relax, pick a map you love, and enjoy leveling at your own pace!
