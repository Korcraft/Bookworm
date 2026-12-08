# Bookworm

A WoW Forever addon for the 40 library books you hand in to the librarians (Garion Wendell in Stormwind's Mage Tower, Owen Thadd in Undercity's Magic Quarter).

**Beta:** works, still being tested.

## What it does

- **Zone alert:** when you enter a zone with a book you still need, you get a message, a sound and the book's spot in chat.
- **Librarian reminder:** reach Stormwind or Undercity carrying books and it tells you which ones to hand in.
- **Map and minimap pins** for the books you still need. The world map shows them on zone maps only; the minimap shows the ones in your zone.
- **Wayfinder compass:** with [Wayfinder](https://github.com/Korcraft/Wayfinder) installed, books also show on its compass HUD.
- **Book list** (`/bw list`): every book with its zone and coordinates, sorted nearest first or by zone level. Zones are coloured by their level for you (blue too low, then green, yellow, orange, red).
- **Knows what you've done:** books you've turned in come from your completed quests (including ones from before you installed it), and books you carry from your bags and bank. Each character is tracked separately.
- **Learns spots:** when you loot a book, it saves exactly where, and uses that from then on.

## Commands

- `/bw` - settings (also under Options > AddOns > Bookworm)
- `/bw list` - the book list
- `/bw zone` - books you still need in this zone
- `/bw debug` - what Bookworm sees right now

## Credits

Book names, zones, places and coordinates come from the [Library book](https://warcraft.wiki.gg/wiki/Library_book) page on warcraft.wiki.gg, used under the [Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/) licence. That data (`FreeBooks.lua`) stays under CC BY-SA 4.0. The rest of the addon is MIT licensed (see `LICENSE`).
