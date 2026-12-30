-- Florida Rangers: static game content (terrain, gear, enemies, places, text).
-- Everything here is plain data so the engine can be tested outside KOReader.

local D = {}

D.TITLE = "Florida Rangers"
D.SUBTITLE = "Ruins of the Sunshine State"
D.TITLE_WORD1 = "FLORIDA"
D.TITLE_WORD2 = "RANGERS"

------------------------------------------------------------------------
-- Terrain
------------------------------------------------------------------------
-- enc = chance of a random encounter per step, tbl = encounter table id
D.terrain = {
    ["~"] = { name = "Gulf waters", pass = false },
    ["-"] = { name = "Open water", pass = false },
    ["X"] = { name = "The Fence", pass = false },
    ["."] = { name = "Scrubland", pass = true, enc = 0.055, tbl = "scrub" },
    ["T"] = { name = "Pine forest", pass = true, enc = 0.075, tbl = "forest" },
    [","] = { name = "Swamp", pass = true, enc = 0.10, tbl = "swamp" },
    [":"] = { name = "Beach", pass = true, enc = 0.05, tbl = "beach" },
    ["^"] = { name = "Ruins", pass = true, enc = 0.09, tbl = "ruins" },
    ["#"] = { name = "Highway", pass = true, enc = 0.035, tbl = "road" },
    ["B"] = { name = "Bridge", pass = true, enc = 0.03, tbl = "road" },
}

D.blocked_msg = {
    ["~"] = "Salt water. The rangers can't swim that far.",
    ["-"] = "Open water blocks the way.",
    ["X"] = "The Fence: a wall of rusted wire and warning signs. Nobody crosses it and comes back.",
}

------------------------------------------------------------------------
-- Gear
------------------------------------------------------------------------
-- dmg = {dice, sides, bonus}; range in feet; shots = rounds per attack
D.weapons = {
    fists    = { name = "Fists",         dmg = { 1, 3, 0 }, range = 10, melee = true, acc = 0 },
    machete  = { name = "Machete",       dmg = { 1, 8, 1 }, range = 10, melee = true, acc = 5, price = 20 },
    pistol   = { name = "9mm Pistol",    dmg = { 2, 4, 1 }, range = 60, shots = 1, acc = 0, price = 40 },
    shotgun  = { name = "Pump Shotgun",  dmg = { 3, 6, 0 }, range = 30, shots = 1, acc = 5, close = 4, price = 90 },
    rifle    = { name = "Hunting Rifle", dmg = { 2, 8, 2 }, range = 120, shots = 1, acc = 10, price = 120 },
    assault  = { name = "Assault Rifle", dmg = { 2, 6, 1 }, range = 80, shots = 3, acc = 0, price = 260 },
    -- pierce = ignores plating and hulls. Never in a shop: the helicopter pilot sells it.
    -- The engine sets the price: twice the most expensive other weapon.
    rocket   = { name = "Rocket Launcher", dmg = { 6, 8, 8 }, range = 120, shots = 1, acc = 15, pierce = true },
}

D.armors = {
    none    = { name = "Clothes",        ac = 0 },
    leather = { name = "Leather jacket", ac = 1, price = 30 },
    kevlar  = { name = "Kevlar vest",    ac = 2, price = 110 },
    riot    = { name = "Riot armor",     ac = 3, price = 220 },
    gator   = { name = "Gator-hide coat", ac = 4 },
}

