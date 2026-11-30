## RecipeManager 1.5.5

### Vendor panel (new)
A window beside the merchant window lists every recipe of the vendor (watched first, then Limited Supply) with stock or status. Click a recipe for full details: stock and restock time, AH price and margin, reagents with prices, crafting profit and which of your characters can learn it. Watch recipes, page through your watched ones and jump to them in RecipeManager. Button "RecipeManager" above the merchant window shows or hides it.

### Limited Supply in WoW Forever
- Forever removes sold-out Limited Supply recipes from the merchant list. RecipeManager now recognises them as sold out.
- Restock times are measured in game. Sold-out recipes show *"by about"* or *"at the latest about"*; once that time has passed, only when it was last checked (someone else may have bought the restock in between).
- Waiting at a vendor: for watched, very lucrative sold-out recipes RecipeManager reminds you every 90 seconds to open the vendor again (the merchant window does not refresh while open).
- Time spent at each vendor, per visit and in total.

### Automatic purchase
- Covers all watched recipes, Limited Supply or always on sale.
- Buys all missing pieces at once, counts what is already in your bags and bank, and checks the money for all of them.
- Optional target per recipe over all visits ("2 of 5").
- Afterwards one warning per watched recipe found: how many were bought, or why none.
- The vendor panel shows whether it is on and how many of each recipe it will buy.

### Transactions (new tab)
Every recipe you buy is followed until it is finished: sold in the AH (real amount from the mail invoice), learned, traded or mailed to another player (gold or cash on delivery). Passing it to your own bank or AH character keeps it open. Totals, profit and history per purchase.

### Also
- Reagents are known for every recipe, even if none of your characters has the profession (data from LibCrafts-1.0).
- Fixed: RecipeManager missing from the addon list of some Forever installations (now also ships RecipeManager_Camelot.toc).
- Fixed: "Open in RecipeManager" opens the main window; long twink lists in the settings scroll.

Full history: [CHANGELOG.md](https://github.com/psappz/RecipeManager/blob/main/CHANGELOG.md)
