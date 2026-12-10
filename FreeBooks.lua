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
-- Forever spot, that's the main spot and the old one an alternative. Item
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
-- note:  a hint shown in the list and on the pin (in our own words; the
--        directions are from conquestcapped.com's WoW Forever library book guide)
-- town:  the spot is inside this faction's guarded town (Horde or Alliance):
--        the list shows it red for the other faction, whatever the zone level
-- skip:  the note says to skip it: the list shows it in grey
-- underground: the book is down in this cave, crypt or tunnel; x, y is the book
--        itself, entrance = {x, y} the way in (nil = not known yet). Your own
--        /bw entrance saves override it, and so does one learned when you
--        loot the book underground (your last outdoor spot in the zone).

local B = Bookworm
B.BOOKS = {
	-- Eastern Kingdoms
	{n="A Ludite's Guide to Caring for Your Demonic Pet", z=1435, x=61.5, y=22.6, place="Fallow Sanctuary",
		skip=true, note="Probably skip: it's locked in a cage. The key (Rusted Cage Key) is a very rare drop from the Lost Ones nearby, and nobody has found a librarian turn-in for this book on Forever yet, so it may not count."},
	{n="A Mind of Metal",                                  z=1427, x=37.8, y=49.3, place="Tent in Searing Gorge",
		note="Not in a cave: it's on a table under a tent with a Dark Iron dwarf beside it (37.8, 49.6)."},
	{n="A Study of the Light",                             z=1423, x=71.8, y=48.2, place="Light's Hope Chapel", alt={{x=81.7, y=57.8}}},
	{n="A Web of Lies: Debunking Myths and Legends",       z=1417, x=73.6, y=65.2, place="Witherbark Village"},
	{n="Archmage Antonidas: The Unabridged Autobiography", z=1455, x=75.7, y=10.5, place="Hall of Explorers", town="Alliance"},
	{n="Archmage Theocritus's Research Journal",           z=1429, x=65.4, y=70.1, place="Tower of Azora"},
	{n="Ataeric: On Arcane Curiosities",                   z=1421, x=43.4, y=41.2, place="Sepulcher", town="Horde"},
	{n="Basilisks: Should Petrification be Feared?",       z=1434, x=41.4, y=50.9},
	{n="Bewitchments and Glamours",                        z=1436, x=45.4, y=70.5, place="Moonbrook"},
	{n="Conjurer's Codex",                                 z=1419, x=55.3, y=32.2},
	{n="Crimes Against Anatomy",                           z=1431, x=16.7, y=28.5, place="Dawning Wood Catacombs",
		underground="Dawning Wood Catacombs", entrance={x=24, y=35}}, -- east entrance, wiki's Dawning Wood Catacombs page
	{n="Defensive Magics 101",                             z=1416, x=48.5, y=57.6, place="Ruins of Alterac"},
	{n="Goaz Scrolls",                                     z=1437, x=33.6, y=47.9, place="Whelgar's Excavation Site"},
	{n="Magma or Lava?",                                   z=1427, x=34, y=74, place="Below the Center Vault, Blackrock Mountain",
		underground="Blackrock Mountain (outside the dungeons)", entrance={x=34, y=74},
		note="Not in a dungeon. From the Center Vault, pass the summoning stone and go down the chain. Before Lothos Riftwaker, take the doorway on your right and hug the right wall: the book is on the platform ahead (48.4, 63.6 on the Blackrock Mountain map)."},
	{n="Mummies: A Guide to the Unsavory Undead",          z=1418, x=56.7, y=39.9, place="Crypt above the dwarf camp",
		underground="the crypt above the dwarf camp",
		note="Start climbing at 56.0, 45.0 and go up to the small dwarf camp: the crypt is right above it. The book is the Scrolls beside two skeletons inside."},
	{n="Necromancy 101",                                   z=1422, x=69.4, y=72.8, place="Caer Darrow"},
	{n="Rumi of Gnomeregan: The Collected Works",          z=1432, x=35.6, y=48.9, place="Thelsamar", town="Alliance", alt={{z=1436, x=52.7, y=53.8}}},
	{n="Runes of the Sorcerer-Kings",                      z=1432, x=77.5, y=14.1, place="Mo'grosh Stronghold", underground="Mo'grosh Stronghold"}, -- ogre caves (wiki)
	{n="Sanguine Sorcery",                                 z=1435, x=70.1, y=51.8, place="Temple of Atal'Hakkar exterior"},
	{n="Scourge: Undead Menace or Misunderstood?",         z=1423, x=26.6, y=14.9, place="Stratholme exterior", alt={{x=31.2, y=21.0}}},
	{n="Stonewrought Design",                              z=1427, x=34, y=74, place="Center Vault, Blackrock Mountain",
		underground="Blackrock Mountain (outside the dungeons)", entrance={x=34, y=74},
		note="Not in a dungeon. Go to the big Center Vault, then down one floor: the book is on the large platform in the middle of the room, next to Franclorn Forgewright's tomb."},
	{n="The Apothecary's Metaphysical Primer",             z=1420, x=59.5, y=52.3, place="Brill", town="Horde",
		note="Inside the Brill alchemy shop: the Apothecary Society Primer on the shelf next to Apothecary Johaan. Alliance players have to slip past the Brill guards."},
	{n="The Dalaran Digest, Vol. 23",                      z=1421, x=63.5, y=63.1, place="Amber Mill"},
	{n="The Knight and the Lady",                          z=1423, x=47.3, y=42.2, place="Blackwood Lake", alt={{x=54.5, y=51.2}}},
	{n="Undead Potatoes",                                  z=1422, x=38.3, y=54.6, place="Felstone Field"},
	{n="Venomous Journeys",                                z=1425, x=36.0, y=72.8, place="Shadra'Alor",
		note="Not inside a temple: it's behind the half-circle wall at the first pyramid on your left as you enter Shadra'Alor. A troll stands on the wall; if you can't kill it, pull it from the pyramid platform above, then drop onto the wall beside the book and loot it through the wall."},
	-- Kalimdor
	{n="Arcanic Systems Manual",                           z=1413, x=56.3, y=8.8,  place="Sludge Fen"},
	{n="Baxtan: On Destructive Magics",                    z=1413, x=62.7, y=36.3, place="Ratchet"},
	{n="Demons and You",                                   z=1443, x=55.1, y=26.2, place="Thunder Axe Fortress"},
	{n="Everyday Etiquette",                               z=1447, x=20.8, y=62.0, place="Haldarr Encampment"},
	{n="Fury of the Land",                                 z=1442, x=74.4, y=85.7, place="Camp Aparaje"},
	{n="Geomancy: The Stone-Cold Truth",                   z=1441, x=34.4, y=40.1, place="Darkcloud Pinnacle"},
	{n="Ka-Boom!",                                         z=1452, x=60.7, y=37.7, place="Everlook"},
	{n="Legends of the Tidesages",                         z=1446, x=72.6, y=47.8, place="Lost Rigger Cove"},
	{n="Nar'thalas Almanac, Vol. 74",                      z=1439, x=59.6, y=22.2, place="Ruins of Mathystra"},
	{n="Northern Kalimdor - A Comprehensive Guide",        z=1448, x=65.2, y=3.2,  place="Timbermaw Hold", underground="Timbermaw Hold tunnel"},
	{n="RwlRwlRwlRwl!",                                    z=1445, x=57.2, y=20.8, place="Witch Hill"},
	{n="Secrets of the Dreamers",                          z=1413, x=46.0, y=36.5, place="Wailing Caverns exterior", underground="Wailing Caverns outer cave"},
	{n="The Lessons of Ta'zo",                             z=1454, x=38.7, y=78.4, place="Valley of Spirits", town="Horde"},
	{n="The Liminal and the Arcane",                       z=1444, x=50.6, y=15.7, place="Jademir Lake"},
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
