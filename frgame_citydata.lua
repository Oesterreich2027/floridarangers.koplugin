-- Florida Rangers: content for the walkable city maps and the new forts.
-- Merged into frgame_data by the engine.

local C = {}

------------------------------------------------------------------------
-- City terrain
------------------------------------------------------------------------
C.city_terrain = {
    ["~"] = { name = "Bay", pass = false },
    ["-"] = { name = "Water", pass = false },
    ["="] = { name = "Street", pass = true, enc = 0.035, tbl = "street" },
    ["B"] = { name = "Bridge", pass = true, enc = 0.03, tbl = "street" },
    ["H"] = { name = "Buildings", pass = false },
    ["R"] = { name = "Rubble", pass = true, enc = 0.08, tbl = "rubble" },
    ["P"] = { name = "Park", pass = true, enc = 0.05, tbl = "park" },
    ["T"] = { name = "Woods", pass = true, enc = 0.06, tbl = "park" },
    [":"] = { name = "Beach", pass = true, enc = 0.04, tbl = "beach" },
    [","] = { name = "Prairie", pass = true, enc = 0.07, tbl = "prairie" },
    ["."] = { name = "Plaza", pass = true, enc = 0.02, tbl = "street" },
    ["E"] = { name = "City limits", pass = true },
}

C.city_blocked = {
    ["~"] = "The bay blocks the way.",
    ["-"] = "Water blocks the way.",
    ["H"] = "Collapsed buildings block the way. Use the streets.",
}

-- { enemy, weight, minimum tier }
local function t(list) return list end

-- foes that can turn up anywhere in any city, on top of the local tables
C.city_everywhere = { { "zombies", 2, 1 }, { "cannibals", 2, 1 } }
C.city_tables = {
    default = {
        street  = t{ { "rats", 3, 1 }, { "dogs", 3, 1 }, { "scavs", 3, 1 }, { "raiders", 3, 1 }, { "drones", 2, 2 } },
        rubble  = t{ { "rats", 4, 1 }, { "scavs", 3, 1 }, { "drones", 3, 1 }, { "crawlers", 2, 2 }, { "iguanas", 2, 1, "south" } },
        park    = t{ { "dogs", 4, 1 }, { "rats", 2, 1 }, { "pythons", 2, 1 }, { "cultists", 2, 2 }, { "iguanas", 3, 1, "south" } },
        beach   = t{ { "scavs", 3, 1 }, { "pelicans", 4, 1 } },
        prairie = t{ { "bison", 3, 1 }, { "skeeters", 4, 1 }, { "gators", 2, 1 } },
    },
    tampa = {
        street = t{ { "chickens", 4, 1 }, { "pirates", 4, 1 }, { "dogs", 2, 1 }, { "raiders", 2, 1 } },
        rubble = t{ { "rats", 3, 1 }, { "pirates", 3, 1 }, { "drones", 2, 1 } },
    },
    stpete = {
        street = t{ { "pelicans", 3, 1 }, { "scavs", 3, 1 }, { "cultists", 2, 1 }, { "dogs", 2, 1 } },
        beach  = t{ { "pelicans", 5, 1 }, { "scavs", 3, 1 } },
        park   = t{ { "dogs", 4, 1 }, { "rats", 2, 1 }, { "pythons", 2, 1 }, { "cultists", 2, 2 } },
        rubble = t{ { "rats", 4, 1 }, { "scavs", 3, 1 }, { "drones", 3, 1 }, { "crawlers", 2, 2 } },
    },
    orlando = {
        street = t{ { "looters", 5, 1 }, { "raiders", 3, 1 }, { "dogs", 2, 1 } },
        park   = t{ { "swans", 4, 1 }, { "looters", 2, 1 }, { "gators", 2, 1 } },
        rubble = t{ { "looters", 3, 1 }, { "drones", 3, 1 }, { "rats", 2, 1 } },
    },
    gainesville = {
        park   = t{ { "bats", 4, 1 }, { "gators", 2, 1 }, { "dogs", 2, 1 } },
        street = t{ { "dogs", 3, 1 }, { "scavs", 3, 1 }, { "bats", 2, 1 } },
    },
    tallahassee = {
        park   = t{ { "pythons", 3, 1 }, { "cultists", 3, 1 }, { "dogs", 2, 1 } },
        street = t{ { "gunrunners", 2, 2 }, { "raiders", 3, 1 }, { "dogs", 3, 1 } },
    },
    miami = {
        street = t{ { "smugglers", 4, 1 }, { "dogs", 2, 1 }, { "raiders", 2, 1 }, { "iguanas", 3, 1, "south" } },
        beach  = t{ { "smugglers", 3, 1 }, { "pelicans", 3, 1 }, { "iguanas", 3, 1, "south" } },
        rubble = t{ { "smugglers", 3, 1 }, { "drones", 3, 1 }, { "iguanas", 2, 1, "south" } },
    },
}

------------------------------------------------------------------------
-- New enemies and gear
------------------------------------------------------------------------
C.enemies = {
    zombies   = { name = "Californian Zombie", plural = "Californian Zombies", sprite = "zombie",
                  appear = "shamble out of the ruins",
                  hp = 16, hit = 45, dmg = { 1, 8, 1 }, ac = 0, xp = 18, n = { 3, 7 }, speed = 10, scrap = { 0, 2 } },
    cannibals = { name = "New York Cannibal", plural = "New York Cannibals", sprite = "cannibal",
                  appear = "creep out of the alleys",
                  hp = 13, hit = 50, dmg = { 1, 8, 2 }, ac = 1, xp = 24, n = { 2, 5 }, speed = 20, scrap = { 2, 6 } },
    chickens  = { name = "Feral Chicken", plural = "Feral Chickens", sprite = "chicken",
                  hp = 3, hit = 40, dmg = { 1, 3, 0 }, ac = 0, xp = 3, n = { 4, 9 }, speed = 30, scrap = { 0, 0 } },
    dogs      = { name = "Feral Dog", plural = "Feral Dogs", sprite = "dog",
                  hp = 8, hit = 50, dmg = { 1, 6, 0 }, ac = 0, xp = 9, n = { 3, 6 }, speed = 40, scrap = { 0, 0 } },
    pelicans  = { name = "Feral Pelican", plural = "Feral Pelicans", sprite = "pelican",
                  hp = 6, hit = 45, dmg = { 1, 6, 0 }, ac = 0, xp = 8, n = { 3, 7 }, speed = 40, scrap = { 0, 1 } },
    swans     = { name = "Mutant Swan", plural = "Mutant Swans", sprite = "swan",
                  hp = 9, hit = 50, dmg = { 1, 6, 1 }, ac = 1, xp = 12, n = { 2, 5 }, speed = 30, scrap = { 0, 0 } },
    bats      = { name = "Bat Swarm", plural = "Bat Swarms", sprite = "bat",
                  hp = 5, hit = 55, dmg = { 1, 4, 0 }, ac = 2, xp = 7, n = { 4, 9 }, speed = 40, scrap = { 0, 0 } },
    bison     = { name = "Prairie Bison", plural = "Prairie Bison", sprite = "bison",
                  hp = 28, hit = 50, dmg = { 2, 6, 2 }, ac = 1, xp = 45, n = { 1, 3 }, speed = 30, scrap = { 0, 0 } },
    pirates   = { name = "Krewe Pirate", plural = "Krewe Pirates", sprite = "pirate",
                  hp = 14, hit = 48, dmg = { 1, 8, 1 }, ac = 1, xp = 26, n = { 3, 6 }, speed = 20, scrap = { 5, 12 } },
    pirateking = { name = "Pirate King", plural = "Pirate King", sprite = "pirate",
                  hp = 55, hit = 58, dmg = { 2, 8, 2 }, ac = 2, xp = 160, n = { 1, 1 }, ranged = true, range = 40,
                  speed = 10, scrap = { 50, 80 }, ammo = { 10, 10 } },
    looters   = { name = "Costumed Looter", plural = "Costumed Looters", sprite = "human",
                  hp = 11, hit = 45, dmg = { 1, 6, 1 }, ac = 0, xp = 15, n = { 2, 5 }, speed = 20, scrap = { 3, 8 } },
    smugglers = { name = "Smuggler", plural = "Smugglers", sprite = "gunman",
                  hp = 15, hit = 48, dmg = { 2, 6, 0 }, ac = 1, xp = 32, n = { 2, 5 }, ranged = true, range = 70,
                  speed = 10, scrap = { 8, 18 }, ammo = { 0, 6 } },
    captain   = { name = "Cruise Captain", plural = "Cruise Captain", sprite = "pirate",
                  hp = 70, hit = 58, dmg = { 3, 6, 0 }, ac = 3, xp = 220, n = { 1, 1 }, ranged = true, range = 80,
                  speed = 0, scrap = { 80, 120 }, ammo = { 15, 15 } },
    gar       = { name = "Giant Lake Gar", plural = "Giant Lake Gar", sprite = "gar",
                  hp = 75, hit = 58, dmg = { 3, 6, 2 }, ac = 3, xp = 260, n = { 1, 1 }, speed = 20, scrap = { 0, 0 } },
}