------------------------------------------------------------------------
-- The party
------------------------------------------------------------------------
D.party = {
    { id = "vega", name = "Rosa Vega",    short = "Vega", role = "Leader",
      perk = "leader", hp = 30, skill = 60, weapon = "pistol", armor = "leather",
      bio = "Ex-Coast Guard. Keeps a cool head; the team flees more easily with her." },
    { id = "pike", name = "Deacon Pike",  short = "Pike", role = "Mechanic",
      perk = "mechanic", hp = 34, skill = 52, weapon = "machete", armor = "leather",
      bio = "Strips every wreck for parts: +25% scrap from fights." },
    { id = "hale", name = "Juniper Hale", short = "Hale", role = "Medic",
      perk = "medic", hp = 24, skill = 55, weapon = "pistol", armor = "none",
      bio = "Field medic. Medkits heal 50% more while she's standing." },
    { id = "bell", name = "Marcus Bell",  short = "Bell", role = "Scout",
      perk = "scout", hp = 26, skill = 64, weapon = "rifle", armor = "none",
      bio = "Sharp eyes: reveals more of the map as the team travels." },
}

D.start = { scrap = 40, ammo = 40, medkits = 3 }

------------------------------------------------------------------------
-- Enemies
------------------------------------------------------------------------
-- hit = base to-hit %, ac = armor class, n = {min,max}, speed = ft/round
-- ranged enemies shoot from up to `range` ft, melee ones must close to 10 ft
-- plate = damage every hit loses to armor plating (at least 1 gets through)
-- hull = only weapons with `pierce` do any damage
-- heavy = attacks lose this much damage per point of the target's armor class
-- repairs = HP each of these gives back per round to a living `hull` enemy
-- unique = a named character (no "a"/"the"); defeat = text instead of "kills it"
D.enemies = {
    rats      = { name = "Rad Rat", plural = "Rad Rats", sprite = "rat",
                  hp = 4, hit = 45, dmg = { 1, 4, 0 }, ac = 0, xp = 5, n = { 3, 7 }, speed = 30, scrap = { 0, 1 } },
    skeeters  = { name = "Mutant Mosquito", plural = "Mutant Mosquitoes", sprite = "mosquito",
                  hp = 3, hit = 60, dmg = { 1, 3, 0 }, ac = 1, xp = 5, n = { 4, 9 }, speed = 40, scrap = { 0, 0 } },
    flamingos = { name = "Feral Flamingo", plural = "Feral Flamingos", sprite = "flamingo",
                  hp = 7, hit = 45, dmg = { 1, 6, 0 }, ac = 0, xp = 9, n = { 2, 6 }, speed = 30, scrap = { 0, 1 } },
    scavs     = { name = "Beach Scavenger", plural = "Beach Scavengers", sprite = "human",
                  hp = 9, hit = 42, dmg = { 1, 6, 1 }, ac = 0, xp = 12, n = { 2, 5 }, speed = 20, scrap = { 2, 6 } },
    raiders   = { name = "Highway Raider", plural = "Highway Raiders", sprite = "gunman",
                  hp = 12, hit = 42, dmg = { 2, 4, 0 }, ac = 1, xp = 22, n = { 2, 5 }, ranged = true, range = 60,
                  speed = 10, scrap = { 4, 10 }, ammo = { 0, 4 } },
    pythons   = { name = "Swamp Python", plural = "Swamp Pythons", sprite = "snake",
                  hp = 16, hit = 55, dmg = { 2, 4, 1 }, ac = 1, xp = 25, n = { 1, 2 }, speed = 20, scrap = { 0, 0 } },
    cultists  = { name = "Storm Cultist", plural = "Storm Cultists", sprite = "cultist",
                  hp = 13, hit = 48, dmg = { 1, 8, 1 }, ac = 1, xp = 26, n = { 3, 6 }, speed = 20, scrap = { 2, 8 } },
    crawlers  = { name = "Sinkhole Crawler", plural = "Sinkhole Crawlers", sprite = "crawler",
                  hp = 18, hit = 50, dmg = { 2, 6, 0 }, ac = 2, xp = 34, n = { 1, 3 }, speed = 20, scrap = { 0, 3 } },
    drones    = { name = "Scrap Drone", plural = "Scrap Drones", sprite = "drone",
                  hp = 10, hit = 50, dmg = { 2, 4, 0 }, ac = 3, xp = 30, n = { 1, 4 }, ranged = true, range = 80,
                  speed = 0, scrap = { 6, 14 } },
    iguanas   = { name = "Giant Iguana", plural = "Giant Iguanas", sprite = "iguana",
                  appear = "drop out of the palm trees",
                  hp = 14, hit = 48, dmg = { 1, 8, 0 }, ac = 2, xp = 20, n = { 1, 4 }, speed = 20, scrap = { 0, 1 } },
    gators    = { name = "Mutant Gator", plural = "Mutant Gators", sprite = "gator",
                  hp = 22, hit = 55, dmg = { 2, 6, 1 }, ac = 2, xp = 42, n = { 1, 3 }, speed = 20, scrap = { 0, 0 } },
    gunrunners = { name = "Gun Runner", plural = "Gun Runners", sprite = "gunman",
                  hp = 20, hit = 52, dmg = { 3, 6, 0 }, ac = 2, xp = 60, n = { 2, 4 }, ranged = true, range = 90,
                  speed = 10, scrap = { 10, 25 }, ammo = { 2, 8 } },
    -- quest / boss enemies
    animatronics = { name = "Park Animatronic", plural = "Park Animatronics", sprite = "robot",
                  hp = 36, hit = 85, dmg = { 2, 8, 15 }, ac = 3, xp = 90, n = { 3, 3 }, speed = 10, scrap = { 8, 16 },
                  plate = 5, heavy = 4 },
    steamboat = { name = "Steamboat Mouse", plural = "Steamboat Mouse", sprite = "steamboat",
                  hp = 60, hit = 85, dmg = { 2, 8, 16 }, ac = 3, xp = 150, n = { 1, 1 }, speed = 10, scrap = { 20, 30 },
                  plate = 5, heavy = 4, defeat = "it winds down" },
    guards    = { name = "Estate Guard", plural = "Estate Guards", sprite = "gunman",
                  hp = 30, hit = 62, dmg = { 2, 6, 5 }, ac = 2, xp = 60, n = { 4, 4 }, ranged = true, range = 80,
                  speed = 10, scrap = { 10, 20 }, ammo = { 2, 8 }, defeat = "he surrenders" },
    drumpf    = { name = "Donald Drumpf", plural = "Donald Drumpf", sprite = "gunman",
                  hp = 170, hit = 80, dmg = { 3, 8, 14 }, ac = 3, xp = 450, n = { 1, 1 }, ranged = true, range = 80,
                  speed = 0, scrap = { 80, 120 }, heavy = 4, unique = true, defeat = "he gives up" },
    chief     = { name = "Raider Chief", plural = "Raider Chief", sprite = "gunman",
                  hp = 45, hit = 58, dmg = { 3, 6, 2 }, ac = 2, xp = 120, n = { 1, 1 }, ranged = true, range = 80,
                  speed = 10, scrap = { 40, 60 }, ammo = { 10, 10 } },
    mother    = { name = "Old Mother", plural = "Old Mother", sprite = "gator",
                  hp = 90, hit = 60, dmg = { 3, 8, 2 }, ac = 3, xp = 320, n = { 1, 1 }, speed = 20, scrap = { 0, 0 } },
    mecha     = { name = "Tesla Mecha", plural = "Tesla Mecha", sprite = "mecha",
                  hp = 260, hit = 90, dmg = { 4, 8, 21 }, ac = 4, xp = 900, n = { 1, 1 }, ranged = true, range = 120,
                  speed = 0, scrap = { 0, 0 }, hull = true, heavy = 5, defeat = "it shuts down" },
    repairbots = { name = "Repair Drone", plural = "Repair Drones", sprite = "drone",
                  hp = 24, hit = 60, dmg = { 2, 6, 4 }, ac = 3, xp = 40, n = { 4, 4 }, ranged = true, range = 80,
                  speed = 0, scrap = { 4, 8 }, repairs = 6 },
}

