#!/usr/bin/env python3
"""Generate Data/RecipeReagents.lua (recipe item -> reagents) from LibCrafts-1.0 (MIT, refaim).
Usage: git clone https://github.com/refaim/LibCrafts-1.0 /tmp/lc && python3 tools/gen_recipe_reagents.py /tmp/lc"""
import re, sys, glob, os
src = sys.argv[1]
out = {}
for f in sorted(glob.glob(os.path.join(src, 'Professions', '*.lua'))):
    text = open(f, encoding='utf-8').read()
    for block in re.split(r'\nmodule:NewCraft\(', text)[1:]:
        block = block.split(':Save()')[0]
        recipes = re.findall(r':AddRecipe\((\d+)', block)
        rea = re.findall(r':AddReagent\((\d+),\s*(\d+)\)', block)
        if not rea:
            continue
        for r in recipes:
            out[int(r)] = [(int(a), int(b)) for a, b in rea]
lines = ['-- Generated from LibCrafts-1.0 (MIT, Copyright (c) 2024 Roman Kharitonov) by tools/gen_recipe_reagents.py',
         '-- recipe item -> { reagentItemID, count, reagentItemID, count, ... }',
         'local _, ns = ...', 'ns.RecipeReagents = {']
for k in sorted(out):
    lines.append('  [%d] = { %s },' % (k, ', '.join('%d, %d' % x for x in out[k])))
lines.append('}')
open(os.path.join(os.path.dirname(__file__), '..', 'Data', 'RecipeReagents.lua'), 'w').write('\n'.join(lines) + '\n')
print(len(out), 'recipes')
