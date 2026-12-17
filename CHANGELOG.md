# Changelog

## 1.5.13

### New
- **Stock log** (new tab in the main window): every time you, one of your characters or your guild (with guild sharing on) sees a Limited Supply recipe at a vendor, RecipeManager notes when, how many, and how it ended – bought, bought automatically, missed (gone before you bought it, with how many minutes it lasted) or sold out. Filter by vendor, period, watchlist and guild, or search. Click a sighting for that recipe's week: a timeline of sightings, the measured restock time, when it should be back, and how often it was bought or missed. "Copy as text" gives the list for a spreadsheet. Kept for 30 days. Thanks to devinvisible for the idea!

### Fixed
- **Recipe: Dragonbreath Chili** is no longer sold by Super-Seller 680 in WoW Forever; it drops from Searing Hatchlings in Dustwallow Marsh now. RecipeManager no longer sends you to the vendor for it, no longer treats it as Limited Supply and lists the Searing Hatchlings as its source. Thanks to eniac1986 for farming it! (GitHub #6)
- New data file for recipes that WoW Forever moved compared to Classic, so further reports like this one are a one-line fix.

## 1.5.12

### New
- **No warning for recipes this character already knows:** new option in the settings (Warnings and prices). Switched on, recipes your current character has already learned never trigger a warning or the arrow – not for alts who could learn them, not for resale, not even on the watchlist. Off by default, so nothing changes unless you tick it.
- Tooltips for this option and for "No warning for recipes you already own (Syndicator)", which is about recipe items in bags, bank or mail, not learned recipes.

## 1.5.11

### Improved
- **Copilot panel: "x" to close it.** The panel beside the profession window now has its own close button. Closing it is remembered for all professions and characters (also after a reload); the "RecipeManager Copilot" button above the profession window brings it back. Before, the only way to hide it was that button, so closing the profession window (e.g. with Escape) brought the panel back next time.
- The "RecipeManager Copilot" button has a tooltip explaining what it does.

## 1.5.10

### New
- **Profession Copilot on or off:** a new option in the settings (bottom right, "Profession Copilot") switches the Copilot off completely – no button and no panel in the profession window. Switched on, the "RecipeManager Copilot" button shows or hides the panel as before, and your choice is remembered.

## 1.5.9

### Changed
- QuestieDB is now asked for by contract (`GetLibQuestieDB`, contract 6, QuestieDB 1.1.12 or newer) instead of reading the `LibQuestieDB` global, which QuestieDB is phasing out. Older QuestieDB versions still work through the global.
- When Questie publishes corrections to items or NPCs after login (QuestieDB contract 7), RecipeManager rebuilds its recipe and vendor list once, so corrected vendors and recipes are no longer missed.

### Data
- More data from players' WoW Forever clients: 8 profession trainers with 23 trainer recipes (e.g. Thunder Bluff) and 3,398 skill-up colour observations. All of them agree with RecipeManager's Forever skill-up data. Thanks again to eniac1986!

## 1.5.8

### Fixed
- Recipes you have already learned could be recommended by the warning and the arrow as learnable (e.g. Smoked Sagefish in Cooking). Two causes: the item tooltip in WoW Forever does not always show "Already known", and when the game had not loaded the recipe item yet, its incomplete tooltip was remembered as "not known" until the next login. Now a recipe counts as known if either your learned recipes (read when you open the profession window) or the tooltip say so, and an incomplete tooltip is never remembered.

### Changed
- A recipe you already know is still worth the warning and the arrow when one of your twinks with that profession can learn it (bind on equip), and the vendor list shows it "for <twink>". Twinks who already know a recipe are no longer suggested for it.
- A hot recipe that is not bind on pickup is worth the warning and the arrow even with "only recipes I can learn" switched on: it is worth buying to resell.
- Focus professions are now strict: with focus professions chosen, warnings and the arrow only come for recipes of those professions (also for twinks and resale), plus Limited Supply and your watchlist.
- **At most one warning every n minutes** (settings, default 5): after a warning near a vendor, no further warning and no new arrow at any vendor for that time. In cities, where the nearest vendor changes all the time, the arrow no longer keeps popping up.
- Closing the arrow with a right-click now counts as "not now": that vendor stays quiet for an hour, and the pause above starts again.
- Recipes on your watchlist (star, also used by the automatic purchase) always get the warning and the arrow, even if you already know them or "only recipes I can learn" is switched on. Bind-on-pickup recipes only while this character can still learn them.

### New
- **Pause warnings:** ctrl-click the minimap icon (or `/rm pause`) to pause warnings, the arrow and restock reminders until you ctrl-click again or log in next time. The icon turns grey while paused; the rest of the addon keeps working.

## 1.5.7

### Fixed
- Transactions tab: a recipe bought by dragging it from the vendor window into your bags (instead of right-clicking it) was not recorded, and neither was a purchase made through another addon that bypasses the game's buy function. RecipeManager now counts the vendor's recipes when you open the window and records whatever arrives in your bags while it is open. Buying back from the buyback tab does not count as a purchase (thanks to devinvisible for the report).

## 1.5.6

### Faster
- Recipe tab: about four times faster per refresh while you search or items load (recipe status and loaded item names are kept until something changes, the player position is read once per refresh, the search no longer gets slower with every collected recipe).
- Vendor check every 5 seconds: what is worth a warning at each vendor is kept until recipes, professions, prices, settings or your bags change; no work at all in combat, on a flight path or in an instance; the vendor positions are only rebuilt when a new vendor is found (before: after every vendor visit).
- Profession window: the many list updates while it is open (filters, every craft) are bundled into one scan; recipes and reagents are read once.
- Auctionator scans: one price update per burst instead of one per processed page.

### Fixed
- Bind-on-pickup confirmation: the question now closes with the vendor window, and "Yes" only buys the same recipe at the same vendor. Before, after changing vendors it could buy whatever was then in that slot.
- A recipe whose item data the game had not loaded yet was taken as sold out. Now RecipeManager reads the vendor again a moment later.
- Two equal sales in the AH (same recipe, price and buyer) are both recorded in the Transactions tab; before, the second was ignored for 35 days.
- Recipe data: nothing is assumed any more while the game has not loaded an item (before, such a recipe could count as bind on equip). The automatic purchase buys nothing while the binding is unknown. Recipes without a skill line in the tooltip are read once per session instead of on every call.
- The item tooltip shows the vendor's zone again.
- If the RecipeManager part of an item tooltip fails, the first error of a session is printed once (please report it) instead of failing silently.

### New
- Skill-up colours (yellow, green, grey) of all 2,512 recipes now come from the WoW Forever client's own data instead of Classic values. Forever changed them for 604 recipes, e.g. Fine Leather Boots turn grey at 125 instead of 150. They agree with every colour players reported from their Forever clients.
- Restock reminder: a few minutes before a watched Limited Supply recipe that you saw sold out is expected back, a warning shows the vendor, zone and time, and the arrow points there. Once per restock, on by default (settings: "Restock reminder"). You go there and open the vendor yourself.
- Data sent by players from their WoW Forever clients is now part of RecipeManager: Forever recipes such as the healing potions of First Aid with their real reagents, and trainer recipes of trainers you have not visited yet (e.g. Reagent Bot at the engineering trainer in the Barrens). Thanks to khelbenlaforge and eniac1986! You can send yours too: settings, "Share data".

## 1.5.5

### Fixed
- Settings: with many characters the twink list ran into the Manager family line. It now shows as many characters as fit and scrolls with the mouse wheel; long profession lists are cut off, the tooltip of the row lists all professions.
- RecipeManager did not show in the addon list of some WoW Forever installations. It now also ships a RecipeManager_Camelot.toc, the file name the Forever client looks for (thanks for the report).
- "Open in RecipeManager" (copilot and vendor panel) now opens the main window when it is closed and scrolls to the recipe.
- Time at a vendor no longer restarts when the game briefly cannot report your position.
- WoW Forever leaves a sold-out Limited Supply recipe out of the merchant list instead of showing it with 0. RecipeManager now treats a Limited Supply recipe of the vendor that is missing from the list as sold out, so stock, restock times and the merchant info work at vendors like Nergal.

### New
- Restock times are measured in game: when a Limited Supply recipe sells out while you watch and later comes back, RecipeManager learns how long this vendor takes in WoW Forever and uses that instead of the Classic value ("measured" in the details).
- Recipe details show by when a sold-out Limited Supply recipe should be back at the latest.
- Waiting at a vendor: the merchant window does not refresh while it is open, so a restocked recipe only shows after opening the vendor again. For watched, very lucrative Limited Supply recipes that are sold out, RecipeManager reminds you every 90 seconds to open the vendor again while you stay close by, with the time it should be back.
- Time spent at recipe vendors: from opening the vendor until you move away, per vendor and summed over all visits. Also in the chat when you leave, in the reminder and in the recipe details.
- Vendor panel beside the merchant window (copilot style, button "RecipeManager" to show or hide): time here and over all visits, every recipe of the vendor (watched first, then Limited Supply) with stock or status, and full details of the selected recipe: stock, restock time (measured or Classic value), by when a sold-out one should be back, when it was last seen in stock, AH price, margin, crafting costs and profit, and which of your characters can learn it. Buttons to watch the recipe and to open it in RecipeManager. With several watched recipes at the vendor, arrows in the details page through them.
- Watched recipes found at a vendor (Limited Supply or always on sale): first the automatic purchase buys the quantity set in the settings, then a warning names each watched recipe found and how many were bought, or why none (purchase off, price above the limit, already known, in your bags, not enough money). The automatic purchase now also covers watched recipes that are always on sale.
- Automatic purchase buys all pieces of a recipe at once (capped by stock, settings and the money for all of them together) instead of one per merchant update, so you are faster when others wait for the same restock.
- The quantity per visit counts what the character already has in bags and bank: with 3 in stock and a quantity of 3, nothing more is bought; with 1, two more.
- Target per watched recipe in the vendor panel: how many you want in total over all visits. RecipeManager counts its purchases ("2 of 5") and stops at the target; 0 keeps the quantity per visit from the settings.
- Vendor panel shows whether the automatic purchase is on (price limit and quantity per visit; click opens the settings) and, in the new column "Buy", how many of each watched recipe it takes as soon as the recipe is in stock, or why none (tooltip).
- New tab "Transactions": every recipe bought at a vendor (manually or automatically) is recorded per piece with buyer, vendor and price, and followed until it is finished: sold in the AH (amount from the mail invoice, after the AH cut), learned by one of your characters, traded to another player (gold received) or mailed to another player (cash on delivery). Mailing or trading it to one of your own characters (e.g. a bank or AH character) keeps it open with the new holder; listing it in the AH shows it as "in the AH". Totals of open, sold and learned recipes with profit, history per transaction, entries can be deleted.
- Restock times of sold-out recipes no longer claim "due now": "by about" when RecipeManager saw the recipe sell out, otherwise "at the latest about" (last check plus restock time). Once that time has passed the time is unknown, because the recipe may have come back and been bought by someone else in between; the panel then shows when it was last checked.
- Reagents are known for every recipe now, even if none of your characters has the profession (bundled data from LibCrafts-1.0; what the profession window shows takes precedence). This also fills crafting costs, profit and Auctionator shopping lists.

## 1.5.4

### New
- The vendor warning names hot Limited Supply recipes with the margin expected now (up to two, the best first), e.g. "HOT Limited Supply: Pattern: Mooncloth Boots (~30g)".
- "BUY NOW" also says when the recipe is hot and which margin to expect.
- Merchant window: Limited Supply recipes are tinted and framed, orange while in stock, grey when sold out.
- Merchant window: bind-on-pickup recipes of a profession your character does not have are marked red, and RecipeManager asks before you buy one.
- **Automatic purchase** (settings, off by default): watched Limited Supply recipes are bought at the vendor as soon as they are in stock, up to a maximum price (gold) and a maximum quantity per recipe and vendor visit. Of a bind-on-pickup recipe at most one is bought (none if already known or in your bags), since it can only be learned once. Every purchase is reported in the chat. Bind-on-pickup recipes of professions your character lacks are never bought automatically.

## 1.5.3

### Fixed
- Characters are stored with first name and surname. Two characters with the same first name (e.g. "John Wayne" and "John Cena") overwrote each other's professions and twink settings. The old entry is taken over by the character it belongs to (same level and class), otherwise it is recorded again on the next login.

## 1.5.2

- In-game addon list: the addon now has a category, so it is grouped with similar addons (translated into the six interface languages). The copilot only accepts real frames as the profession window.

## 1.5.1

### Fixed
- Error "Database.lua:115: attempt to call a nil value" at login, which left RecipeManager inactive: another addon used the global name ItemDB. RecipeManager now takes the QuestieDB tables from LibQuestieDB and only falls back to the globals when they really are QuestieDB's.

## 1.5.0

### New
- **Profession copilot**: the "RecipeManager Copilot" button above the profession window shows a panel beside it with every recipe of that profession, sorted by the skill needed to learn it. Click the button again to hide it.
  - Colour square and skill number show what the recipe is for you now: red (not learnable yet), orange, yellow, green, grey. An estimated learn level is shown as "~".
  - Source in colour: trainer (blue), vendor (gold), drop and world drop (purple), quest (white), world event (orange).
  - Click a colour in the legend to hide or show those recipes, e.g. no grey ones. Learned recipes only with "show learned".
  - Click a recipe for a detail box: skill-up levels, source (trainer and cost, nearest vendor with distance and price, drops, event), reagents with what you have, crafting margin (materials against the product's AH price after the AH cut), resale margin of BoE recipes, and buttons to open it in RecipeManager or show the way. Click it again to close.
- **Warn only for recipes I can learn** (settings, off by default): warnings only for recipes the character can learn now or within +x skill points (default 10). A BoE recipe for a twink counts with the twink's skill.
- **Event recipes**: recipes and vendors of world events (Feast of Winter Veil, Lunar Festival, Pilgrim's Bounty) no longer trigger warnings and are left out of the Hot and vendor lists while the event is not running (e.g. Seersa Copperpinch). The game calendar decides, the usual event dates are the fallback. Recipe details show "only during ...".
- **No Season of Discovery recipes**: SoD recipes that the Forever client and QuestieDB still carry are hidden in the copilot, the lists and the warnings.

### Data
- Trainer recipes with required skill and cost from CMaNGOS classic-db (GPL-2.0).
- Skill-up levels of Classic recipes from Skillet-Classic (GPL-3.0).
- SoD recipe list from AtlasLootClassic_Crafting (GPL-2.0).
- The data collector also records which recipe data the client offers, to close the gaps for Forever's own recipes.

## 1.4.1

### New
- **Loot recipes** in the Recipes tab (BoE only for now): three new sources in the filter menu – **Loot: creature**, **Loot: chest or container** and **World drop**.
  - The list shows the creature with its zone (plus how many more drop it), the chest or container, or "World drop (level 26-39)".
  - The detail panel lists the best creatures, chests and containers with drop chance and, for world drops, the creature level range.
  - World drops were missing completely before, recipes from chests and containers too.
- Data from the CMaNGOS classic database; drop chances are Classic values and may differ in WoW Forever.

## 1.4.0

### New
- **Recipes tab** (was "Vendor recipes"):
  - **Search** across recipe, crafted item, reagents, vendor and zone; matches are highlighted or named next to the recipe.
  - **Filter menu**: profession (with "My characters"), rank, source (vendor, quest, drop), status (not learned, Limited Supply, hot, watchlist) and the distance filter.
  - **Active filters as chips**, click to remove, "reset all".
  - **Saved searches**: store search text and filters, apply with one click, right-click deletes.
  - **Watchlist**: star per recipe; a notice appears when a watched Limited Supply recipe was seen in stock (by you or your guild).
  - **Detail panel**: reagents with price (vendor or AH, cheaper one) and owned count, material cost, crafting profit; all vendors with distance or "other faction", Limited Supply restock; AH price, margin, sales; which of your characters know the recipe, can learn it or need how many more points.
  - New column: profession.
- **Share data** (settings or `/rm share`): copyable text with what the collector recorded, a step-by-step guide and the link to the GitHub form. Split into parts if too long for one issue.
- Reagents of not-yet-learned recipes come from the collector once you open the profession window.

## 1.3.5

### New
- **Data collector:** trainer windows (all entries, including ones you cannot learn yet: cost, skill and level requirement) and profession windows (skill-up colour at your skill, reagents) are recorded locally. RecipeManager reports in chat when a trainer is new or its offer has changed. `/rm data` shows what has been collected and, for the current zone, which profession trainers are recorded and which are still missing. This data verifies the base data for the upcoming skill planner.

## 1.3.4

### New
- **Minimum margin for hot recipes:** a recipe only counts as hot (and very lucrative) if the AH price after fees is at least this much above the vendor price. Default 50 silver, adjustable in the settings next to the warning distance.

### Fixed
- **Recipes without a name** ("item 12239") in the Hot and Vendor recipes tabs, the arrow tooltip and the Limited Supply warning: until the game client knows an item, the name comes from QuestieDB, and missing names are requested again a few times.
- **Minimap icon:** RecipeManager has its own icon in the style of the Manager family. The previous Blizzard icon does not exist in the Forever client.

## 1.3.3

### New
- **Sortable tables** in the Hot and Vendor recipes tabs: click a column header to sort ascending, click again for descending. Gold, silver and copper sort by value; empty values ("-", "no price") always go last.
- **Tooltips on every column header** explaining the column.

## 1.3.2

### Look
- The version number is shown at the bottom of the main window.

## 1.3.1

### New
- **Limited Supply sightings in the guild:** with guild sharing on, a vendor visit tells guild members which Limited Supply recipes are in stock; the detail panel shows the latest guild sighting.
- **Manager family bar** in the settings is clickable: opens the other installed Manager addons.

## 1.3.0

### New
- **Real sales instead of listings.** A listing only shows that an auction existed, not that it sold. With **Journalator** installed (it records your own sold and expired auctions from the mailbox), RecipeManager shows per recipe how many of your auctions sold, the price actually achieved and the expected profit per listing. Hot recipes with real sales rank first, by expected profit; recipes without sales follow by listed margin.
- **Buy suggestion:** how many to buy at the vendor, from the sell-through rate and the expected profit.
- **Guild sales (opt-in, off by default):** RecipeManager users in a guild can share their own sales counts, so everyone sees real sales of the whole guild – data that exists nowhere else for Forever.
- Distances are labeled in meters for all client languages except English (until you pick a unit yourself). As in the game, 1 yard = 1 meter: only the label changes, not the value.
- Fixed: "only vendors within" overlapped its input field in longer languages.
- New columns "Sold for" and "Evidence" in the Hot tab (the scan age column moved out); evidence also in the recipe tooltip and the detail panel.

## 1.2.1

### New
- **Recipe info in item tooltips** (bags, auction house, vendor): who can learn it, nearest vendor with price, Limited Supply, margin. AH prices stay with your AH addon's tooltip.
- **Auctionator shopping list** with the reagents of a recipe's product (detail panel; reagents are known once the profession window was open).
- **Syndicator:** "already owned" by one of your characters (bags, bank, mail); no proximity warning for BoE recipes you already own (option).
- **TomTom** arrow instead of the own arrow (option, off by default; the target macro keeps working).
- **Post to guild:** a recipe with vendor, prices and Limited Supply.
- Manager family line in the settings.

### Changed
- Merchant's Favor recipes stay out of RecipeManager: dedicated addons such as FavorCraft cover them.

### Look
- Own flat buttons, checkboxes, input fields and close button instead of Blizzard's templates (also the RecipeScan button in the auction house); buttons grow with their (translated) text.

## 0.1.2

- Fix: Database.lua stopped loading at an event that does not exist in the Forever client (NEW_RECIPE_LEARNED). Profession names and ranks were missing, the window and settings failed to open. Unknown events are now skipped.

## 0.1.1

- Profession names: safe fallback when the client cannot provide them
- A window that fails to build is no longer left half-created

## 0.1.0 (unreleased)

First version for WoW Forever, not yet tested in the live client.

- Proximity warning (raid-warning style), 5 s check, minimap dot for vendors in the zone
- Limited Supply warning and "BUY NOW" alarm with merchant highlight (data from CMaNGOS + learned in game)
- Arrow to the vendor with target click, Ctrl+drag, macro drag-and-drop
- Tabs: Hot, Vendor recipes, Focus / Settings with twinks
- Price sources: Auctionator, Auctioneer, TSM; RecipeScan when none is installed
- UI in English, German, French, Spanish, Italian, Portuguese