C.weapons = {
    cutlass   = { name = "Krewe Cutlass", dmg = { 2, 6, 2 }, range = 10, melee = true, acc = 10, price = 80 },
    harpoon   = { name = "Harpoon Gun", dmg = { 3, 6, 2 }, range = 40, shots = 1, acc = 5, price = 150 },
    precision = { name = "Präzisionsgewehr", dmg = { 2, 8, 5 }, range = 150, shots = 1, acc = 20, price = 320 },
}

------------------------------------------------------------------------
-- Shops
------------------------------------------------------------------------
C.shops = {
    ybor       = { name = "Ybor cigar-factory market", items = { "medkit", "ammo", "w:machete", "w:shotgun", "a:leather" } },
    pier       = { name = "Pier fish market", items = { "medkit", "ammo", "w:shotgun", "w:rifle" } },
    desoto     = { name = "Fort De Soto armory", items = { "medkit", "ammo", "w:pistol", "w:rifle", "a:kevlar" } },
    churchst   = { name = "Church Street depot", items = { "medkit", "ammo", "w:shotgun", "w:rifle", "a:leather", "a:kevlar" } },
    colosseum  = { name = "Colosseum arms fair", items = { "medkit", "ammo", "w:rifle", "w:assault", "a:kevlar", "a:riot" } },
    calleocho  = { name = "Calle Ocho bodega", items = { "medkit", "ammo", "w:machete", "w:shotgun", "a:leather" } },
    yachtfort  = { name = "Yacht Fort chandlery", items = { "medkit", "ammo", "w:harpoon", "w:shotgun", "a:kevlar" } },
    oysterfort = { name = "Oyster Fort trading shed", items = { "medkit", "ammo", "w:pistol", "w:shotgun", "w:rifle", "a:leather" } },
    stilt      = { name = "Stilt Fort bait & tackle", items = { "medkit", "ammo", "w:harpoon", "w:rifle" } },
    maralago   = { name = "Estate armory", items = { "medkit", "ammo", "w:assault", "a:kevlar", "a:riot" } },
    sanibel    = { name = "Muschelburg Werkstatt", items = { "medkit", "ammo", "w:precision", "a:kevlar", "a:riot" } },
}

------------------------------------------------------------------------
-- New places on the Florida map
------------------------------------------------------------------------
C.places = {
    stpete = {
        name = "St. Petersburg", label = "St. Pete", scene = "stpete",
        desc = "Across the Gandy bridge from Tampa, the Sunshine City sits on its peninsula between the Gulf and the bay. Pelicans own the rooftops now.",
        actions = {
            { "Enter the city", "city:stpete" },
            { "Talk to the dockmaster", "talk:dockmaster" },
        },
    },
    lauderdale = {
        name = "Yacht Fort", label = "Ft. Lauderdale", scene = "yachts",
        desc = "In the canals of Fort Lauderdale, hundreds of abandoned yachts have been lashed together into a floating fortress. Gangplanks are the streets; the harbor master's mega-yacht is the keep.",
        actions = {
            { "Talk to the harbor master", "talk:yachtcaptain" },
            { "Ship's doctor (10 scrap)", "heal:10" },
            { "Chandlery", "shop:yachtfort" },
        },
    },
    apalachicola = {
        name = "Oyster Fort", label = "Apalachicola", scene = "oyster",
        desc = "Walls of crushed oyster shell and lime ring the old fishing town. Shrimp boats still go out at dawn, and the Cape St. George lighthouse watches the bay.",
        actions = {
            { "Talk to the oysterman", "talk:oysterman" },
            { "Oyster stew (5 scrap)", "heal:5" },
            { "Trading shed", "shop:oysterfort" },
        },
    },
    okeechobee = {
        name = "Stilt Fort", label = "Okeechobee", scene = "stilts",
        desc = "A town of huts on stilts stands in the middle of Lake Okeechobee, reached by a rickety causeway. Airboats drone across the water, and the fishermen talk about something huge in the deep.",
        desc_done = "The fishermen have mounted the giant gar's jaw over the gate. The lake feels calmer.",
        actions = {
            { "Talk to the airboat pilot", "talk:airboat" },
            { "Fish fry (5 scrap)", "heal:5" },
            { "Bait & tackle", "shop:stilt" },
            { "Hunt the giant gar", "fight:okeechobee", "okeechobee_done" },
        },
    },
    maralago = {
        name = "Mar-a-Lago", label = "Mar-a-Lago", scene = "maralago",
        desc = "The 1920s Mediterranean-style estate on the Palm Beach barrier island, between the lagoon and the Atlantic. Its tall tower is now a lookout, the garden walls carry sandbags, and a helicopter waits on the lawn next to the mansion. Security guards with earpieces watch your every step. Donald Drumpf is somewhere in the ballroom.",
        -- first entry whose engine check passes replaces the description (and scene)
        states = {
            { when = "pilotRides", scene = "maralago_pilot",
              desc = "The helicopter is back on the lawn next to the mansion. The pilot stands beside it and waves at you." },
            { when = "pilotSells", scene = "maralago_pilot",
              desc = "Drumpf is gone, and the Palm Beach Guard has taken over the estate. The helicopter pilot is still waiting on the lawn to sell a rocket launcher before flying away." },
            { when = "drumpfBeaten", scene = "maralago_empty",
              desc = "Drumpf is gone, and the Palm Beach Guard has taken over the estate. The helicopter pad next to the mansion is empty." },
        },
        gate = {
            flag = "password", scene = "maralago_gate",
            text = "The gates of Mar-a-Lago are shut. Behind the bars you can see security guards in dark suits and sunglasses, more of them on the walls, and a helicopter on the lawn next to the mansion.\n\nOne guard touches his earpiece. 'Private property. Password?'\n\nYou don't have one. 'Then turn around.'",
            welcome = "Security guards in dark suits and sunglasses watch you walk up to the gate. More of them stand by the helicopter next to the mansion.\n\n'Password?'\n\n'Covfefe.'\n\nThe guard looks at his colleague, shrugs, and opens the gate.",
        },
        actions = {
            { "Talk to the head steward", "talk:steward" },
            { "Spa treatment (20 scrap)", "heal:20" },
            { "Estate armory", "shop:maralago" },
            { "Confront Donald Drumpf", "fight:drumpf", "drumpf_done" },
            -- when = engine check that must pass for the action to be offered
            { "Talk to the helicopter pilot", "pilot:talk", when = "pilotHere" },
        },
    },
    sanibel = {
        name = "Muschelburg", label = "Sanibel", scene = "shellfort",
        desc = "Behind the old Sanibel lighthouse rises a fort of white shell-concrete, flying a black-red-gold flag. The paths are swept, the cannons have maintenance logs, and a sign at the gate reads: 'Willkommen auf Sanibel. Bitte Schuhe abtreten.'",
        actions = {
            { "Talk to Frau Hansen", "talk:sanibel" },
            { "Kaffee und Kuchen (5 scrap)", "heal:5" },
            { "Werkstatt (armory)", "shop:sanibel" },
        },
    },
}

