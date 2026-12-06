===============================================================================
  MAGIC MAGNAT IN-SITE GUIDE  (v1.5.1)
  Situational Zone-by-Zone Leveling Pack for Polestar (Alliance & Horde 1-60)
===============================================================================

WHAT IS THIS?
-------------
Magic Magnat In-Site Guide is a 100% standalone Community Guide Pack for
Polestar (zero modifications to Polestar core files required).

Tired of speedrun leveling guides that constantly send you across continents
just to pick up one quest and fly back? Magic Magnat In-Site Guide transforms
Polestar into a situational, zone-by-zone questing experience:

  * 1 Clean Guide Per Map (Alliance & Horde, Levels 1-60):
    All starting zones and leveling maps are merged into single, self-contained
    zone guides. You decide which map you want to play.
  * Zero Cross-Zone Travel:
    Flights, boats, hearthstones, portals, trainer detours, and out-of-zone
    objectives are automatically stripped. If you pick Arathi Highlands, you
    ONLY quest inside Arathi Highlands.
  * Dynamic Green & Yellow Quest Filter:
    Automatically skips Grey quests (low XP) and Orange/Red quests (too high)
    based on your live character level. Active quests already in your quest
    log are always preserved, and leveling up dynamically unlocks newly Yellow
    quests in your current map.
  * Live Available Quest Counter:
    See exactly how many Green & Yellow quests remain in each map BEFORE you
    travel there — both inside Polestar's Guide Picker ('+') and via `/mm`.
  * Automatic Client Language:
    All zone names are resolved directly from WoW's native map API (works
    automatically in English, Spanish, German, French, etc.).
  * Full Polestar Integration:
    Uses Polestar's 3D arrow, Polestar_Nav, map pins, auto-accept/turn-in, and
    automatic progress detection (picks up right where you left off in any
    partially completed zone).


REQUIREMENTS
------------
  * Polestar and Polestar_Guides (installed and enabled in WoW Forever).
  * Reads live directly from Polestar_Guides at runtime — whenever Polestar
    updates its routes, Magic Magnat stays automatically in sync!


INSTALLATION
------------
  1. Extract the folder `MagicMagnat_InSiteGuide` into your WoW AddOns folder:
       World of Warcraft\_forever_\Interface\AddOns\MagicMagnat_InSiteGuide
  2. Launch WoW (or log out to Character Select), open the AddOns menu, and
     make sure both `Polestar` and `Magic Magnat In-Site Guide` are enabled.
  3. Enter the world!


HOW TO USE
----------
  1. Open Polestar's Guide Picker (click `+` on the Polestar tab bar or type
     `/polestar`) and select the **Magic Magnat In-Site Guide** pack.
  2. Pick ANY map for your faction. Clicking a map previews the exact number
     of Green & Yellow quests available for your current level.
  3. Type `/mm` (or `/magnat`) in chat at any time to see a ranked list of all
     maps for your faction sorted by the most available Green & Yellow quests!
  4. When no more Green/Yellow quests remain in your current map, you will
     reach the "Zone Completed" step — simply pick whichever map you want next.


COMMANDS & UI
-------------
  Minimap Button             - Left-Click: Open visual Map Radar & Options UI
                               Right-Click: Open your current zone guide directly
  /mg  (or /magnat)          - Toggle the visual Map Radar & Options UI
  /mg list                   - Print ranked maps in chat (same continent first)
  /mg open                   - Open your current zone's guide in Polestar
  /mg auto                   - Toggle auto-open guide when entering a new zone
  /mg mode [normal|orange|all] - Switch difficulty (Green+Yellow / +Orange / +Grey)
  /mg elites                 - Toggle optional elite/group quests (OFF by default)
  /mg minimap                - Show or hide the minimap button
  /mg why                    - Explain why quests are shown/hidden in current zone
  /mg debug                  - Detailed quest breakdown for your current zone
  /mg help                   - Show command help in chat


LICENSE & CREDITS
-----------------
  Licensed under GPL-3.0-only (see LICENSE.txt).
  Built as a Community Guide Pack for Polestar; full credit to the Polestar
  team for the Polestar engine and base quest data.
===============================================================================
