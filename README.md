# Bookworm

A WoW Forever addon for the library books (38 for each faction: four of the 40 are one faction only) you hand in to the librarians (Garion Wendell in Stormwind's Mage Tower, Owen Thadd in Undercity's Magic Quarter).

## What it does

- **Zone alert:** when you enter a zone with a book you still need, you get an on-screen message, a sound and the same line in chat (`/bw zone` lists the spots and directions).
- **Librarian reminder:** reach Stormwind or Undercity carrying books and it tells you which ones to hand in.
- **Map and minimap pins** for the books you still need. The world map shows them on zone maps only; the minimap shows the ones in your zone.
- **Wayfinder compass:** with [Wayfinder](https://github.com/Korcraft/Wayfinder) installed, books also show on its compass HUD.
- **Book list** (`/bw list`): every book with its zone and coordinates, sorted nearest first or by zone level. Zones are coloured by their level for you (blue too low, then green, yellow, orange, red). Drag it anywhere: when a game window (gossip, flight map, vendor) opens over it, it steps aside and comes back when that closes.
- **Knows what you've done:** books you've turned in come from your completed quests (including ones from before you installed it), and books you carry from your bags and bank. Each character is tracked separately.
- **Learns spots:** when you loot a book, it saves exactly where, and uses that from then on.
- **Your librarian on the map:** carrying a book in Stormwind or Undercity, the librarian shows on the map, minimap and compass, with his face as the icon.
- **Underground books:** books down in a cave, crypt or tunnel say so in the list, with the entrance coordinates and the book's own spot. Outside, the pin points at the entrance and its tooltip says so; inside, it points at the book. Loot one underground and Bookworm learns the entrance from where you last stood outside.
- **Rewards tab:** the rewards at 10, 20, 25 and 35 books, as real items: mouse over for stats, Ctrl+click to try one on, Shift+click to link it.
- **Found books stay on the maps in green** (in your bags or turned in), under the ones you still need. Switch it off in /bw to hide them.
- **Ignore list:** click Ignore on a book you don't want and it leaves the list, map and compass for the Ignored tab, where Restore brings it back.
- **Directions for tricky books:** books with extra directions get an **Info** button in the list. Hover for the directions, or click to keep them open in a small window while you walk there (a crypt up a hill, a book behind a troll-guarded wall, a caged book that's probably not worth it).

## Commands

- `/bw` - settings (also under Options > AddOns > Bookworm)
- `/bw list` - the book list
- `/bw zone` - books you still need in this zone, with their spots and directions
- `/bw debug` - what Bookworm sees right now
- `/bw entrance` - stand at a cave entrance to save it as the way in to the nearest book (`/bw entrance clear` to forget it)

## Credits

Book names, zones, places, coordinates, librarians and rewards come from [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Library_book), used under the [Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/) licence. That data (`FreeBooks.lua`) stays under CC BY-SA 4.0. The rest of the addon is MIT licensed (see `LICENSE`).

The directions for hard-to-find books (the caged book, the Badlands crypt, the Blackrock Mountain books, Shadra'Alor, Brill, Mathystra and others) are written in our own words from [Conquest Capped's WoW Forever library book guide](https://conquestcapped.com/guides/wow-forever/wow-forever-library-books/).