-- Random encounter tables: { enemy id, weight, minimum danger tier }
D.tables = {
    road   = { { "rats", 3, 1 }, { "raiders", 5, 1 }, { "drones", 3, 2 }, { "gunrunners", 3, 3 }, { "iguanas", 2, 1, "south" } },
    scrub  = { { "rats", 4, 1 }, { "flamingos", 4, 1 }, { "crawlers", 3, 2 }, { "cultists", 3, 2 }, { "raiders", 2, 2 }, { "iguanas", 4, 1, "south" } },
    forest = { { "rats", 3, 1 }, { "pythons", 2, 1 }, { "cultists", 3, 2 }, { "crawlers", 3, 2 }, { "iguanas", 3, 1, "south" } },
    swamp  = { { "skeeters", 5, 1 }, { "pythons", 3, 1 }, { "gators", 4, 2 }, { "iguanas", 3, 1, "south" } },
    beach  = { { "scavs", 5, 1 }, { "flamingos", 3, 1 }, { "drones", 2, 2 }, { "iguanas", 3, 1, "south" } },
    ruins  = { { "rats", 3, 1 }, { "scavs", 3, 1 }, { "raiders", 3, 1 }, { "drones", 3, 2 }, { "gunrunners", 2, 3 }, { "iguanas", 2, 1, "south" } },
}

