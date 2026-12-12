## RecipeManager 1.5.6

### Faster
- **Recipe tab** about four times faster while you search or items load.
- **Vendor check** (every 5 s) does almost nothing as long as nothing changes, and nothing at all in combat, on a flight path or in an instance.
- **Profession window** and **Auctionator scans**: bursts of updates are bundled.

### Skill-up colours from WoW Forever
Yellow, green and grey of all 2,512 recipes now come from the Forever client's own data. Forever changed them for 604 recipes compared with Classic.

### Restock reminder (new)
A few minutes before a watched Limited Supply recipe you saw sold out is expected back, a warning shows vendor, zone and time, and the arrow points there. Once per restock; you go there and open the vendor yourself. Settings: "Restock reminder".

### Forever data from players
Recipes and trainer data sent by players from their WoW Forever clients are included now, e.g. First Aid's healing potions with their real reagents and trainer recipes of trainers you have not visited yet. Thanks to khelbenlaforge and eniac1986! Send yours via settings, "Share data".

### Fixed
- Bind-on-pickup confirmation closes with the vendor window and only buys the same recipe at the same vendor.
- Recipes whose data the game had not loaded yet no longer count as sold out or bind on equip; the automatic purchase waits until the binding is known.
- Two equal AH sales are both recorded in Transactions.
- Item tooltip shows the vendor's zone again; a tooltip error is reported once instead of failing silently.

Full history: [CHANGELOG.md](https://github.com/psappz/RecipeManager/blob/main/CHANGELOG.md)
