# RecipeManager

**Never walk past a good recipe again.**

RecipeManager warns you when you get close to a recipe vendor that sells something worth your attention – a recipe you can learn, one you should buy ahead for later, or one that resells for a lot more on the Auction House. Limited Supply recipes get a loud **"BUY NOW"** the moment you open the vendor and the recipe is in stock.

Made for **WoW Forever**. **Requires Questie (QuestieDB).**

> Skill-up colours come straight from the WoW Forever client, and players send in what their clients see – RecipeManager is made for Forever, not converted from Classic. Please report anything that looks wrong (see *Feedback* below).

---

## Why RecipeManager?

Forever is full of recipe vendors, and travel takes time. Nobody wants to cross half of Azeroth again because they rode past a vendor that sold exactly the pattern they will need at skill 175 – or because someone else bought the one Limited Supply copy first.

Recipe browsers tell you *where* a recipe is sold. RecipeManager tells you **when you are near it**, whether it is **in stock**, and whether it is **worth the money** – for you, for your twinks or for the Auction House.

---

## Proximity warning

When a relevant recipe vendor is within your warning distance (default **1000 yards**), a raid-warning style message appears in the middle of the screen:

*Recipe vendor nearby: Jutak (420 yd) – 2 recipes, 1 Limited Supply*

- Checked every 5 seconds and immediately after zone changes, portals, loading screens and flights.
- Nothing is shown in combat, in instances or while you are on a flight path.
- **At most one warning every 5 minutes** (configurable), across all vendors – walking through a city no longer means one warning after another. Each vendor warns again only after 10 minutes, and a vendor whose arrow you close with a right-click stays quiet for an hour. Vendors you are not interested in can be muted.
- **Pause:** ctrl-click the minimap button (or `/rm pause`) to pause warnings, the arrow and reminders until you ctrl-click again or log in next time. The button turns grey while paused.
- Vendors of the other faction are never reported. Neutral vendors (e.g. Booty Bay) are.
- Merchant's Favor vendors are not part of the warning.

You decide what you are warned about:
- **Focus professions:** only recipes of the professions you picked (also for twinks and resale), plus Limited Supply and your watchlist.
- **Only recipes I can learn** (now or within a few more skill points). Hot recipes that are not bind on pickup still count – they are worth buying to resell.
- **Limited Supply only.**
- Recipes your characters already know are skipped, unless a twink with the profession can still learn them (BoE). Your **watchlist** always counts.

---

## Limited Supply

Many classic vendor recipes are sold in **limited supply**: one copy for the whole realm, then the vendor needs time to restock. These are the ones that sell for the most on the Auction House.

- **Near the vendor:** the warning mentions Limited Supply and when the recipe was last seen in stock.
- **Vendor window open and the recipe in stock:** **"BUY NOW – Limited Supply"** as a raid warning, with a sound, and the item is highlighted in the merchant window.
- The alarm fires for every **BoE** recipe and for **BoP** recipes your character can learn – also when only the skill is still missing, so you can buy it ahead.
- Approximate restock times are included, and every visit is remembered.
- **Vendor panel:** next to the vendor window, RecipeManager lists the recipes worth your attention with status, details and restock time; page through your watched recipes.
- **Automatic purchase** (optional): watched recipes are bought as soon as you open the vendor – up to your maximum price and quantity per visit, recipes you already own subtracted. Bind-on-pickup recipes at most once, and only if your character has the profession and does not know the recipe yet. A warning then lists what was found and bought.
- **Restock reminder:** for a watched recipe you saw sold out, RecipeManager tells you a few minutes before it is expected back – vendor, zone and time – and points the arrow there. No need to camp at the vendor.

---

## Arrow to the vendor

Click the minimap button, pick a recipe in the window, or follow a warning, and an arrow points the way. The vendor name and distance are shown under it, the tooltip lists the recipes and their prices.