-- add "Enter the city" to the existing towns
C.city_entries = {
    tampa = "tampa", orlando = "orlando", gainesville = "gainesville",
    tallahassee = "tallahassee", miami = "miami",
}

------------------------------------------------------------------------
-- City landmarks
------------------------------------------------------------------------
C.spots = {
    -- Tampa
    tampa_hq = { name = "Ranger Outpost", label = "Outpost", scene = "outpost",
        desc = "The outpost on the Channelside waterfront, ringed with shipping containers. From here you can see the minarets across the river and the bridges to Davis Islands.",
        actions = { { "Report to the Captain", "talk:captain" }, { "Infirmary (free)", "heal:0" }, { "Quartermaster", "shop:quartermaster" } } },
    tampa_minarets = { name = "Minaret Hall", label = "Minarets", scene = "minarets",
        desc = "The old railroad hotel by the Hillsborough River, its silver minarets dented but shining. The university that moved in kept a library in the ballroom.",
        actions = { { "Search the library", "loot:tampa_minarets", "tampa_minarets_done" }, { "Talk to the professor", "talk:professor" } } },
    tampa_ybor = { name = "Ybor City", label = "Ybor City", scene = "cigar",
        desc = "Brick cigar factories, iron balconies and wild chickens strutting down 7th Avenue. The cigar makers turned their factory floor into a market.",
        actions = { { "Market", "shop:ybor" }, { "Café con leche and Cuban bread (5 scrap)", "heal:5" }, { "Talk to the cigar maker", "talk:cigarmaker" } } },
    tampa_stadium = { name = "Pirate Ship Stadium", label = "Stadium", scene = "stadium",
        desc = "A concrete pirate ship still sits in the end zone of the old stadium. Every winter the Gasparilla Krewe 'invaded' Tampa for fun. Now they have done it for real.",
        desc_done = "The Krewe has scattered. Their flag hangs from the stadium ship, upside down.",
        actions = { { "Board the pirate ship", "fight:tampa_stadium", "tampa_stadium_done" } } },
    tampa_bayshore = { name = "Bayshore Boulevard", label = "Bayshore", scene = "mansions",
        desc = "A balustrade walk curves for miles along the bay, lined with old mansions. Fishermen cast from the railings, and the view reaches all the way to St. Petersburg.",
        actions = { { "Search the mansions", "loot:tampa_bayshore", "tampa_bayshore_done" }, { "Talk to a fisherman", "talk:bayshore" } } },
    tampa_airport = { name = "Tampa International", label = "Airport", scene = "airport",
        desc = "Airliners rust at their gates. Scrap drones patrol the terminal and strip the planes for parts.",
        desc_done = "The drones are scrap themselves now. The terminal is quiet.",
        actions = { { "Clear the terminal", "fight:tampa_airport", "tampa_airport_done" } } },
    tampa_macdill = { name = "MacDill Air Base", label = "MacDill", scene = "airbase",
        desc = "At the tip of the Interbay peninsula lies the old air base. Gun runners have set up shop in the hangars, guarded by drones.",
        desc_done = "The hangars are empty. The armory racks are bare; you took what was left.",
        actions = { { "Raid the hangars", "fight:tampa_macdill", "tampa_macdill_done" } } },

    -- St. Petersburg
    stpete_pier = { name = "The Pier", label = "Pier", scene = "pier",
        desc = "The long pier still reaches into Tampa Bay, its fishing decks crowded with nets and stalls.",
        actions = { { "Fish market", "shop:pier" }, { "Talk to the old fisherman", "talk:pierfisher" } } },
    stpete_museum = { name = "Museum of Melting Clocks", label = "Museum", scene = "museum",
        desc = "A concrete box with a bubble of glass bursting out of it. Inside, surreal paintings of melting clocks hang over sleeping scavengers.",
        actions = { { "Search the storerooms", "loot:stpete_museum", "stpete_museum_done" } } },
    stpete_dome = { name = "The Tilted Dome", label = "Dome", scene = "dome",
        desc = "The old ballpark's slanted dome has become a temple of the Storm Cult. They chant hurricane names into the dark.",
        desc_done = "The temple is silent. Rain drips through the torn dome.",
        actions = { { "Break up the cult", "fight:stpete_dome", "stpete_dome_done" } } },
    stpete_gardens = { name = "Sunken Gardens", label = "Gardens", scene = "gardens",
        desc = "A green pit full of palms, orchids and waterfalls. Herbalists grow medicine here and charge very little.",
        actions = { { "Herbalists (5 scrap)", "heal:5" }, { "Talk to the gardener", "talk:gardener" } } },
    stpete_palace = { name = "The Pink Palace", label = "Pink Palace", scene = "palace",
        desc = "A pink castle of a beach hotel on the Gulf. Its staff still fold towels into swans and keep the rooms ready for guests.",
        actions = { { "Rent a room (10 scrap)", "heal:10" }, { "Talk to the concierge", "talk:concierge" } } },
    stpete_desoto = { name = "Fort De Soto", label = "Fort De Soto", scene = "fort",
        desc = "The old coastal fort on the keys at the mouth of Tampa Bay, its mortar battery restored. The garrison watches the shipping lane.",
        actions = { { "Armory", "shop:desoto" }, { "Talk to the gunner", "talk:desoto" } } },
    stpete_skyway = { name = "Broken Skyway", label = "Skyway", scene = "skyway",
        desc = "The great yellow-cabled bridge rises over the bay mouth and ends in mid-air where a span fell. Pelicans nest on every cable.",
        desc_done = "The pelicans have moved on. From the top of the span you can see the whole bay.",
        actions = { { "Climb to the broken span", "fight:stpete_skyway", "stpete_skyway_done" } } },

    -- Orlando
    orl_eola = { name = "Lake Eola Fountain", label = "Lake Eola", scene = "fountain",
        desc = "The downtown lake with its tiered fountain. Swan keepers tend the birds that are still friendly and warn you about the ones that aren't.",
        actions = { { "Swan keepers' camp (5 scrap)", "heal:5" }, { "Talk to the swan keeper", "talk:swankeeper" } } },
    orl_church = { name = "Church Street Station", label = "Church St.", scene = "station",
        desc = "The red-brick railway depot, with a steam engine still on the siding. Traders run a market in the old dance hall.",
        actions = { { "Depot market", "shop:churchst" }, { "Talk to the conductor", "talk:conductor" } } },
    orl_wheel = { name = "The Giant Wheel", label = "Wheel", scene = "wheel",
        desc = "A giant observation wheel towers over the tourist strip. One gondola still hangs at the very top.",
        actions = { { "Climb to the top gondola", "loot:orl_wheel", "orl_wheel_done" } } },
    orl_convention = { name = "Convention Center", label = "Convention", scene = "convention",
        desc = "A hall the size of a small town. Looters in mascot costumes and raiders have turned it into a fortress of stacked exhibit booths.",
        desc_done = "The halls are empty except for piles of abandoned costumes.",
        actions = { { "Storm the exhibit halls", "fight:orl_convention", "orl_convention_done" } } },
    orl_parks = { name = "Theme Park Gates", label = "Theme parks", scene = "themepark",
        desc = "Ride towers, a fake volcano and roller-coaster loops rise behind the gates. Somewhere in the show buildings, old animatronics still walk their routes, and somebody is whistling. Scavengers warn that they wear steel plating and hit like trucks: bring Kevlar or better, and something heavier than a pistol.",
        desc_done = "The rides stand still. The Steamboat Mouse has finally stopped whistling.",
        actions = { { "Search the show buildings", "fight:orlando", "orlando_done" } } },
    orl_airport = { name = "Orlando Airport", label = "Airport", scene = "airport",
        desc = "Long terminals and a dead monorail. Gun runners use the runways to land salvaged planes.",
        desc_done = "The runways are clear. The gun runners won't be landing here again.",
        actions = { { "Raid the runways", "fight:orl_airport", "orl_airport_done" } } },

    -- Gainesville
    gnv_commune = { name = "Commune HQ", label = "Commune", scene = "commune",
        desc = "The commune runs Gainesville from the old railway depot park: vegetable plots, a library and a kitchen that never closes.",
        actions = { { "Talk to the archivist", "talk:archivist" }, { "Healer (10 scrap)", "heal:10" }, { "Trading post", "shop:commune" } } },
    gnv_tower = { name = "Century Tower", label = "Century Tower", scene = "tower",
        desc = "The brick bell tower at the heart of campus. A bell ringer still plays the carillon at noon.",
        actions = { { "Talk to the bell ringer", "talk:bellringer" }, { "Search the bell chamber", "loot:gnv_tower", "gnv_tower_done" } } },
    gnv_stadium = { name = "The Swamp", label = "The Swamp", scene = "stadium_plain",
        desc = "Everyone called the old stadium 'the Swamp'. Now real gators from Lake Alice have moved in and sun themselves on the 50-yard line.",
        desc_done = "The stadium is a stadium again. The commune plans to grow corn on the field.",
        actions = { { "Clear the gators out", "fight:gnv_stadium", "gnv_stadium_done" } } },
    gnv_alice = { name = "Lake Alice Bat House", label = "Bat house", scene = "bathouse",
        desc = "Two big wooden bat houses stand by the campus lake. At dusk, a cloud of bats pours out. Lately they have been biting.",
        desc_done = "The bats are calmer now. The researchers' old cabinet held useful supplies.",
        actions = { { "Drive off the swarms", "fight:gnv_alice", "gnv_alice_done" } } },
    gnv_museum = { name = "Butterfly Museum", label = "Butterflies", scene = "butterfly",
        desc = "The natural history museum's butterfly rainforest still flutters under its screen dome. Herbalists brew remedies from its plants.",
        actions = { { "Herbalists (free)", "heal:0" }, { "Talk to the butterfly keeper", "talk:lepidopterist" } } },
    gnv_millhopper = { name = "Devil's Millhopper", label = "Millhopper", scene = "sinkhole",
        desc = "A giant sinkhole in the woods, 120 feet deep, with streams trickling down its ferny walls. Sinkhole crawlers nest at the bottom.",
        desc_done = "The crawler nest is gone. The streams still trickle down the walls.",
        actions = { { "Climb down to the nest", "fight:gnv_millhopper", "gnv_millhopper_done" } } },
    gnv_prairie = { name = "Paynes Prairie Overlook", label = "Prairie", scene = "prairie",
        desc = "An observation tower on the edge of the great wet prairie south of town. Bison and wild horses graze below, and gators doze in the sloughs.",
        actions = { { "Climb the observation tower", "loot:gnv_prairie", "gnv_prairie_done" } } },

    -- Tallahassee
    tlh_capitol = { name = "Capitol Tower", label = "Capitol", scene = "capitol",
        desc = "The 22-story capitol tower, cracked but upright. Gun runners have filled the records vault with weapons.",
        desc_done = "The vault is empty and the gun runners are gone.",
        actions = { { "Raid the records vault", "fight:tallahassee", "tallahassee_done" } } },
    tlh_oldcapitol = { name = "Old Capitol", label = "Old Capitol", scene = "oldcapitol",
        desc = "The little old capitol with its glass dome and red-and-white striped awnings stands in the shadow of the new tower. A clerk keeps maps of the whole state.",
        actions = { { "Talk to the clerk", "talk:clerk" }, { "Copy the state maps", "loot:tlh_oldcapitol", "tlh_oldcapitol_done" } } },
    tlh_colosseum = { name = "Brick Colosseum", label = "Colosseum", scene = "colosseum",
        desc = "The old football stadium, built of brick arches like a Roman arena. Arms dealers hold a fair under the stands.",
        actions = { { "Arms fair", "shop:colosseum" }, { "Talk to the bookie", "talk:bookie" } } },
    tlh_ella = { name = "Lake Ella Cottages", label = "Lake Ella", scene = "cottages",
        desc = "Little motor-court cottages around a small lake, now a quiet inn under the live oaks.",
        actions = { { "Rent a cottage (10 scrap)", "heal:10" }, { "Talk to the innkeeper", "talk:innkeeper" } } },
    tlh_mission = { name = "Mission San Luis", label = "Mission", scene = "mission",
        desc = "A rebuilt Spanish mission with a great round thatched council house. The friars treat the sick for free.",
        actions = { { "Friars' infirmary (free)", "heal:0" }, { "Talk to the friar", "talk:friar" } } },
    tlh_mounds = { name = "Lake Jackson Mounds", label = "Mounds", scene = "mounds",
        desc = "Ancient earthen temple mounds by Lake Jackson, older than any city. Storm cultists have started holding rites on top of them.",
        desc_done = "The cultists are gone. The mounds are quiet again.",
        actions = { { "Drive off the cultists", "fight:tlh_mounds", "tlh_mounds_done" } } },

    -- Miami
    mia_bazaar = { name = "Neon Bazaar", label = "Bazaar", scene = "drowned",
        desc = "Brickell's half-drowned towers, hung with salvaged neon. Boats ferry traders between floors.",
        actions = { { "Talk to the fixer", "talk:fixer" }, { "Street clinic (15 scrap)", "heal:15" }, { "Bazaar", "shop:bazaar" } } },
    mia_freedom = { name = "Freedom Tower", label = "Freedom Tower", scene = "freedomtower",
        desc = "The ornate tower by the bay once welcomed refugees. It still does: a registrar writes down everyone who arrives.",
        actions = { { "Talk to the registrar", "talk:registrar" } } },
    mia_ocho = { name = "Calle Ocho", label = "Calle Ocho", scene = "calleocho",
        desc = "Little Havana's main street. Domino players clack tiles in the park, and the coffee windows never close.",
        actions = { { "Bodega", "shop:calleocho" }, { "Cafecito and pastelitos (5 scrap)", "heal:5" }, { "Watch the domino players", "talk:domino" } } },
    mia_wynwood = { name = "Wynwood Walls", label = "Wynwood", scene = "murals",
        desc = "Warehouse walls covered in giant murals. Painters still add a new one every week, and scavengers trade paint for news.",
        actions = { { "Talk to the muralist", "talk:muralist" }, { "Search the warehouses", "loot:mia_wynwood", "mia_wynwood_done" } } },
    mia_deco = { name = "Ocean Drive", label = "Ocean Drive", scene = "deco",
        desc = "Pastel art deco hotels with neon names line the beach. Smugglers run their boats out of the lobbies.",
        desc_done = "The smugglers have fled. The hotels' neon flickers on for the first time in years.",
        actions = { { "Clear out the smugglers", "fight:mia_deco", "mia_deco_done" } } },
    mia_cruise = { name = "Stranded Cruise Ship", label = "Cruise ship", scene = "ship",
        desc = "A twelve-deck cruise ship sits aground at the port. The smugglers' boss calls himself the Captain and rules it like a pirate kingdom.",
        desc_done = "The Captain's flag is down. Families from the bazaar are already moving into the cabins.",
        actions = { { "Board the ship", "fight:mia_cruise", "mia_cruise_done" } } },
    mia_vizcaya = { name = "Vizcaya Villa", label = "Vizcaya", scene = "villa",
        desc = "An Italian-style villa with stone terraces down to the bay and a stone barge in the water. Its gardeners rent rooms to travelers.",
        actions = { { "Rent a room (10 scrap)", "heal:10" }, { "Talk to the gardener", "talk:vizcaya" } } },
    mia_cape = { name = "Cape Florida Light", label = "Cape Florida", scene = "lighthouse",
        desc = "The old brick lighthouse at the tip of Key Biscayne. Nobody has climbed it in years.",
        actions = { { "Climb the lighthouse", "loot:mia_cape", "mia_cape_done" } } },
}

