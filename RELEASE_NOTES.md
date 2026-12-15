## RecipeManager 1.5.8

### Fewer, better warnings
- **Focus professions are strict:** with focus professions selected, warnings and the arrow only come for those professions (also for twinks and resale), plus Limited Supply and your watchlist.
- **At most one warning every n minutes** (settings, default 5), across all vendors – the arrow no longer keeps popping up while you walk through a city.
- **Right-click on the arrow** now means "not now": that vendor stays quiet for an hour.
- **Pause:** ctrl-click the minimap icon (or `/rm pause`) to pause warnings, the arrow and restock reminders until you ctrl-click again or log in next time. The icon turns grey while paused.

### Known recipes
- **Fixed:** recipes you already learned could be shown as learnable (e.g. Smoked Sagefish). A recipe now counts as known if your learned recipes or the tooltip say so, and an incomplete tooltip is never remembered.
- A recipe you know still counts when one of your twinks with that profession can learn it (bind on equip); twinks who already know it are no longer suggested.
- Hot recipes that are not bind on pickup still count with "only recipes I can learn" – they are worth reselling.
- Recipes on your **watchlist** (also used by the automatic purchase) always get the warning and the arrow; bind-on-pickup ones only while your character can still learn them.

Thanks to everyone who sent feedback on CurseForge!

Full history: [CHANGELOG.md](https://github.com/psappz/RecipeManager/blob/main/CHANGELOG.md)