------------------------------------------------------------------------
-- Shops
------------------------------------------------------------------------
D.consumables = {
    medkit = { name = "Medkit", price = 15 },
    ammo   = { name = "Ammo box (20 rounds)", price = 10 },
}

D.shops = {
    quartermaster = { name = "Quartermaster", items = { "medkit", "ammo", "w:machete", "w:pistol", "a:leather" } },
    commune       = { name = "Commune trading post", items = { "medkit", "ammo", "w:shotgun", "a:leather" } },
    navyyard      = { name = "Navy Yard market", items = { "medkit", "ammo", "w:shotgun", "w:rifle", "a:kevlar" } },
    bazaar        = { name = "Neon Bazaar", items = { "medkit", "ammo", "w:rifle", "w:assault", "a:kevlar", "a:riot" } },
    fort          = { name = "Fort armory", items = { "medkit", "ammo", "w:pistol", "w:shotgun", "a:leather", "a:kevlar" } },
}

------------------------------------------------------------------------
-- Places
------------------------------------------------------------------------
D.places = {
    tampa = {
        name = "Ranger Outpost", label = "Tampa", scene = "outpost",
        desc = "Sandbags, shipping containers and a radio mast on the Tampa waterfront: the last ranger post on the Gulf coast. The flag still goes up every morning.",
        actions = {
            { "Report to the Captain", "talk:captain" },
            { "Infirmary (free)", "heal:0" },
            { "Quartermaster", "shop:quartermaster" },
        },
    },
    orlando = {
        name = "Orlando Ruins", label = "Orlando", scene = "city",
        desc = "Hotel towers lean over a dead theme-park district. Somewhere inside, old machines still walk their patrol routes. Scavengers warn that they wear steel plating and hit like trucks: bring Kevlar or better, and something heavier than a pistol.",
        desc_done = "The park district is quiet now. The Steamboat Mouse sits slumped over its ship's wheel.",
        actions = {
            { "Search the park district", "fight:orlando", "orlando_done" },
        },
    },
    canaveral = {
        name = "Cape Canaveral", label = "Canaveral", scene = "rocket",
        desc = "Launch towers rise from the marsh. The jamming signal is so strong here that your radio only hisses. A blast door with a card reader guards the control bunker.",
        desc_done = "The giant mecha lies face down in the bunker. For the first time in years, the radio carries voices from every corner of Florida.",
        actions = {
            { "Enter the control bunker", "fight:canaveral", "canaveral_done" },
        },
    },
    gainesville = {
        name = "Gainesville Commune", label = "Gainesville", scene = "commune",
        desc = "Old oaks, vegetable plots in a stadium parking lot and an archive of salvaged books. The commune trades food for news.",
        actions = {
            { "Talk to the archivist", "talk:archivist" },
            { "Healer (10 scrap)", "heal:10" },
            { "Trading post", "shop:commune" },
        },
    },
    jacksonville = {
        name = "Navy Yard Market", label = "Jacksonville", scene = "market",
        desc = "Stalls built from hull plates line the old navy yard. Everything has a price, and the guards keep it that way.",
        actions = {
            { "Talk to the harbormaster", "talk:harbormaster" },
            { "Browse the market", "shop:navyyard" },
        },
    },
    miami = {
        name = "Neon Bazaar", label = "Miami", scene = "drowned",
        desc = "Half-drowned towers hung with salvaged neon. Boats ferry traders between floors. Miami still parties, if you can pay.",
        actions = {
            { "Talk to the fixer", "talk:fixer" },
            { "Street clinic (15 scrap)", "heal:15" },
            { "Bazaar", "shop:bazaar" },
        },
    },
    keywest = {
        name = "The Last Lighthouse", label = "Key West", scene = "lighthouse",
        desc = "At the end of the broken highway a striped lighthouse still turns its lamp. Its keeper has watched the sea for forty years.",
        actions = {
            { "Rest with the keeper (free)", "heal:0" },
            { "Climb the lighthouse", "loot:keywest", "keywest_done" },
        },
    },
    tallahassee = {
        name = "Capitol Ruins", label = "Tallahassee", scene = "capitol",
        desc = "The capitol tower stands cracked but upright. Gun runners have moved into the old records vault.",
        desc_done = "The vault is empty and the gun runners are gone.",
        actions = {
            { "Raid the records vault", "fight:tallahassee", "tallahassee_done" },
        },
    },
    pensacola = {
        name = "Fort Pensacola", label = "Pensacola", scene = "fort",
        desc = "A brick fort by the bay, patched with concrete. Its garrison is wary of strangers but happy to sell.",
        actions = {
            { "Talk to the sergeant", "talk:sergeant" },
            { "Barracks medic (10 scrap)", "heal:10" },
            { "Armory", "shop:fort" },
        },
    },
    daytona = {
        name = "Daytona Speedway", label = "Daytona", scene = "speedway",
        desc = "Engines roar inside the old speedway. A raider gang races stolen cars for loot and glory.",
        desc_done = "The grandstands are empty. Oil stains mark where the raiders made their last stand.",
        actions = {
            { "Storm the speedway", "fight:daytona", "daytona_done" },
        },
    },
    shrine = {
        name = "Gator Shrine", label = "Gator Shrine", scene = "swamp",
        desc = "Deep in the sawgrass, bones and bottle caps are piled around a mud altar. Something huge breathes in the dark water.",
        desc_done = "The altar is cold. The swamp is a little less frightening now.",
        actions = {
            { "Approach the altar", "fight:shrine", "shrine_done" },
        },
    },
}