------------------------------------------------------------------------
-- Fights, rewards and loot
------------------------------------------------------------------------
C.fights = {
    tampa_stadium = { backdrop = "street", title = "Gasparilla Krewe", groups = { { "pirates", 5, 30 }, { "pirateking", 1, 50 } },
        intro = "Cannons boom from the concrete ship. The Pirate King raises his cutlass, and his Krewe charges down the gangway." },
    tampa_airport = { backdrop = "road", title = "Terminal drones", groups = { { "drones", 3, 60 }, { "scavs", 3, 30 } },
        intro = "Drones lift off the baggage carousels while scavengers scatter for cover." },
    tampa_macdill = { backdrop = "interior", title = "Hangar gun runners", groups = { { "gunrunners", 3, 50 }, { "drones", 2, 70 } },
        intro = "The hangar doors grind open. Gun runners take position behind a wrecked tanker plane." },
    stpete_dome = { backdrop = "interior", title = "The Storm Cult", groups = { { "cultists", 6, 30 }, { "cultists", 3, 50 } },
        intro = "The chanting stops. Dozens of hooded faces turn towards you." },
    stpete_skyway = { backdrop = "beach", title = "Pelican colony", groups = { { "pelicans", 7, 30 }, { "pelicans", 5, 50 } },
        intro = "The whole colony takes off at once. The sky is full of beaks." },
    orl_convention = { backdrop = "interior", title = "Exhibit hall gang", groups = { { "looters", 5, 30 }, { "raiders", 3, 50 } },
        intro = "A giant foam mascot head peeks over a booth. Then the looters attack, raiders shooting from the balconies." },
    orl_airport = { backdrop = "road", title = "Runway gun runners", groups = { { "gunrunners", 3, 60 }, { "drones", 3, 70 } },
        intro = "A cargo plane taxis towards you, gun runners firing from its open door." },
    gnv_stadium = { backdrop = "park", title = "Stadium gators", groups = { { "gators", 3, 30 }, { "gators", 2, 50 } },
        intro = "The 'Swamp' lives up to its name: gators slide off the bleachers and come for you." },
    gnv_alice = { backdrop = "park", title = "Bat swarms", groups = { { "bats", 8, 30 }, { "bats", 6, 50 } },
        intro = "The bat houses erupt. The air turns black and screeching." },
    gnv_millhopper = { backdrop = "forest", title = "Crawler nest", groups = { { "crawlers", 3, 20 }, { "crawlers", 2, 40 } },
        intro = "The ferns at the bottom of the sinkhole shiver, then the crawlers pour out of their burrows." },
    tlh_mounds = { backdrop = "park", title = "Mound cultists", groups = { { "cultists", 5, 30 }, { "crawlers", 2, 20 } },
        intro = "The cultists raise their arms on the temple mound. Crawlers burst from the earth at their call." },
    mia_deco = { backdrop = "beach", title = "Ocean Drive smugglers", groups = { { "smugglers", 4, 50 }, { "dogs", 3, 30 } },
        intro = "Smugglers dive behind the hotel planters and set their dogs on you." },
    mia_cruise = { backdrop = "interior", title = "The Captain's crew", groups = { { "smugglers", 4, 40 }, { "captain", 1, 70 } }, boss = true,
        intro = "The Captain appears on the bridge wing with a megaphone: 'Permission to come aboard... DENIED!'" },
    okeechobee = { backdrop = "water", title = "The giant gar", groups = { { "gar", 1, 30 }, { "gators", 2, 20 } }, boss = true,
        intro = "The airboat stops. The water swells, and a fish as long as the boat rises with a mouth full of needle teeth." },
}