- **Click** – target the vendor (the arrow stays where it is)
- **Ctrl + drag** – move the arrow
- **Drag onto an action bar** – places the **RecipeManager macro**
- **Right-click** – hide the arrow ("not now": that vendor stays quiet for an hour)

The **RecipeManager macro** is a single macro that RecipeManager rewrites for the vendor you are heading to (`/targetexact <name>`). Leave it on your bar and it always targets the current vendor, much like the macros of RestedXP.

---

## The window (`/rm`)

### Hot
All vendor recipes for gold, sorted by what reselling the **recipe itself** earns: vendor price, Auction House price after the 5 % cut, margin and age of the price. Filter by profession, *only hot*, *only Limited Supply* or *only learned in Forever*.

- **Hot** – the recipe sells for more than **2×** its vendor price (configurable), confirmed in at least two price snapshots, so a single overpriced listing does not count, and only with a margin of at least **50 silver** (configurable).
- **Gold coin** – *very lucrative*: at least **4×** the vendor price (configurable).

### Recipes
Look up any recipe – vendor, quest, creature loot, chests and containers, world drops (BoE loot recipes for now).

- **Search** across recipe, crafted item, reagents, vendor and zone. Matches in the name are highlighted, other matches are named next to the recipe ("reagent: Crocolisk Meat").
- **Filter menu**: profession ("My characters" picks the professions of all your characters), rank, source (vendor, quest, creature loot, chest or container, world drop), status (not learned, Limited Supply, hot, watchlist) and "only vendors within …" (300 yards or meters).
- Active filters show as **chips** – click one to remove it, or reset all at once.
- **Saved searches**: store any combination of search text and filters and apply it with one click (right-click deletes).
- **Watchlist**: click the star. When a watched Limited Supply recipe was seen in stock (by you or your guild), a notice appears at the top.
- Columns: watchlist, recipe, skill, profession, source / vendor, distance, vendor price, AH price of the recipe, margin, AH price of the crafted item and crafting profit. Every column can be sorted.
- **Details** for the selected recipe: reagents with price (vendor or AH, whichever is cheaper) and how many you own, material cost and crafting profit; all vendors with distance (or "other faction"), Limited Supply restock and last time seen in stock, AH price, margin and sales; which of your characters know the recipe, can learn it or need how many more points.

RecipeManager values the **recipe**. The crafted item's price is shown for information; for serious crafting analysis use TSM, CraftProfit and friends.

### Transactions
Every recipe you buy is followed until it is done: sold on the Auction House (with the real price from the invoice), learned, traded or mailed (with cash on delivery). Filter, totals and history show what your recipe trading actually earns.

### Focus / Settings
- **Focus professions:** pick any primary or secondary profession – also ones your character does not have. Without a focus, RecipeManager uses your own professions automatically.
- **Warnings:** professions, only learnable, Limited Supply only, warning distance, time between warnings, sound, restock reminder.
- **Automatic purchase:** on or off, maximum price and quantity per recipe.
- **Prices:** hot and very lucrative thresholds, minimum margin for hot, choice of Auction House addon.
- **Twinks:** your other characters on the same realm and faction with their professions. Tick a twink and BoE recipes for its professions count for you too (you can mail them).

---

## Profession window: Copilot

A **RecipeManager Copilot** button in the profession window shows every recipe of the profession with its skill-up colours – learn, yellow, green and grey **as WoW Forever has them** (604 recipes differ from Classic) – where to get the ones you do not have yet (trainer, vendor, drop, quest), reagents and prices. Click a colour in the legend to hide or show those recipes, click a recipe for details.

---

## Prices

RecipeManager reads prices from an Auction House addon that shares its data with other addons:

- **Auctionator**
- **Auctioneer** (Forever version)
- **TradeSkillMaster**

No such addon installed? Choose **RecipeScan** in the settings and a button appears in the Auction House. It scans **only the Recipe category** (recipes and profession books) – no full scan, no competition with real Auction House addons. Prices are shared by all characters on the realm. RecipeScan is locked as soon as one of the addons above is installed.