-- Scripted fights: groups = { {enemy, count, distance}, ... }
D.fights = {
    orlando = { backdrop = "interior", title = "The Steamboat Mouse", groups = { { "steamboat", 1, 30 }, { "animatronics", 2, 30 }, { "drones", 3, 60 } }, boss = true,
                intro = "A steam whistle toots a cheerful tune. Out of an old riverboat ride rolls the park's first star: a black-and-white mouse from 1928 in a little captain's hat, steel plates under the paint, one hand on a ship's wheel. It grins, and two more machines lurch out behind it." },
    drumpf = { backdrop = "interior", title = "Donald Drumpf", groups = { { "drumpf", 1, 50 }, { "guards", 4, 40 } }, boss = true,
               intro = "Donald Drumpf steps onto the ballroom stage in a very long tie, swinging a golden golf club. 'Nobody has a better launcher than me. Nobody! Guards!'" },
    canaveral = { backdrop = "interior", title = "The Tesla Mecha", groups = { { "mecha", 1, 60 }, { "repairbots", 4, 40 } }, boss = true,
                  intro = "The blast door slides open. Inside, a robot as tall as a house gets to its feet: a Tesla factory mecha, plated like a bank vault, with a jamming antenna on its back. Its blank face lights up. 'FULL SELF-DEFENSE ENGAGED.' Repair drones swarm out of the walls." },
    tallahassee = { backdrop = "interior", title = "Gun Runners", groups = { { "gunrunners", 3, 50 }, { "drones", 2, 70 } },
                    intro = "The vault guards spot you first. Shots ring out across the rotunda." },
    daytona = { backdrop = "road", title = "Speedway Gang", groups = { { "raiders", 5, 40 }, { "chief", 1, 70 } },
                intro = "Engines rev. The Raider Chief stands on a car roof and points at you. Here they come." },
    shrine = { backdrop = "swamp", title = "Old Mother", groups = { { "mother", 1, 30 }, { "gators", 2, 20 } }, boss = true,
               intro = "The water bulges. An alligator the size of a school bus rises, flanked by her brood." },
}

