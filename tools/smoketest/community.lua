-- Community data (players' Forever exports): reagents by product and profession, trainer recipes.
local RM = ns.RM
RM.db = RM.db or {} RM.db.reagents = {}
RM.Data.recipes = { [9001] = { product = 118, skillLine = 129 }, [9002] = { product = 118, skillLine = 171 } }
local fa = RM.Data:Reagents(9001)
expect(fa and fa[2678] == 1, "First Aid healing potion: Forever reagents not used")
local al = RM.Data:Reagents(9002)
expect(not (al and al[2678]), "Alchemy recipe got First Aid reagents")
local c = RM.Data:CommunityCraftBySpell(1244431)
expect(c and c.out == 118 and c.line == 129, "craft by spell missing")
expect(ns.Community.trainerItems[279950] and ns.Community.trainerItems[279950][2] == 20, "Reagent Bot trainer recipe missing")
return Done("community ok")