C.rewards = {
    tampa_stadium = { scrap = 120, weapon = "cutlass",
        text = "In the captain's cabin of the concrete ship: the Krewe's treasure chest of scrap and the Pirate King's own cutlass." },
    tampa_airport = { scrap = 90, ammo = 30,
        text = "The drones' parts bins are full of scrap, and a security office holds a crate of ammo." },
    tampa_macdill = { ammo = 40, armor = "riot",
        text = "The gun runners left a set of riot armor and a stack of ammo cans behind." },
    stpete_dome = { scrap = 100, medkits = 2,
        text = "The cult's offering pile holds scrap and two medkits." },
    stpete_skyway = { scrap = 70, ammo = 40,
        text = "In the abandoned toll booth at the top of the span: a smuggler's stash of scrap and ammo." },
    orl_convention = { scrap = 80, weapon = "assault",
        text = "Behind the main stage, the gang's armory: an assault rifle and a bag of scrap." },
    orl_airport = { scrap = 150, ammo = 40,
        text = "The cargo plane is full of salvage. You strip what you can carry." },
    gnv_stadium = { scrap = 120, armor = "kevlar",
        text = "In the old equipment room: a Kevlar vest and a box of scrap the gators were sleeping on." },
    gnv_alice = { scrap = 50, medkits = 2,
        text = "The researchers' cabinet by the lake still holds two medkits." },
    gnv_millhopper = { scrap = 60, armor = "riot",
        text = "Among the crawlers' bones you find a set of riot armor from some unlucky explorer." },
    tlh_mounds = { scrap = 120, ammo = 30,
        text = "The cultists' altar was piled with stolen scrap and ammo." },
    mia_deco = { scrap = 100, ammo = 30,
        text = "The hotel safes are full of smuggled scrap and ammo." },
    mia_cruise = { scrap = 200, medkits = 3, armor = "riot",
        text = "The Captain's suite holds his riot armor, three medkits and a mountain of scrap." },
    okeechobee = { scrap = 150, armor = "kevlar",
        text = "The fishermen cheer and pay you in scrap. They give you a Kevlar vest that once belonged to a game warden." },
}