On a fresh server, prices take a few scans to appear. Until then the window shows *no price* instead of a made-up number.

---

## Data

- **QuestieDB** provides recipes, vendors, positions, quest rewards and drops. RecipeManager reads it once at login.
- **Skill-up colours** of all 2,512 recipes come from the WoW Forever client's own data.
- **Players' data:** recipes, reagents, trainers and skill-up colours that players sent from their Forever clients are included (e.g. First Aid's healing potions with their real reagents). Thank you!
- **Limited Supply** information, restock times, base vendor prices and **loot sources with drop chances** come from the CMaNGOS classic database (drop chances are Classic values).
- **Forever-only recipes** and changed vendors are **learned in game**: every vendor visit updates stock, prices and Limited Supply. `/rm export` creates a text with what your client has learned – please send it in so everyone benefits.
- **Trainers and profession windows** are recorded too (costs, skill and level requirements, skill-up colours, reagents). `/rm data` shows what was recorded in your zone and which trainers are still missing.
- **Share data** (settings, or `/rm share`): copy the text into the [data submission form](https://github.com/psappz/RecipeManager/issues/new?template=data-submission.yml) on GitHub. The window explains every step. Game data only – no character, guild or realm names.

---

## Commands

| Command | Action |
|---|---|
| `/rm` | Open or close the window |
| `/rm arrow` | Arrow to the nearest relevant vendor |
| `/rm hide` | Hide the arrow |
| `/rm pause` | Pause or resume warnings |
| `/rm settings` | Open the settings |
| `/rm macro` | Put the RecipeManager macro on the cursor |
| `/rm export` | Export learned vendor data |
| `/rm data` | What the collector recorded; trainers still missing in your zone |
| `/rm share` | Share collected data via GitHub |

Minimap button: **click** = arrow to the nearest vendor, **Shift-click** = window, **Ctrl-click** = pause or resume warnings, **right-click** = settings. The yellow dot means a relevant vendor in your current zone.

---

## Roadmap

### 1.6 – Account & vendor planner
- What do your characters need for their next goals (a new recipe, a rank, a round skill), and where do you get it – in your bags, bank and mail, from a vendor, from a twink or on the Auction House?
- Vendor recipes you need go straight to your watchlist, so warnings, automatic purchase and restock reminders do the rest.
- Works alongside SkillUp Forever: if you use it for levelling routes, RecipeManager does not duplicate it.

### 1.7 – Gathering and synergies
- Mining: a notice when your skill is high enough to learn a smelting recipe that gives points – especially between 140 and 155 – and whether buying ore is cheaper than mining it.
- Synergies between your characters: Mining → Blacksmithing / Engineering, Herbalism → Alchemy and First Aid potions, Skinning → Leatherworking, crafted items → Enchanting; small needs made by a twink when that is clearly cheaper.
- No maps or routes – GatherMate2, GatherLite and TomTom do that better.

---

## Requirements

- WoW Forever
- **Questie with QuestieDB** (QuestieDB must be enabled; the Questie map and tracker are optional)
- Optional: Auctionator, Auctioneer or TradeSkillMaster for prices

## Languages

Works with all Latin-script game clients. Interface texts in English, German, French, Spanish, Italian and Portuguese.

## Known limitations

- Twinks are matched to recipes by name: open the profession window once on every character.
- Automatic purchase is done when you open the vendor yourself – RecipeManager never reopens vendors or buys in the background.
- Crafting profit is only shown where the reagents are known, i.e. for recipes one of your characters already has.
- Merchant's Favor recipes, a fishing water overview and twink recipe books are planned for a later version.

## Feedback

Bugs, wrong vendors or missing Limited Supply recipes: please open an issue on [GitHub](https://github.com/psappz/RecipeManager/issues) and include the output of `/rm export` where it helps.

## License

GPL-3.0. Provided as is, without warranty. Source: [github.com/psappz/RecipeManager](https://github.com/psappz/RecipeManager)
