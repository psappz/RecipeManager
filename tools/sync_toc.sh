#!/bin/sh
# The WoW Forever client of some players only lists addons with a RecipeManager_Camelot.toc.
# Keep it identical to RecipeManager.toc (run before every release).
cd "$(dirname "$0")/.." && cp RecipeManager.toc RecipeManager_Camelot.toc && echo "RecipeManager_Camelot.toc synced"
