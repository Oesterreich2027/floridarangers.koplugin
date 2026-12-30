# Florida Rangers (KOReader plugin)

A small team RPG in the style of late-80s computer role-playing games, set in
a ruined Florida in 2087. Lead four rangers across a tile map of the state,
visit settlements, and fight turn-based battles.

## Install
Copy the `floridarangers.koplugin` folder into `koreader/plugins/` and restart
KOReader. Start it from **Tools → Florida Rangers (game)**. You can also map it
to a gesture: the action is called "Play Florida Rangers".

## How to play
- **Walk:** tap any tile on the map and the team walks towards it. Swipes and arrow
  keys move one tile. Water and the northern Fence block the way.
- **Towns:** walk onto a settlement (house icon) to enter it. Towns heal, sell
  gear and hand out rumors that mark new places on your map.
- **Fights:** tap a ranger to cycle their order (attack a group, use a medkit,
  defend), then tap **FIGHT**. Melee fighters wait until enemies close to 10 ft.
  Guns use shared ammo. **Auto orders** resets everyone to attack.
- **Camp:** rest in the wild to heal (you may be attacked at night).
- **Florida:** the overview map shows where you've been and the places you know.
- **Cities:** Tampa, St. Petersburg, Orlando, Gainesville, Tallahassee and Miami
  have their own street maps. Choose **Enter the city** at the town, walk the
  streets to landmarks (pins), and leave through an Exit or with **Leave city**.
  The Giant Wheel in Orlando and the Paynes Prairie tower in Gainesville reveal
  the whole city map.
- **Forts:** Fort Lauderdale (Yacht Fort), Apalachicola (Oyster Fort), the stilt
  fort in Lake Okeechobee, the Muschelburg on Sanibel and the Mar-a-Lago estate
  on Palm Beach each have healers,
  shops and rumors. Mar-a-Lago is guarded: you need a password to get in.
- **Heavy enemies:** armor plating soaks up light weapons, and the hardest hits
  are only bearable in good armor. Some machines have hulls that ordinary guns
  can't damage at all.
- **Animation:** location pictures move slowly (about one frame per second,
  refreshing only the picture). Fights stay still. Animation pauses after
  about 15 seconds without a tap. Turn it on or off on the **Team** screen.
- **Saving:** the game autosaves whenever you enter a place and when you quit.
  **Save** on the map saves at any time.

## Title screen
The four rangers in front of a ruined skyline and a gator swamp. **Start**
carries on with your saved game, or begins a new one if there is none;
**New game** always starts over. The picture is drawn when the game opens
(a second or two on older Kindles) and freed once you are playing.

## Goal of the demo
Something at Cape Canaveral is jamming every radio in Florida. Get a keycard
from the Orlando ruins, report back to the Captain in Tampa, follow the lead you
get there, then shut the jammer down. Optional: the Daytona
Speedway gang, the Tallahassee capitol vault, the Key West lighthouse and the
Gator Shrine in the Everglades, plus 14 city and fort battles such as the
Gasparilla pirates in Tampa's stadium, the Captain's cruise ship in Miami and
the giant gar of Lake Okeechobee.

The save file is `settings/floridarangers.lua` in your KOReader folder.
Delete it to start completely fresh.

## Credits
Fonts, both used under the SIL Open Font License 1.1 (licences in `fonts/`):
- Title lettering: Anton by the Anton Project Authors (`fonts/OFL-Anton.txt`)
- Buttons: Rubik Distressed by the Rubik Filtered Project Authors
  (`fonts/OFL-RubikDistressed.txt`)

If a font file is missing, the game falls back to KOReader's normal UI font.

## Licence
AGPL-3.0, like KOReader: see [LICENSE](LICENSE).