-- One-time loot spots
D.loot = {
    keywest = { scrap = 120, ammo = 60, medkits = 3,
                text = "At the top of the lighthouse the keeper shows you a locked sea chest: 'Left by the last ranger who came this far. Take it, I'm too old to need it.'" },
}

-- Rewards after scripted fights
D.rewards = {
    orlando = { scrap = 60, ammo = 20, key = "keycard",
                text = "The Steamboat Mouse whistles one last bar, slower and slower, and stops. In its chest, behind the springs, you find a launch-complex keycard, still in its plastic sleeve. The Captain will want to hear about this." },
    drumpf = { scrap = 200, ammo = 20,
               text = "Drumpf throws his golf club into the pool, announces that he actually won, and drives off in a golf cart. His guards take off their earpieces and go home." },
    tallahassee = { scrap = 150, armor = "kevlar",
                    text = "The vault holds crates of scrap and a Kevlar vest in good shape." },
    daytona = { scrap = 100, ammo = 40, weapon = "rifle",
                text = "The gang's garage holds a hunting rifle, ammo and a pile of scrap." },
    shrine = { scrap = 200, armor = "gator",
               text = "Under the altar are offerings left by frightened travelers: scrap, and a long coat stitched from gator hide (armor class 4)." },
}

------------------------------------------------------------------------
-- Dialogue
------------------------------------------------------------------------
D.talk = {
    captain_first = "Captain Ortega looks up from a crackling radio. 'Rangers. For three months something at Cape Canaveral has jammed every channel we have. Raiders get bolder every week because they know we can't call for help.\n\nGo east and shut it down. Scouts say the bunker is sealed, and you'll need a keycard. Try the old park district in Orlando: the launch company ran a show there before the fall.'",
    captain_wait = "'Orlando first. Find a keycard for that bunker. They say the old Steamboat Mouse still runs the place, whistling. Those park machines are plated in steel, so pistols and leather jackets won't do. Gear up before you go in.'",
    -- after Orlando: rumors, then the password (two pages)
    captain_rumor = "Ortega turns the keycard over in her hands. 'You beat the Steamboat Mouse? Good work, Rangers. But our scouts got a look through the bunker vents at the Cape. There's a robot in there as tall as a house, an old Tesla mecha, and it's what's jamming us. It's plated like a bank vault. Rifles won't scratch it.'\n\nThe radio operator leans in. 'There's a rumor going around headquarters, Captain. Somebody on Palm Beach is sitting on a rocket launcher. A real one, still in its crate.'",
    captain_password = "Ortega lowers her voice. 'It's at Mar-a-Lago. A man named Donald Drumpf has locked himself in there with his own guards, and he doesn't share. Nobody gets past the gate without the secret password.'\n\nShe writes one word on a scrap of paper, shows it to you, and burns it: COVFEFE.\n\n'Get in, deal with Drumpf, and get that launcher. Bring scrap. It won't be cheap.'",
    captain_drumpf = "'The launcher is at Mar-a-Lago, on Palm Beach. The password at the gate is COVFEFE. Drumpf won't give it up without a fight, so go in with good armor.'",
    captain_buy = "Ortega laughs until she has to sit down. 'He left in a golf cart? Then go back and buy that rocket launcher from his pilot before somebody else does. Don't go near the Cape without it.'",
    captain_key = "Ortega whistles at the rocket launcher. 'That's it. Take the Beachline east to the Cape. Shoot down the repair drones or they'll patch that robot up faster than you can break it. End it.'",
    captain_done = "Ortega is grinning, headphones on. 'I can hear Pensacola, Miami, even Key West. You did it, Rangers. Florida can talk again.'",
    -- the helicopter pilot at Mar-a-Lago (%d = price)
    pilot_sell = "The door of the helicopter opens. The pilot climbs out and waves at you with both arms.\n\n'You beat him? Finally! He hasn't paid me since the storms. Listen, I'm flying out of here, and I've got a rocket launcher in the back that's too heavy to take along. A real one, still in its crate. %d scrap and it's yours.'",
    pilot_wait = "The pilot leans against the helicopter. 'I need the scrap for fuel, so I'm not going anywhere until I've sold it. Come back when you're ready. %d scrap.'",
    pilot_sold = "%s takes the Rocket Launcher.\n\nThe pilot counts the scrap twice, grins and climbs back in. 'Pleasure doing business, Rangers. Give them hell!'\n\nThe rotor spins up, the palms bend, and the helicopter rises over the mansion and disappears out over the Atlantic.",
    pilot_ride = "The helicopter is back on the lawn, and the pilot waves you over. 'Rangers! I heard you on the radio. Everybody did. The whole coast is talking again, thanks to you.'\n\nThe pilot taps a folded map. 'And I heard something else out there. A signal, from far outside Florida. I'm going to see who's sending it. I've got four empty seats. %d scrap for the fuel, and you're coming along.'",
    pilot_ride_wait = "'No rush,' the pilot says. 'The signal's been repeating for days. %d scrap and we fly. I'll be right here.'",
    archivist = "The archivist pushes up her glasses. 'Rumors? A lighthouse keeper at Key West hoards supplies for rangers. Gun runners have taken the capitol vault in Tallahassee. And down in the Everglades the gator cult worships something they call Old Mother. Don't go there unprepared.'",
    harbormaster = "'Speedway gang in Daytona is robbing our caravans. Clear them out and the road south gets a lot safer. Their chief has a nice rifle, I hear.'",
    fixer = "The fixer lowers her sunglasses. 'Want real firepower? I've got assault rifles and riot armor. Want free stuff? The lighthouse at the end of the Keys. Want to die? Visit the Gator Shrine west of here.'",
    sergeant = "'Long way from Tampa, rangers. The Fence to the north? Don't touch it. Gun runners in Tallahassee are selling to anyone who pays. The capitol vault is their warehouse.'",
}

D.intro = "Florida, 2087. The storms came back every year until the cities emptied. Then the power went out for good.\n\nYou command four Florida Rangers out of the Tampa outpost. Your radios have gone silent: something on the east coast is jamming every channel.\n\nTap the map to walk. Towns heal and sell gear. Fights are turn-based: tap a ranger to change their order, then tap FIGHT."

D.victory = "The last rocket hits the mecha square in the chest. It sways, drops to its knees and crashes to the floor, and the antenna on its back snaps. Static on every radio clears, and voices pour in from all over the peninsula: traders, farmers, other ranger posts.\n\nThis is the end of the demo. The team can keep exploring Florida."

D.ride_price = 1000

D.ending = "The rangers climb aboard. Mar-a-Lago shrinks to a white dot, then the beaches, then all of Florida: green, drowned and, for the first time in years, full of voices.\n\n'So where are we going?' Vega shouts over the rotor.\n\nThe pilot points at the horizon and turns up the radio. Through the static, a voice repeats four words: 'Rangers. We need you.'"

D.gameover = "The last ranger falls. The swamp takes back the road.\n\nThe Florida Rangers' story ends here... unless you load your last save."

return D
