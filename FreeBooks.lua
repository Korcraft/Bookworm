-- Bookworm: FreeBooks.lua
-- The 40 library books of WoW Forever, turned in to Garion Wendell (Stormwind,
-- Mage Tower) or Owen Thadd (Undercity, Magic Quarter).
--
-- Book names, zones, places and coordinates: warcraft.wiki.gg, "Library book"
-- (https://warcraft.wiki.gg/wiki/Library_book, edited 2026-11-23), under the
-- Creative Commons Attribution-ShareAlike 4.0 licence
-- (https://creativecommons.org/licenses/by-sa/4.0/). Reformatted for Bookworm;
-- zones are given as the game's standard uiMapIDs. This data file stays under
-- CC BY-SA 4.0.
--
-- The wiki's coordinates are mostly from Season of Discovery; where it lists a
-- Forever spot, only that one is used. Those are on Forever's own map of the
-- zone (Eastern Plaguelands is redrawn), so the old pair is the same place on
-- the old map, not a second spot, and would put a stray pin on ours. Item
-- and quest IDs aren't listed there: Bookworm learns them in game.
--
-- n:     book name, exactly as the wiki spells it
-- z:     uiMapID of the zone; x, y in map percent (nil = no spot known)
-- place: the wiki's location text
-- alt:   other spots {z = (optional), x, y}; any one counts
-- dungeon: the book is inside this dungeon; x, y is then the way in and the
--        list says "In Dungeon" instead of coordinates (none use it now: the
--        two Blackrock Mountain books are in the open mountain, outside the
--        instances, per the Conquest Capped guide; their x, y is where the
--        path in starts in Searing Gorge, from the wiki's Blackrock Mountain page)
-- note:  a hint behind the list's Info button and on the pin tooltip (in our own words; the
--        directions are from conquestcapped.com's WoW Forever library book guide)
-- town:  the spot is inside this faction's guarded town (Horde or Alliance):
--        the list shows it red for the other faction, whatever the zone level
-- faction: only this faction can get the book (the Conquest Capped guide marks
--        it so); Bookworm drops it for the other faction at login, so they
--        count out of 38
-- skip:  why it's probably not worth doing; shown right by the book (list row,
--        pin, zone alert), and the list shows it in grey. note stays for
--        where it is and how to get it
-- unobtainable: with skip, the label says "Unobtainable on Forever" instead of
--        "Probably skip"
-- cont:  the book's spot given on the continent map {z, x, y} (caves with no map
--        of their own); turned into zone coordinates at login, x, y is the fallback
-- underground: the book is down in this cave, crypt or tunnel; x, y is the book
--        itself, entrance = {x, y} the way in (nil = not known yet). Your own
--        /bw entrance saves override it, and so does one learned when you
--        loot the book underground (your last outdoor spot in the zone).
--        While you're outdoors the pin sits on the entrance and says so; the
--        list and tooltips give the book's own spot as well.
-- at:    the book's spot on the cave's own map {map = name, x, y}, for caves
--        where x, y can only be the way in (Blackrock Mountain). Shown as text.
--        An underground book whose x, y equals its entrance and has no at
--        says its spot isn't known yet (Bookworm saves it when you loot it).

local B = Bookworm
B.BOOKS = {
	-- Eastern Kingdoms
	{n="A Ludite's Guide to Caring for Your Demonic Pet", z=1435, x=61.5, y=22.6, place="Fallow Sanctuary",
		skip="the cage key is a very rare drop, and no turn-in for it has been found on Forever",
		note="Locked in a cage. The key (Rusted Cage Key) drops from the Lost Ones nearby."},
	{n="A Mind of Metal",                                  z=1427, x=37.8, y=49.3, place="Tent in Searing Gorge",
		note="Not in a cave: it's on a table under a tent with a Dark Iron dwarf beside it (37.8, 49.6)."},
	{n="A Study of the Light",                             z=1423, x=71.8, y=48.2, place="Light's Hope Chapel",
		note="Inside the chapel, at the back on the left."},
	{n="A Web of Lies: Debunking Myths and Legends",       z=1417, x=73.6, y=65.2, place="Witherbark Village",
		note="The Scrolls outside a tent, towards the hut. To avoid the trolls, stand inside the tent right behind them, zoom in and loot through the tent wall."},
	{n="Archmage Antonidas: The Unabridged Autobiography", z=1455, x=75.7, y=10.5, place="Hall of Explorers", town="Alliance", faction="Alliance",
		note="The Library Book on the big table in the middle of the Hall of Explorers. If bodies are lying on the table, turn your camera until you can click it."},
	{n="Archmage Theocritus's Research Journal",           z=1429, x=65.4, y=70.1, place="Tower of Azora", faction="Alliance",
		note="About halfway up the Tower of Azora: the Library Book on a table."},
	{n="Ataeric: On Arcane Curiosities",                   z=1421, x=43.4, y=41.2, place="Sepulcher", town="Horde", faction="Horde",
		note="Inside the tomb at the Sepulcher: the Arcane Secrets on the table near Sebastian Meloche."},
	{n="Basilisks: Should Petrification be Feared?",       z=1434, x=41.4, y=50.9,
		note="Crystalvein Mine: the Research Notes on the wooden platform to the right of the cave entrance."},
	{n="Bewitchments and Glamours",                        z=1436, x=45.4, y=70.5, place="Moonbrook",
		note="Come into Moonbrook from the east and go into the first house on the left: the Spellbook on the bookshelf."},
	{n="Conjurer's Codex",                                 z=1419, x=55.3, y=32.2,
		note="Out in the open in the north of the zone, between Dreadmaul Hold and Nethergarde Keep."},
	{n="Crimes Against Anatomy",                           z=1431, x=16.7, y=28.5, place="Dawning Wood Catacombs",
		underground="Dawning Wood Catacombs", -- no entrance: the guide says the west one, spot not known yet (learned when you loot it)
		note="Go in through the westernmost crypt entrance and follow the stairs to the very end: the Spellbook on the bench. The crypt is full of high-level mobs."},
	{n="Defensive Magics 101",                             z=1416, x=48.5, y=57.6, place="Ruins of Alterac",
		note="In the first tower you reach in the ogre fortress (come in from the Tarren Mill or Strahnbrad side): the Manual inside. A level 40 ogre guards the room; if you can't kill it, wait in the corner behind the box until it walks to the stairs."},
	{n="Goaz Scrolls",                                     z=1437, x=33.6, y=47.9, place="Whelgar's Excavation Site",
		note="Hug the right side as you go in and go down to the lowest level of the dig: the Scrolls are inside an urn."},
	{n="Magma or Lava?",                                   z=1427, x=34, y=74, place="Below the Center Vault, Blackrock Mountain",
		underground="Blackrock Mountain (outside the dungeons)", entrance={x=34, y=74}, at={map="Blackrock Mountain", x=48.4, y=63.6},
		note="Not in a dungeon. Same start as Stonewrought Design: from the summoning stone, go through the door on the right of the lobby and down the ramp into the Molten Span. Turn left, get on the chain and turn right. On the middle platform, take one of the doorways and run down a few flights of stairs to the tomb room. Carry on through that room and out to the spiral ramp on the outside of the inner platform. Follow the ramp down until you reach a chain, and go down the chain. At the bottom, to the left of the building, go up the half flight of stairs, turn right straight away, then left inside the room. Go down the small ramp and straight ahead: the book is on the floor by a lantern fire (48.4, 63.6 on the Blackrock Mountain map). A level 48 elite may be nearby and can pull you."},
	{n="Mummies: A Guide to the Unsavory Undead",          z=1418, x=56.7, y=39.9, place="Crypt above the dwarf camp",
		underground="the crypt above the dwarf camp",
		note="Start climbing at 56.0, 45.0 and go up to the small dwarf camp: the crypt is right above it. The book is the Scrolls beside two skeletons inside."},
	{n="Necromancy 101",                                   z=1422, x=69.4, y=72.8, place="Caer Darrow",
		note="Go into the main Scholomance building on Caer Darrow, turn right and take every staircase up: it's on a table in the room at the very top. Outside the instance, nothing guards it."},
	{n="Rumi of Gnomeregan: The Collected Works",          z=1432, x=35.6, y=48.9, place="Thelsamar", town="Alliance", alt={{z=1436, x=52.7, y=53.8}},
		note="Thelsamar: upstairs in the inn, the Gnomish Tome. Or Westfall: on a table behind the innkeeper in the Sentinel Hill inn, and you can loot it through the wall from outside."},
	{n="Runes of the Sorcerer-Kings",                      z=1432, x=77.5, y=14.1, place="Mo'grosh Stronghold", underground="Mo'grosh Stronghold",
		note="In the ogre cave take the left path with the two ogres, not the main tunnel on the right: the Scrolls."}, -- ogre caves (wiki)
	{n="Sanguine Sorcery",                                 z=1435, x=70.1, y=51.8, place="Temple of Atal'Hakkar exterior",
		note="Climb onto the top level of the temple: the book is in a small dip on the back side. Standing up there, your coordinates may read about 56.3, 76.2."},
	{n="Scourge: Undead Menace or Misunderstood?",         z=1423, x=26.6, y=14.9, place="Stratholme exterior",
		note="On a table by the gibbets on the right, before the bridge to the Stratholme entrance (outside the instance). Two Crypt Walkers stand right by it, so it's hard solo."},
	{n="Stonewrought Design",                              z=1427, x=34, y=74, place="Center Vault, Blackrock Mountain",
		underground="Blackrock Mountain (outside the dungeons)", entrance={x=34, y=74},
		note="Not in a dungeon. From the summoning stone, go through the door on the right of the lobby and down the ramp into the Molten Span (the big chamber). Turn left, get on the chain and turn right. On the middle platform, take one of the doorways and run down a few flights of stairs: the book is on the tomb in the middle of the room (Franclorn Forgewright's)."},
	{n="The Apothecary's Metaphysical Primer",             z=1420, x=59.5, y=52.3, place="Brill", town="Horde",
		note="Inside the Brill alchemy shop: the Apothecary Society Primer on the shelf next to Apothecary Johaan. Alliance players have to slip past the Brill guards."},
	{n="The Dalaran Digest, Vol. 23",                      z=1421, x=63.5, y=63.1, place="Amber Mill",
		note="In the main hall of Amber Mill: the Dalaran Digest on the bookshelf in the northeast corner. The Amber Mill people are neutral to Alliance and won't attack."},
	{n="The Knight and the Lady",                          z=1423, x=47.3, y=42.2, place="Blackwood Lake",
		note="In the burnt-down house by the lake. Bats patrol it: wait until they're at their furthest, then loot."},
	{n="Undead Potatoes",                                  z=1422, x=38.3, y=54.6, place="Felstone Field",
		note="Upstairs in Janice Felstone's farmhouse next to the barn, at the top of the stairs. Undead all around and one guards the book, so clear a path."},
	{n="Venomous Journeys",                                z=1425, x=36.0, y=72.8, place="Shadra'Alor",
		note="Not inside a temple: it's behind the half-circle wall at the first pyramid on your left as you enter Shadra'Alor. A troll stands on the wall; if you can't kill it, pull it from the pyramid platform above, then drop onto the wall beside the book and loot it through the wall."},
	-- Kalimdor
	{n="Arcanic Systems Manual",                           z=1413, x=56.3, y=8.8,  place="Sludge Fen",
		note="Climb to the control room at the top of the oil rig: the Manual on a chair."},
	{n="Baxtan: On Destructive Magics",                    z=1413, x=62.7, y=36.3, place="Ratchet",
		note="Inside the engineering building: the Goblin Tome next to Gazlowe."},
	{n="Demons and You",                                   z=1443, x=55.1, y=26.2, place="Thunder Axe Fortress",
		note="In the large building in the inner ring of the fortress: the Mysterious Book on a bench against the wall. The room is full of casters, so it's hard below level 30."},
	{n="Everyday Etiquette",                               z=1447, x=20.8, y=62.0, place="Haldarr Encampment",
		note="North of the flight path towards the ruins: on a crate beside a hut in the Haldarr Encampment."},
	{n="Fury of the Land",                                 z=1442, x=74.4, y=85.7, place="Camp Aparaje",
		note="In the tent next to the big totem on the east side of the camp: the Scrolls on top of a barrel."},
	{n="Geomancy: The Stone-Cold Truth",                   z=1441, x=34.4, y=40.1, place="Darkcloud Pinnacle",
		note="Start climbing at 31.0, 37.0 and follow the ramps and rope bridges up: the Scrolls on the left side of the largest hut. One guard inside, a few outside."},
	{n="Ka-Boom!",                                         z=1452, x=60.7, y=37.7, place="Everlook",
		note="In the alchemy building in Everlook: on the shelf behind Evie Whirlbrew."},
	{n="Legends of the Tidesages",                         z=1446, x=72.6, y=47.8, place="Lost Rigger Cove",
		note="In the pirate camp, the middle one of the three main buildings: on the bookshelf."},
	{n="Nar'thalas Almanac, Vol. 74",                      z=1439, x=59.6, y=22.2, place="Ruins of Mathystra",
		note="Go down the stairs inside the ruins and stop on the third landing, before the flooded bottom floor: the book is the Scrolls there."},
	{n="Northern Kalimdor - A Comprehensive Guide",        z=1448, x=65.2, y=3.2,  place="Timbermaw Hold", underground="Timbermaw Hold tunnel",
		note="Go into the Timbermaw Hold tunnel from Felwood. Right before the bridge, turn right: the book is on the cliff edge. Lots of level 53+ mobs are packed in around it."},
	{n="RwlRwlRwlRwl!",                                    z=1445, x=57.2, y=20.8, place="Witch Hill",
		note="On the eastern edge of the murloc camp: the Waterlogged Book on the ground."},
	{n="Secrets of the Dreamers",                          z=1413, x=46.0, y=36.5, place="Wailing Caverns exterior", underground="Wailing Caverns outer cave",
		entrance={x=46.0, y=36.5}, cont={z=1414, x=52.8, y=54.7},
		note="Go into the cave at Lushwater Oasis that leads to Wailing Caverns and walk to the Cavern of Mists, the last room before the dungeon portal (52.8, 54.7 on the Kalimdor map, which is what your map shows in that cave). Loot the scrolls there. You don't need to enter the dungeon."},
	{n="The Lessons of Ta'zo",                             z=1454, x=38.7, y=78.4, place="Valley of Spirits", town="Horde", faction="Horde",
		note="Click the large tablet just before the Darkbriar Lodge sign to trace the Ta'zo mural: that gives you the book."},
	{n="The Liminal and the Arcane",                       z=1444, x=50.6, y=15.7, place="Jademir Lake",
		unobtainable=true, skip="nobody has found this book on Forever, and its quest seems to have been removed"},
}

-- Where the books are handed in, by faction (warcraft.wiki.gg, "Garion Wendell"
-- and "Owen Thadd", CC BY-SA 4.0). npc: creature ID, for his face. Your own
-- hand-in spot (saved when you talk to him) overrides x, y.
B.LIBRARIANS = {
	Alliance = { name = "Garion Wendell", npc = 211033, z = 1453, x = 37.8, y = 80.2,
		place = "Wizard's Sanctum, Mage Quarter (top of the tower)" },
	Horde = { name = "Owen Thadd", npc = 211022, z = 1458, x = 73.5, y = 33.5,
		place = "Magic Quarter" },
}

-- Milestone rewards: a quest from your librarian once you've handed in this
-- many books in all (choose one item). Quest names, items and item IDs:
-- warcraft.wiki.gg ("Library book", "Garion Wendell" and each item's page).
-- quest: its ID where known, to tell whether you've claimed it.
B.REWARDS = {
	{ books = 10, name = "Friend of the Library",
		items = { { id = 277203, name = "Scholarly Pendant" }, { id = 277204, name = "Erudite's Amulet" } } },
	{ books = 20, name = "Greater Friend of the Library", quest = 79536,
		items = { { id = 281634, name = "Field Researcher's Loop" }, { id = 281635, name = "Philanthropist's Ring" } } },
	{ books = 25, name = "Greater Friend of the Library", quest = 82208,
		items = { { id = 277254, name = "Truthseeker's Bow" }, { id = 277258, name = "Crest of Elucidation" },
			{ id = 277260, name = "Researcher's Night Light" } } },
	{ books = 35, name = "Greater Friend of the Library", quest = 84394,
		items = { { id = 281637, name = "Antique Bulwark" }, { id = 277202, name = "Artifact Seeker's Pendant" },
			{ id = 281636, name = "Museum Keeper's Chain" } } },
}