C.loot = {
    tampa_minarets = { scrap = 40, medkits = 3,
        text = "Between the books in the ballroom library you find a first-aid cabinet and a jar of scrap." },
    tampa_bayshore = { scrap = 60, ammo = 20,
        text = "The mansions have been picked over, but a boathouse still hides some scrap and ammo." },
    stpete_museum = { scrap = 80,
        text = "In a storeroom marked FRAGILE you find crates of scrap metal that someone was storing as 'sculpture'." },
    orl_wheel = { scrap = 30, reveal = true,
        text = "From the top gondola you can see all of Orlando: the lakes, the highway, the theme parks to the southwest. Your city map is complete." },
    gnv_tower = { scrap = 40, medkits = 2,
        text = "In the bell chamber, travelers have left offerings for the bell ringer. He insists you take some." },
    gnv_prairie = { ammo = 20, reveal = true,
        text = "From the tower you can see the whole prairie and the town behind it. A ranger cache under the stairs holds some ammo. Your city map is complete." },
    tlh_oldcapitol = { scrap = 30, reveal_places = { "apalachicola", "pensacola", "sanibel", "lauderdale", "okeechobee", "stpete", "maralago" },
        text = "The clerk lets you copy the state survey maps. Every fort in Florida is now marked on your map." },
    mia_wynwood = { scrap = 40, ammo = 10,
        text = "In a warehouse full of paint cans you find a stash of scrap and ammo." },
    mia_cape = { scrap = 80, ammo = 30, medkits = 1,
        text = "At the top of the lighthouse: a forgotten Coast Guard emergency kit and a stash of scrap." },
}

------------------------------------------------------------------------
-- Dialogue
------------------------------------------------------------------------
C.talk = {
    dockmaster = "The dockmaster spits into the bay. 'Down the coast there's an island full of Germans. Came for a beach holiday and never left. Best gunsmiths in Florida. And up the panhandle, Apalachicola built a fort out of oyster shells, believe it or not.'",
    steward_drumpf = "The head steward glances at the guards and whispers. 'Mr. Drumpf hasn't paid anyone here in years. Not me, not the cooks, not even his helicopter pilot. You'll find him in the ballroom, rehearsing. His guards shoot well, so stop by our armory first.'",
    steward = "The head steward straightens his jacket. 'The Guard has held this house since the storms. We keep the tower lit so boats can find the inlet. It's much quieter without the speeches. Down the coast you'll find the Yacht Fort, and inland the stilt town on Lake Okeechobee.'",
    yachtcaptain = "The harbor master adjusts his captain's hat. 'Two hundred yachts, one fort. The Neon Bazaar in Miami is just south. And out on Lake Okeechobee there's a whole town on stilts. Tell them Yacht Fort says hi.'",
    oysterman = "'Best oysters in the world, still,' the oysterman says, shucking one for you. 'The capitol in Tallahassee is up the road, but the gun runners took it. And Fort Pensacola is west, if you need guns.'",
    airboat = "The airboat pilot points at the dark water. 'There's a gar out there longer than my boat. It ate two nets and a cousin. Kill it and the whole town will owe you. Fort Lauderdale is east of here, the Gator Shrine south.'",
    sanibel = "Frau Hansen shakes your hand firmly. 'We came for two weeks of shelling in 2061. Then the airports closed, so we stayed and built properly. Our Werkstatt makes the finest rifles in Florida. The Präzisionsgewehr hits what you aim at, every time.'\n\nShe unrolls a hand-drawn map. 'The stilt people on Lake Okeechobee trade fish for our bread. And the lighthouse keeper at Key West still owes me a cake tin.'",
    professor = "The professor peers over her glasses. 'The Gasparilla Krewe has taken the stadium. They were a parade club once. Now they're actual pirates. And the gun runners at MacDill are selling military gear to anyone.'",
    cigarmaker = "The cigar maker rolls a leaf without looking. 'The chickens? They were here before the fall and they'll be here after us. Mind the pirates at the stadium. They raid Ybor every Saturday.'",
    bayshore = "A fisherman nods at the water. 'St. Pete's just across the bay. Take the Gandy bridge. Further south there's Sanibel, where the Germans live. They bake real bread.'",
    pierfisher = "'See that broken bridge to the south? The Skyway. Pelicans took it over. Nasty birds now. Somebody stashed loot at the top before the span fell, though.'",
    gardener = "The gardener hands you a sprig of mint. 'The Storm Cult in the old ballpark dome is recruiting. They say the next hurricane will wash the world clean. I prefer my garden.'",
    concierge = "The concierge bows. 'Our guests from Sanibel visit every spring. Delightful people, always on time. If you're heading to the Atlantic, the Yacht Fort in Fort Lauderdale is very exclusive.'",
    desoto = "The gunner pats a mortar. 'We still drill twice a day. Nobody comes into Tampa Bay without us knowing.'",
    swankeeper = "'The swans on Lake Eola were a gift to the city, long ago. Most are still sweet. The mutant ones live in the parks. Don't feed them, they'll take your hand.'",
    conductor = "The conductor checks a pocket watch that stopped years ago. 'The convention center's been taken by a gang in mascot costumes. Don't laugh. The giant wheel on I-Drive gives you a view of the whole city, if you can climb.'",
    bellringer = "'I ring at noon so people know the commune is still here,' the bell ringer says. 'The gators have taken the stadium. And the bat houses by Lake Alice have gone wild.'",
    lepidopterist = "The butterfly keeper smiles as a butterfly lands on her finger. 'Devil's Millhopper, the big sinkhole northwest of town, is full of crawlers. Paynes Prairie is lovely, if you don't mind bison.'",
    clerk = "The clerk taps a stack of survey maps. 'Every fort in the state is on these. Copy them, if you like. The legislature won't be needing them.'",
    bookie = "The bookie flips a coin. 'The cultists at the Lake Jackson mounds? Even odds they summon something. Better odds if you go and stop them.'",
    innkeeper = "'Quiet here, mostly,' the innkeeper says. 'Except for the zombies. They've been shambling in along I-10 from the west ever since the outbreak in California. Aim for the head. The friars at Mission San Luis heal for free, if you're short on scrap.'",
    friar = "The friar folds his hands. 'The mounds at Lake Jackson were sacred long before us. The Storm Cult dishonors them.'",
    registrar = "The registrar writes your names in a thick ledger. 'Everyone who arrives in Miami is recorded. The smugglers' Captain on the cruise ship takes a cut from every boat. And watch the alleys at night: the cannibal gangs that came down I-95 when New York ran out of food never stopped being hungry.'",
    domino = "An old man slaps down a double six. '¡Dominó!' Between games he tells you smugglers run Ocean Drive, and the old lighthouse on Key Biscayne has never been looted.",
    muralist = "The muralist steps back from a painting of a pelican wearing sunglasses. 'I paint what I see. Lately I see smugglers on Ocean Drive and a crazy Captain on that cruise ship.'",
    vizcaya = "The gardener trims a hedge into a perfect cone. 'This house was built to look like it came from Venice. Now it's the calmest place in Miami.'",
}

