# Magic Magnat In-Site Guide (for Polestar)

**Situational Zone-by-Zone Leveling Pack & Live Map Radar UI for Polestar** *(WoW Forever — Alliance & Horde, Levels 1-60)*.

100% standalone community companion pack built on top of Polestar's public API (**zero modifications to Polestar core files**).

![Magic Magnat In-Site Guide Hero Showcase](images/MagicMagnat_Promo_Hero.png)

---

## Why This Exists

I always loved how **Questie** lets you pick a single map and play that zone at your own pace without constantly being told to hearth, take a boat, or fly across continents. When I tried **Polestar**, I was blown away by its fast engine, 3D arrow, and navigation. **Magic Magnat In-Site Guide** brings that relaxed, stay-in-one-zone way of leveling directly into Polestar.

### How it complements Polestar's Free Mode
- **Polestar Free Mode** takes quests you have already accepted in your quest log and plans the smartest order through them.
- **Magic Magnat In-Site Guide** gives you a complete, self-contained guide for any single map from start to finish: picking up every available quest in that zone, completing them in a smooth loop, and turning them in — without ever forcing you to leave the map.

---

## Live Map Radar & 1-Click Difficulty Modes

![Live Map Radar and Difficulty Modes](images/MagicMagnat_Promo_Radar.png)

---

## Key Features (v1.2.0)

- **1 Unified Guide Per Map (Alliance & Horde, 1-60):** All leveling fragments are merged cleanly into one guide per zone, keeping same-continent cross-border objectives together so quest chains never break.
- **Zero Cross-Zone Travel:** Flights, boats, portals, hearthstones, trainer detours, and cross-continent trips are automatically stripped out.
- **Automatic Progress Detection:** Pick any zone and immediately pick up right where you left off. Any quest you accept manually in your current zone (even grey or orange) is automatically adopted into your active guide.
- **Dynamic Level Filtering:** Guides auto-update live as you level up, unlocking newly yellow quests and hiding grey ones cleanly via `Polestar.API.ReplaceSteps`.
- **Cosmic Map Radar UI (`/mg` or Minimap Button):** Ranks every map for your faction by available quests (**your current continent first**) with 1-click launch directly into Polestar.
- **1-Click Difficulty Modes & Elites Toggle:** Switch live between **Green + Yellow** (default), **+ Orange (+4)**, or **All (+Grey)**, plus an **Optional Elite/Group** toggle.
- **Auto-Open & Zone Completion Recommender:** Optional auto-open when riding into a new zone, plus Top-3 same-continent next-map suggestions when you finish a zone.
- **Auto-Aim "While you're here":** Optional toggle (ON by default) that automatically aims Polestar's 3D arrow toward emerging *"While you're here..."* objectives and returns to your main step once done.
- **Abandon Current Zone Quests:** 1-click cleanup button (with confirmation popup) that abandons only the active quests belonging to your current map.
- **Automatic Client Language:** Zone names come natively from WoW's `C_Map.GetMapInfo` API, and the UI automatically adapts to English or Spanish.

---

## Installation

1. Make sure **Polestar** is installed and enabled in WoW Forever.
2. Download the latest `MagicMagnat_InSiteGuide.zip` from the **Releases** page (or copy the `MagicMagnat_InSiteGuide` folder from this repository).
3. Extract the `MagicMagnat_InSiteGuide` folder into:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\MagicMagnat_InSiteGuide
   ```
4. Enable both **Polestar** and **Magic Magnat In-Site Guide** in your AddOns list and enter the world.
5. Click the **Minimap Button** or type `/mg` (or `/magnat`) to open the Map Radar & Options UI.

---

## Commands

| Command | Description |
| --- | --- |
| `/mg` or `/magnat` | Toggle the visual Map Radar & Options UI |
| `/mg list` | Print ranked maps in chat (same continent first) |
| `/mg open` | Open your current zone's guide in Polestar |
| `/mg auto` | Toggle auto-open guide on zone entry |
| `/mg mode [normal\|orange\|all]` | Switch difficulty filter |
| `/mg elites` | Toggle optional elite/group quests |
| `/mg debug` | Detailed quest breakdown for your current zone |
| `/mg help` | Show command help in chat |

---

## Credits & License

- Licensed under **GPL-3.0-only** (see [LICENSE.txt](LICENSE.txt)).
- Huge thanks to the **Polestar** team for building an incredible leveling engine and public API.
- Found a bug or have an idea? Open an **Issue** and I'll look into it as soon as possible!