-- places marked on the Florida map when someone talks about them
C.talk_reveals = {
    dockmaster = { "sanibel", "apalachicola" },
    yachtcaptain = { "miami", "okeechobee", "maralago" },
    steward = { "lauderdale", "okeechobee" },
    oysterman = { "tallahassee", "pensacola" },
    airboat = { "lauderdale", "shrine" },
    sanibel = { "okeechobee", "keywest" },
    bayshore = { "stpete", "sanibel" },
    concierge = { "sanibel", "lauderdale" },
}

------------------------------------------------------------------------
-- Scenes for the new places (composed from simple elements)
------------------------------------------------------------------------
C.scenes = {
    stpete = { { "water", 0.62 }, { "skyline", 21, false, 0.25, 0.62 }, { "pier", 0.55, 0.15, 0.95 }, { "palm", 0.08, 0.62, 0.45 }, { "sprite", "pelican", 0.8, 0.12, 0.16, 0.2 } },
    yachts = { { "water", 0.6 }, { "boat", 0.05, 0.3, 0.6 }, { "boat", 0.3, 0.35, 0.58 }, { "yacht", 0.55, 0.42, 0.62 }, { "boat", 0.12, 0.25, 0.75 }, { "flag", 0.75, 0.22, { 1, 0.4, 1 } }, { "palm", 0.9, 0.6, 0.45 } },
    oyster = { { "water", 0.7 }, { "wall", 0.15, 0.85, 0.55, 0.15, 0.25, "dots" }, { "lighthouse", 0.83, 0.68, 0.55 }, { "boat", 0.2, 0.25, 0.78 }, { "boat", 0.5, 0.2, 0.8 } },
    stilts = { { "water", 0.55 }, { "hut", 0.08 }, { "hut", 0.3 }, { "hut", 0.55 }, { "hut", 0.75 }, { "causeway", 0.62 }, { "airboat", 0.2, 0.8 } },
    maralago = { { "ground", 0.8, 0.12 }, { "water", 0.88 }, { "villa", 0.1 }, { "medtower", 0.32 }, { "palm", 0.05, 0.82, 0.5 }, { "palm", 0.95, 0.82, 0.5 }, { "helicopter", 0.68, 0.8 }, { "guard", 0.645, 0.86, 0.014 }, { "guard", 0.04, 0.86, 0.014 } },
    maralago_pilot = { { "ground", 0.8, 0.12 }, { "water", 0.88 }, { "villa", 0.1 }, { "medtower", 0.32 }, { "palm", 0.05, 0.82, 0.5 }, { "palm", 0.95, 0.82, 0.5 }, { "helicopter", 0.7, 0.8 }, { "pilot", 0.655, 0.87 } },
    maralago_empty = { { "ground", 0.8, 0.12 }, { "water", 0.88 }, { "villa", 0.1 }, { "medtower", 0.32 }, { "palm", 0.05, 0.82, 0.5 }, { "palm", 0.95, 0.82, 0.5 }, { "helipad", 0.68, 0.8 } },
    maralago_takeoff = { { "ground", 0.8, 0.12 }, { "water", 0.88 }, { "villa", 0.1 }, { "medtower", 0.32 }, { "palm", 0.05, 0.82, 0.5 }, { "palm", 0.95, 0.82, 0.5 }, { "helipad", 0.68, 0.8 }, { "helicopter", 0.62, 0.42, true } },
    escape = { { "water", 0.72 }, { "coast", 0.72 }, { "palm", 0.03, 0.74, 0.4 }, { "palm", 0.13, 0.75, 0.3 }, { "helicopter", 0.46, 0.5, true } },
    maralago_gate = { { "ground", 0.8, 0.12 }, { "villa", 0.1 }, { "medtower", 0.32 }, { "palm", 0.03, 0.82, 0.5 }, { "helicopter", 0.68, 0.76 }, { "gate", 0.4, 0.6 }, { "guard", 0.1, 0.97 }, { "guard", 0.33, 0.97 }, { "guard", 0.64, 0.97 }, { "guard", 0.86, 0.97 } },
    shellfort = { { "ground", 0.8, 0.08 }, { "water", 0.88 }, { "castle", 0.18, 0.64 }, { "lighthouse", 0.85, 0.8, 0.55 }, { "flag", 0.47, 0.06, { 1, 0.6, 0.25 } }, { "palm", 0.05, 0.8, 0.45 }, { "walkers", 0.8600000000000001, 2 } },
    minarets = { { "ground", 0.8, 0.3 }, { "longbuilding", 0.1, 0.9, 0.48, 0.55 }, { "minaret", 0.2, 0.25 }, { "minaret", 0.45, 0.15 }, { "minaret", 0.7, 0.22 }, { "palm", 0.88, 0.8, 0.45 }, { "walkers", 0.8300000000000001, 2 } },
    cigar = { { "ground", 0.8, 0.45 }, { "brick", 0.05, 0.4, 0.35 }, { "brick", 0.5, 0.42, 0.4 }, { "chimney", 0.3, 0.12 }, { "balcony", 0.55, 0.92, 0.55 }, { "sprite", "chicken", 0.4, 0.66, 0.14, 0.14 }, { "sprite", "chicken", 0.62, 0.68, 0.12, 0.12 }, { "walkers", 0.8300000000000001, 2 } },
    stadium = { { "ground", 0.8, 0.35 }, { "bowl", 0.05, 0.9, 0.45 }, { "pirateship", 0.35, 0.3 }, { "walkers", 0.8300000000000001, 2 } },
    stadium_plain = { { "ground", 0.8, 0.35 }, { "bowl", 0.05, 0.9, 0.5 }, { "sprite", "gator", 0.38, 0.62, 0.25, 0.16 } },
    mansions = { { "water", 0.72 }, { "house", 0.05, 0.2 }, { "house", 0.3, 0.22 }, { "house", 0.56, 0.2 }, { "balustrade", 0.72 }, { "palm", 0.82, 0.72, 0.5 }, { "walkers", 0.8300000000000001, 2 } },
    airport = { { "ground", 0.75, 0.4 }, { "terminal", 0.05, 0.6 }, { "plane", 0.4, 0.5 }, { "tower", 0.85, 0.12, 0.08, 0.55 }, { "walkers", 0.78, 2 } },
    airbase = { { "ground", 0.75, 0.45 }, { "hangar", 0.05, 0.35 }, { "hangar", 0.5, 0.35 }, { "plane", 0.3, 0.6 }, { "walkers", 0.78, 2 } },
    pier = { { "water", 0.55 }, { "pier", 0.5, 0.0, 0.85 }, { "pierhead", 0.72 }, { "skyline", 5, false, 0.3, 0.5, 0.0, 0.35 }, { "sprite", "pelican", 0.1, 0.62, 0.14, 0.18 } },
    museum = { { "ground", 0.8, 0.2 }, { "box", 0.12, 0.72, 0.38, 0.8 }, { "bubble", 0.6, 0.38, 0.22 }, { "clock", 0.3, 0.55 }, { "walkers", 0.8300000000000001, 2 } },
    dome = { { "ground", 0.78, 0.35 }, { "tiltdome", 0.5, 0.42 } },
    gardens = { { "ground", 0.6, 0.55 }, { "palm", 0.1, 0.65, 0.55 }, { "palm", 0.75, 0.65, 0.5 }, { "waterfall", 0.42, 0.25 }, { "oak", 0.25, 0.55, 0.15 }, { "oak", 0.62, 0.6, 0.12 }, { "walkers", 0.63, 2 } },
    palace = { { "ground", 0.8, 0.08 }, { "water", 0.9 }, { "castle", 0.15, 0.4 }, { "palm", 0.07, 0.8, 0.5 }, { "palm", 0.88, 0.8, 0.5 } },
    skyway = { { "water", 0.7 }, { "cablebridge", 0.5 }, { "sprite", "pelican", 0.12, 0.15, 0.12, 0.15 }, { "sprite", "pelican", 0.75, 0.1, 0.12, 0.15 } },
    fountain = { { "water", 0.62 }, { "skyline", 11, false, 0.12, 0.62, 0.0, 1.0 }, { "fountain", 0.5 }, { "sprite", "swan", 0.15, 0.68, 0.14, 0.14 }, { "sprite", "swan", 0.72, 0.7, 0.12, 0.12 } },
    station = { { "ground", 0.8, 0.45 }, { "brick", 0.05, 0.55, 0.4 }, { "tower", 0.25, 0.15, 0.08, 0.35 }, { "train", 0.6 }, { "walkers", 0.8300000000000001, 2 } },
    wheel = { { "ground", 0.82, 0.4 }, { "skyline", 3, false, 0.55, 0.82, 0.0, 1.0 }, { "wheel", 0.5, 0.36 }, { "walkers", 0.85, 2 } },
    convention = { { "ground", 0.8, 0.4 }, { "longbuilding", 0.05, 0.95, 0.45, 0.3 }, { "sprite", "human", 0.15, 0.55, 0.1, 0.2 }, { "sprite", "gunman", 0.75, 0.55, 0.1, 0.2 }, { "walkers", 0.8300000000000001, 2 } },
    themepark = { { "ground", 0.8, 0.3 }, { "volcano", 0.1 }, { "coaster", 0.4 }, { "droptower", 0.85 }, { "walkers", 0.8300000000000001, 2 } },
    tower = { { "ground", 0.8, 0.3 }, { "oak", 0.15, 0.6, 0.2 }, { "belltower", 0.5 }, { "oak", 0.82, 0.6, 0.18 }, { "walkers", 0.8300000000000001, 2 } },
    bathouse = { { "water", 0.72 }, { "bathouse", 0.25 }, { "bathouse", 0.6 }, { "sprite", "bat", 0.1, 0.05, 0.12, 0.12 }, { "sprite", "bat", 0.45, 0.02, 0.1, 0.1 }, { "sprite", "bat", 0.8, 0.08, 0.12, 0.12 } },
    butterfly = { { "ground", 0.8, 0.3 }, { "screendome", 0.5 }, { "sprite", "butterfly", 0.12, 0.2, 0.12, 0.15 }, { "sprite", "butterfly", 0.78, 0.25, 0.1, 0.12 } },
    sinkhole = { { "ground", 0.35, 0.3 }, { "sinkhole", 0.5 }, { "pine", 0.08 }, { "pine", 0.88 } },
    prairie = { { "ground", 0.6, 0.2 }, { "grass", 0.6 }, { "sprite", "bison", 0.15, 0.55, 0.2, 0.2 }, { "sprite", "bison", 0.55, 0.62, 0.16, 0.16 }, { "obstower", 0.85 }, { "walkers", 0.63, 2 } },
    oldcapitol = { { "ground", 0.8, 0.3 }, { "tower", 0.62, 0.05, 0.2, 0.75 }, { "oldcap", 0.2 }, { "walkers", 0.8300000000000001, 2 } },
    colosseum = { { "ground", 0.8, 0.35 }, { "arches", 0.05, 0.9 }, { "walkers", 0.8300000000000001, 2 } },
    cottages = { { "water", 0.75 }, { "cottage", 0.08 }, { "cottage", 0.36 }, { "cottage", 0.64 }, { "oak", 0.9, 0.5, 0.2 }, { "walkers", 0.8300000000000001, 2 } },
    mission = { { "ground", 0.8, 0.3 }, { "church", 0.12 }, { "councilhouse", 0.62 }, { "walkers", 0.8300000000000001, 2 } },
    mounds = { { "water", 0.8 }, { "mound", 0.1, 0.4, 0.35 }, { "mound", 0.55, 0.35, 0.25 }, { "sprite", "cultist", 0.25, 0.28, 0.08, 0.15 } },
    freedomtower = { { "ground", 0.82, 0.4 }, { "skyline", 9, false, 0.3, 0.82, 0.0, 1.0 }, { "freedomtower", 0.35 }, { "palm", 0.1, 0.82, 0.5 }, { "walkers", 0.85, 2 } },
    calleocho = { { "ground", 0.8, 0.4 }, { "shopfront", 0.05 }, { "shopfront", 0.38 }, { "shopfront", 0.7 }, { "table", 0.4 }, { "walkers", 0.8300000000000001, 2 } },
    murals = { { "ground", 0.82, 0.35 }, { "muralwall", 0.04, 0.45 }, { "muralwall", 0.52, 0.44 }, { "walkers", 0.85, 2 } },
    deco = { { "ground", 0.8, 0.08 }, { "water", 0.88 }, { "decohotel", 0.05 }, { "decohotel", 0.36 }, { "decohotel", 0.67 }, { "palm", 0.3, 0.82, 0.4 }, { "walkers", 0.8600000000000001, 2 } },
    ship = { { "water", 0.72 }, { "cruiseship", 0.08 } },
    villa = { { "water", 0.8 }, { "villa", 0.15 }, { "barge", 0.42 }, { "walkers", 0.8300000000000001, 2 } },
}

return C
