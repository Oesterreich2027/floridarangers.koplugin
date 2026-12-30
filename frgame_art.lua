-- Florida Rangers: all drawing of map tiles, sprites and location scenes.
-- Works with any "gfx" object providing rect/border/circle (levels: 0 white .. 1 black).

local PX = require("frgame_px")
local pat = PX.pat

local A = {}

local floor = math.floor

-- animation helpers: g.frame (0..3) and g.tick (counter) exist on scene canvases only
local function frame(g) return g.frame or 0 end
local function tick(g) return g.tick or 0 end
local function wob(g, a) return ({ 0, a, 0, -a })[frame(g) + 1] end

-- deterministic per-tile pseudo random numbers (0..n-1)
local function hash(x, y, salt)
    local h = (x * 92821 + y * 68917 + (salt or 0) * 7919) % 1000003
    h = (h * 1103 + 12345) % 1000003
    return h
end
A.hash = hash

-- isoceles triangle (apex up) drawn with horizontal strips
function A.tri(g, x, y, w, h, level)
    local steps = math.max(2, floor(h / 2))
    for i = 0, steps - 1 do
        local yy = y + h * i / steps
        local ww = w * (i + 1) / steps
        g:rect(x + (w - ww) / 2, yy, ww, h / steps + 1, level)
    end
end

------------------------------------------------------------------------
-- Map tiles
------------------------------------------------------------------------
local function waves(g, x, y, s, gx, gy, level)
    local o = ((gx + gy) % 2 == 0 and 0 or s * 0.35) + (tick(g) % 4) * s * 0.1
    local lw = s * 0.28
    local th = math.max(1, floor(s / 22))
    g:rect(x + s * 0.12 + o * 0.5, y + s * 0.30, lw, th, level)
    g:rect(x + s * 0.55 - o * 0.5, y + s * 0.70, lw, th, level)
end

local function dots(g, x, y, s, gx, gy, n, level)
    local d = math.max(2, floor(s / 18))
    for i = 1, n do
        local h = hash(gx, gy, i)
        local px = 0.1 + (h % 80) / 100
        local py = 0.1 + (floor(h / 80) % 80) / 100
        g:rect(x + s * px, y + s * py, d, d, level)
    end
end

local function tree(g, cx, by, s, level)
    local tw, th = s * 0.30, s * 0.40
    A.tri(g, cx - tw / 2, by - th, tw, th, level)
    g:rect(cx - s * 0.025, by, math.max(2, s * 0.05), s * 0.09, 0.85)
end

local function reeds(g, x, y, s, gx, gy)
    local th = math.max(1, floor(s / 24))
    for i = 1, 4 do
        local h = hash(gx, gy, i + 10)
        local px = 0.12 + (h % 76) / 100
        local py = 0.25 + (floor(h / 76) % 50) / 100
        g:rect(x + s * px, y + s * py, th, s * 0.16, 0.7)
        g:rect(x + s * px + th * 2, y + s * py + s * 0.04, th, s * 0.12, 0.6)
    end
    local h = hash(gx, gy, 3)
    g:rect(x + s * (0.15 + (h % 40) / 100), y + s * 0.78, s * 0.3, math.max(1, floor(s / 20)), 0.45)
end

local function building_blocks(g, x, y, s, gx, gy)
    for i = 0, 2 do
        local h = hash(gx, gy, 20 + i)
        local bw = s * 0.22
        local bh = s * (0.25 + (h % 40) / 100)
        local bx = x + s * 0.08 + i * s * 0.29
        local by = y + s * 0.88 - bh
        local lvl = 0.55 + (h % 3) * 0.12
        g:rect(bx, by, bw, bh, lvl)
        -- broken roof notch
        g:rect(bx + bw * 0.5, by, bw * 0.5, bh * 0.15, 0.1)
        -- windows
        local ww = math.max(1, floor(s / 18))
        g:rect(bx + bw * 0.25, by + bh * 0.35, ww, ww, 0.05)
        g:rect(bx + bw * 0.6, by + bh * 0.6, ww, ww, 0.05)
    end
end

-- road band from the tile center towards connected neighbours
local function road(g, x, y, s, conn, bridge)
    local rw = s * 0.30
    local c0 = s / 2 - rw / 2
    local lvl = 0.45
    g:rect(x + c0, y + c0, rw, rw, lvl)
    if conn.n then g:rect(x + c0, y, rw, c0 + 1, lvl) end
    if conn.s then g:rect(x + c0, y + c0 + rw - 1, rw, s - c0 - rw + 1, lvl) end
    if conn.w then g:rect(x, y + c0, c0 + 1, rw, lvl) end
    if conn.e then g:rect(x + c0 + rw - 1, y + c0, s - c0 - rw + 1, rw, lvl) end
    local th = math.max(1, floor(s / 26))
    -- dashed centre line
    if conn.n or conn.s then
        g:rect(x + s / 2 - th / 2, y + s * 0.1, th, s * 0.18, 0.05)
        g:rect(x + s / 2 - th / 2, y + s * 0.62, th, s * 0.18, 0.05)
    end
    if conn.e or conn.w then
        g:rect(x + s * 0.1, y + s / 2 - th / 2, s * 0.18, th, 0.05)
        g:rect(x + s * 0.62, y + s / 2 - th / 2, s * 0.18, th, 0.05)
    end
    if bridge then
        -- railings
        if conn.n or conn.s then
            g:rect(x + c0 - th * 2, y, th * 2, s, 1)
            g:rect(x + c0 + rw, y, th * 2, s, 1)
        else
            g:rect(x, y + c0 - th * 2, s, th * 2, 1)
            g:rect(x, y + c0 + rw, s, th * 2, 1)
        end
    end
end

-- ch: terrain char, (x,y) pixel pos, s size, (gx,gy) map pos, conn: road links
function A.tile(g, ch, x, y, s, gx, gy, conn)
    if ch == "~" then
        g:rect(x, y, s, s, 0.55)
        waves(g, x, y, s, gx, gy, 0.3)
    elseif ch == "-" then
        g:rect(x, y, s, s, 0.38)
        waves(g, x, y, s, gx, gy, 0.15)
    elseif ch == "X" then
        g:rect(x, y, s, s, 0.82)
        local th = math.max(1, floor(s / 20))
        -- chain-link fence hatching
        for i = 0, 3 do
            g:rect(x + s * (0.1 + i * 0.25), y, th, s, 0.55)
        end
        g:rect(x, y + s * 0.45, s, th, 0.55)
    elseif ch == "." then
        dots(g, x, y, s, gx, gy, 3, 0.5)
    elseif ch == "T" then
        local h = hash(gx, gy, 5)
        tree(g, x + s * (0.28 + (h % 10) / 100), y + s * 0.5, s, 0.78)
        tree(g, x + s * (0.68 - (h % 7) / 100), y + s * 0.85, s, 0.7)
    elseif ch == "," then
        g:rect(x, y, s, s, 0.14)
        reeds(g, x, y, s, gx, gy)
    elseif ch == ":" then
        g:rect(x, y, s, s, 0.07)
        dots(g, x, y, s, gx, gy, 6, 0.35)
    elseif ch == "^" then
        g:rect(x, y, s, s, 0.08)
        building_blocks(g, x, y, s, gx, gy)
    elseif ch == "#" then
        dots(g, x, y, s, gx, gy, 2, 0.4)
        road(g, x, y, s, conn or {}, false)
    elseif ch == "B" then
        g:rect(x, y, s, s, 0.5)
        waves(g, x, y, s, gx, gy, 0.3)
        road(g, x, y, s, conn or {}, true)
    end
end

-- city tiles
function A.city_tile(g, ch, x, y, s, gx, gy, conn)
    if ch == "H" then
        g:rect(x, y, s, s, 0.12)
        local h = hash(gx, gy, 31)
        local inset = s * 0.08
        local lvl = 0.5 + (h % 4) * 0.08
        g:rect(x + inset, y + inset, s - 2 * inset, s - 2 * inset, lvl)
        local th = math.max(1, floor(s / 22))
        g:rect(x + inset, y + inset, s - 2 * inset, th, 0.9)
        g:rect(x + inset, y + inset, th, s - 2 * inset, 0.9)
        -- roof units / skylights
        local u = s * 0.16
        g:rect(x + s * 0.25, y + s * 0.3, u, u, 0.25)
        if h % 2 == 0 then g:rect(x + s * 0.58, y + s * 0.55, u, u, 0.25) end
        if h % 3 == 0 then g:rect(x + s * 0.55, y + s * 0.22, u * 1.4, u * 0.7, 0.85) end
    elseif ch == "=" or ch == "E" then
        g:rect(x, y, s, s, 0.1)
        road(g, x, y, s, conn or {}, false)
        if ch == "E" then
            -- checkered gate bar
            local th = math.max(2, floor(s / 10))
            for i = 0, 4 do
                g:rect(x + i * s / 5, y + s * 0.12, s / 5, th, i % 2 == 0 and 1 or 0)
                g:rect(x + i * s / 5, y + s * 0.82, s / 5, th, i % 2 == 0 and 1 or 0)
            end
        end
    elseif ch == "R" then
        g:rect(x, y, s, s, 0.12)
        for i = 1, 5 do
            local h = hash(gx, gy, 40 + i)
            local w = s * (0.08 + (h % 12) / 100)
            g:rect(x + s * (0.08 + (h % 70) / 100), y + s * (0.1 + (floor(h / 70) % 70) / 100), w, w * 0.7, 0.5 + (h % 4) * 0.1)
        end
        g:rect(x + s * 0.1, y + s * 0.15, s * 0.08, s * 0.45, 0.7)
    elseif ch == "P" then
        g:rect(x, y, s, s, 0.04)
        local h = hash(gx, gy, 50)
        g:circle(x + s * (0.28 + (h % 10) / 100), y + s * 0.32, s * 0.14, 0.5)
        g:circle(x + s * (0.68 - (h % 8) / 100), y + s * 0.68, s * 0.16, 0.45)
        dots(g, x, y, s, gx, gy, 2, 0.35)
    elseif ch == "." then
        g:rect(x, y, s, s, 0.05)
        local th = math.max(1, floor(s / 30))
        for i = 1, 2 do
            g:rect(x + s * i / 3, y, th, s, 0.2)
            g:rect(x, y + s * i / 3, s, th, 0.2)
        end
    elseif ch == "," then
        g:rect(x, y, s, s, 0.08)
        local th = math.max(1, floor(s / 24))
        for i = 1, 5 do
            local h = hash(gx, gy, 60 + i)
            local px = 0.08 + (h % 80) / 100
            local py = 0.15 + (floor(h / 80) % 65) / 100
            g:rect(x + s * px, y + s * py, th, s * 0.12, 0.5)
            g:rect(x + s * px + th * 2, y + s * py + s * 0.03, th, s * 0.09, 0.45)
        end
    elseif ch == "B" then
        g:rect(x, y, s, s, 0.5)
        waves(g, x, y, s, gx, gy, 0.3)
        road(g, x, y, s, conn or {}, true)
    else
        A.tile(g, ch, x, y, s, gx, gy, conn)
    end
end

-- landmark marker in a city (map pin)
function A.spot_icon(g, x, y, s, visited)
    local cx, cy = x + s / 2, y + s * 0.42
    local r = s * 0.3
    A.tri(g, cx - r * 0.7, cy, r * 1.4, s * 0.45, 1)
    g:circle(cx, cy, r, 1)
    g:circle(cx, cy, r * 0.55, visited and 0.45 or 0)
end

A.flat_city = {
    ["~"] = 0.55, ["-"] = 0.38, ["="] = 0.08, ["B"] = 0.85, ["H"] = 0.62, ["R"] = 0.4,
    ["P"] = 0.25, ["T"] = 0.32, [":"] = 0.1, [","] = 0.18, ["."] = 0.02, ["E"] = 1,
}

-- unexplored tile
function A.fog(g, x, y, s, gx, gy)
    g:rect(x, y, s, s, 0.78)
    local d = math.max(2, floor(s / 16))
    local h = hash(gx, gy, 9)
    g:rect(x + s * (0.2 + (h % 20) / 100), y + s * 0.3, d, d, 0.62)
    g:rect(x + s * (0.6 + (h % 15) / 100), y + s * 0.7, d, d, 0.62)
end

-- settlement marker drawn on top of a tile
function A.place_icon(g, x, y, s, visited)
    local bw = s * 0.56
    local bx = x + (s - bw) / 2
    local by = y + s * 0.40
    local bh = s * 0.42
    local th = math.max(2, floor(s / 18))
    g:rect(bx - th, by - th, bw + 2 * th, bh + 2 * th, 1)
    g:rect(bx, by, bw, bh, visited and 0.2 or 0)
    A.tri(g, bx - th * 2, y + s * 0.12, bw + th * 4, s * 0.30, 1)
    -- door
    g:rect(x + s / 2 - s * 0.07, by + bh * 0.4, s * 0.14, bh * 0.6, 1)
    -- flag
    g:rect(bx + bw, y + s * 0.02, th, s * 0.36, 1)
    g:rect(bx + bw + th, y + s * 0.02, s * 0.16, s * 0.1, 1)
end

-- one tiny ranger (i = 1 Vega, 2 Pike, 3 Hale, 4 Bell)
local function tiny_person(g, i, x, y, w, h, lv)
    local cx = x + w / 2
    g:circle(cx, y + h * 0.13, math.max(1, w * 0.27), lv)
    local bx0, bx1 = 0.22, 0.78
    if i == 2 then bx0, bx1 = 0.1, 0.9 end
    local bottom = (i == 1) and 0.74 or 0.64
    g:rect(x + w * bx0, y + h * 0.26, w * (bx1 - bx0), h * (bottom - 0.26), lv)
    g:rect(x + w * (bx0 - 0.16), y + h * 0.28, w * 0.17, h * 0.3, lv)
    g:rect(x + w * (bx1 - 0.01), y + h * 0.28, w * 0.17, h * 0.3, lv)
    g:rect(x + w * 0.24, y + h * 0.6, w * 0.2, h * 0.4, lv)
    g:rect(x + w * 0.56, y + h * 0.6, w * 0.2, h * 0.4, lv)
    if i == 1 then
        -- cap with peak
        g:rect(x + w * 0.1, y + h * 0.04, w * 0.62, h * 0.06, lv)
    elseif i == 2 then
        -- wrench over the shoulder
        for k = 0, 4 do
            g:rect(x + w * (0.95 - k * 0.15), y + h * (0.3 - k * 0.07), math.max(1, w * 0.16), math.max(1, w * 0.16), lv)
        end
    elseif i == 3 then
        -- white medic cross
        local c = math.max(1, floor(w * 0.12))
        g:rect(cx - c / 2, y + h * 0.31, c, h * 0.2, 0)
        g:rect(cx - w * 0.2, y + h * 0.39, w * 0.4, c, 0)
    elseif i == 4 then
        -- bush hat and rifle on the back
        g:rect(x - w * 0.08, y + h * 0.06, w * 1.16, h * 0.05, lv)
        for k = 0, 5 do
            g:rect(x + w * (-0.15 + k * 0.2), y + h * (0.62 - k * 0.09), math.max(1, w * 0.12), math.max(1, w * 0.12), lv)
        end
    end
end

-- the team marker on the map: four tiny rangers (downed ones in grey)
function A.team_icon(g, x, y, s, alive)
    local fw = s * 0.19
    local fh = s * 0.58
    local gap = s * 0.05
    local x0 = x + (s - (4 * fw + 3 * gap)) / 2
    local top = y + s * 0.94 - fh
    local o = math.max(1, floor(s / 24))
    for i = 1, 4 do
        local fx = x0 + (i - 1) * (fw + gap)
        for _, d in ipairs({ { -o, 0 }, { o, 0 }, { 0, -o }, { 0, o } }) do
            tiny_person(g, i, fx + d[1], top + d[2], fw, fh, 0)
        end
    end
    for i = 1, 4 do
        local fx = x0 + (i - 1) * (fw + gap)
        local lv = (alive and alive[i] == false) and 0.5 or 1
        tiny_person(g, i, fx, top, fw, fh, lv)
    end
end

function A.party_icon(g, x, y, s)
    local cx, cy = x + s / 2, y + s / 2
    local r = s * 0.36
    g:circle(cx, cy, r + math.max(2, s / 18), 0)
    g:circle(cx, cy, r, 1)
    g:circle(cx, cy, r * 0.62, 0)
    g:circle(cx, cy, r * 0.32, 1)
end

-- flat colours for the small overview map
A.flat = {
    ["~"] = 0.55, ["-"] = 0.38, ["X"] = 0.82, ["."] = 0.0, ["T"] = 0.3,
    [","] = 0.2, [":"] = 0.08, ["^"] = 0.62, ["#"] = 0.9, ["B"] = 0.9,
}

------------------------------------------------------------------------
-- Sprites (16x12).  '#' black, '+' dark grey, '.' light grey, ' ' empty
------------------------------------------------------------------------
A.sprites = {
    rat = {
        "                ",
        "                ",
        "     ###        ",
        "   #######      ",
        "  #.#######     ",
        " ###########   #",
        "############  # ",
        " ############ # ",
        "  ###########   ",
        "   #  #   # #   ",
        "  ++ ++  ++ ++  ",
        "                ",
    },
    mosquito = {
        " ...        ... ",
        "  ....    ....  ",
        "   ....  ....   ",
        "     ..##..     ",
        "      ####      ",
        "  #   ####   #  ",
        "   # ###### #   ",
        "    ########    ",
        "   # ###### #   ",
        "  #   ####   #  ",
        "       ##       ",
        "       #        ",
    },
    flamingo = {
        "    ####        ",
        "   #.###        ",
        "  ##  ##        ",
        "  #   ##        ",
        "       ##       ",
        "       ##  ++   ",
        "        ++++++  ",
        "       ++++++++#",
        "        ++++++  ",
        "          #     ",
        "          #     ",
        "         ##     ",
    },
    human = {
        "      ###       ",
        "     #####      ",
        "     #.#.#      ",
        "      ###       ",
        "    #######     ",
        "   ## ### ##    ",
        "   #  ###  #    ",
        "  ##  ###  ##   ",
        "      # #       ",
        "      # #       ",
        "     ## ##      ",
        "                ",
    },
    gunman = {
        "      ###       ",
        "    #######     ",
        "     #.#.#      ",
        "      ###       ",
        "    #######     ",
        "   ## ###########",
        "   #  ###  #    ",
        "   #  +++       ",
        "      # #       ",
        "      # #       ",
        "     ## ##      ",
        "                ",
    },
    cultist = {
        "      ###       ",
        "     #####      ",
        "    ##...##     ",
        "     #...#      ",
        "    #######     ",
        "   #########    ",
        "  ##+#####+##   ",
        "  ###########   ",
        "  ###########   ",
        " #############  ",
        " #############  ",
        "                ",
    },
    snake = {
        "                ",
        "   ###          ",
        "  #.###         ",
        "  #####         ",
        "   ####         ",
        "     ##         ",
        "      ##  ####  ",
        "   ######+  ##  ",
        "  ##       ##   ",
        "  ##  ######    ",
        "   ####+        ",
        "                ",
    },
    gator = {
        "                ",
        "                ",
        "        # # #   ",
        "   ##  ######## ",
        "  #.###########+",
        " ###############",
        "#.#.#.##########",
        "################",
        "  #  ##  ###  ++",
        "  ## #   ##     ",
        "                ",
        "                ",
    },
    drone = {
        "                ",
        " ####      #### ",
        "   #        #   ",
        "   ##########   ",
        "  ############  ",
        "  ###..##..###  ",
        "  ############  ",
        "   ##########   ",
        "     #    #     ",
        "    #      #    ",
        "                ",
        "                ",
    },
    crawler = {
        "                ",
        "                ",
        "  #   ####   #  ",
        "   # ###### #   ",
        "    ########    ",
        " ##.########.## ",
        "#  ##########  #",
        "  # ######## #  ",
        " #   ######   # ",
        "#     ####     #",
        "                ",
        "                ",
    },
    robot = {
        "     ######     ",
        "     #.##.#     ",
        "     ######     ",
        "  #  # ## #  #  ",
        "  ############  ",
        "    ########    ",
        "    ##++++##    ",
        "    ########    ",
        "    ###  ###    ",
        "    ##    ##    ",
        "   ###    ###   ",
        "                ",
    },
    chicken = {
        "                ",
        "      ##        ",
        "     #.##       ",
        "    ++####      ",
        "      ####   ## ",
        "      ######### ",
        "      ########  ",
        "       ######   ",
        "        ####    ",
        "         # #    ",
        "        ++ ++   ",
        "                ",
    },
    pirate = {
        "  ############  ",
        "    ########    ",
        "      ###       ",
        "     #.#.#      ",
        "      ###       ",
        "    #######   # ",
        "   ## ### ## #  ",
        "   #  ###  ###  ",
        "   #  +++   #   ",
        "      # #       ",
        "      # #       ",
        "     ## ##      ",
    },
    pelican = {
        "     ###        ",
        "    #.####      ",
        "    ####+++++++ ",
        "     ##++++++   ",
        "      ##        ",
        "      ###       ",
        "     ######     ",
        "    ########### ",
        "     ########## ",
        "      ######    ",
        "        #       ",
        "       ##       ",
    },
    swan = {
        "   ###          ",
        "  #.##          ",
        "  ++##          ",
        "    ##          ",
        "    ##          ",
        "     ##   ...   ",
        "     ##.......  ",
        "    ...........#",
        "   ............ ",
        "    .........   ",
        "  ++++++++++++  ",
        "                ",
    },
    bat = {
        "                ",
        "#             # ",
        "##    #  #   ## ",
        "###   ####  ### ",
        "####  #..# #### ",
        "############### ",
        " #############  ",
        "  ###########   ",
        "   ##     ##    ",
        "    #     #     ",
        "                ",
        "                ",
    },
    bison = {
        "   ######       ",
        "  ##########    ",
        " #.###########  ",
        "##############  ",
        "+#############  ",
        " ###############",
        "  ############ #",
        "  ###########   ",
        "   ##  #  ##    ",
        "   ##  #  ##    ",
        "   ##  #  ##    ",
        "                ",
    },
    dog = {
        "                ",
        "  ##            ",
        " #.##           ",
        "######          ",
        "  #######    #  ",
        "   ######### #  ",
        "   ##########   ",
        "   ##########   ",
        "   #  #   # #   ",
        "   #  #   # #   ",
        "  ++ ++  ++ ++  ",
        "                ",
    },
    zombie = {
        "     ###        ",
        "    #.#.#       ",
        "     ###        ",
        "    #####       ",
        "   ############ ",
        "   #####     ## ",
        "   #####        ",
        "   +++++        ",
        "   ## ##        ",
        "  ##   ##       ",
        " ##     ##      ",
        "                ",
    },
    cannibal = {
        "      ###     # ",
        "     #####   ## ",
        "     #.#.#  ### ",
        "      ###   #   ",
        "    ####### #   ",
        "   #########    ",
        "   ## ### #     ",
        "   #  +++       ",
        "      # #       ",
        "     ## ##      ",
        "    ##   ##     ",
        "                ",
    },
    iguana = {
        "                ",
        "    # # # #     ",
        "  ##########    ",
        " #.###########  ",
        "################",
        " ++#############",
        " +++  ######### ",
        "  +   #  #   ###",
        "     ##  ##    #",
        "                ",
        "                ",
        "                ",
    },
    gar = {
        "                ",
        "                ",
        "        ##      ",
        "      ########  ",
        "#.#.##########++",
        "################",
        "################",
        "   ###########++",
        "      #####     ",
        "        #       ",
        "                ",
        "                ",
    },
    butterfly = {
        " ....      .... ",
        "......    ......",
        "..++...  ...++..",
        "......#  #......",
        " .....####..... ",
        "  ....####....  ",
        "   ...####...   ",
        "  ....####....  ",
        " .....#  #..... ",
        " ....      .... ",
        "                ",
        "                ",
    },
    engine = {
        "       ##       ",
        "   #   ##   #   ",
        "   ##########   ",
        "  ############  ",
        "  #..#..#..#..# ",
        "  ############  ",
        "  #++++++++++#  ",
        "  ############  ",
        " ############## ",
        "################",
        "#  #  #  #  #  #",
        "################",
    },
}

function A.sprite(g, name, x, y, w, h)
    local sp = A.sprites[name] or A.sprites.human
    local cols, rows = 16, #sp
    local p = math.max(1, floor(math.min(w / cols, h / rows)))
    local ox = x + floor((w - cols * p) / 2)
    local oy = y + floor((h - rows * p) / 2)
    for r = 1, rows do
        local line = sp[r]
        local c = 1
        while c <= cols do
            local ch = line:sub(c, c)
            if ch ~= " " and ch ~= "" then
                -- merge horizontal runs of the same colour
                local c2 = c
                while c2 < cols and line:sub(c2 + 1, c2 + 1) == ch do c2 = c2 + 1 end
                local lvl = ch == "#" and 1 or (ch == "+" and 0.6 or 0.3)
                g:rect(ox + (c - 1) * p, oy + (r - 1) * p, (c2 - c + 1) * p, p, lvl)
                c = c2 + 1
            else
                c = c + 1
            end
        end
    end
end

------------------------------------------------------------------------
-- Location scenes (panorama pictures)
------------------------------------------------------------------------
local function palm(g, x, by, s)
    local th = math.max(2, floor(s * 0.05))
    -- gently curved trunk
    for i = 0, 7 do
        g:rect(x + i * i * s * 0.005, by - (i + 1) * s * 0.09, th, s * 0.1, i % 2 == 0 and 0.75 or 0.6)
    end
    local tx, ty = x + 49 * s * 0.005 + th / 2, by - 8 * s * 0.09
    local sway = wob(g, s * 0.03)
    -- drooping fronds
    for _, f in ipairs({ { -1, 0.1 }, { -0.7, -0.45 }, { -0.15, -0.75 }, { 0.5, -0.55 }, { 1, 0.05 } }) do
        for k = 1, 8 do
            local t = k / 8
            local fx = tx + f[1] * s * 0.34 * t + sway * t * t
            local fy = ty + f[2] * s * 0.22 * t + t * t * s * 0.22
            g:rect(fx - th, fy - th * 0.6, th * 2, th * 1.3, 0.85)
        end
    end
    g:circle(tx, ty, th * 1.6, 0.9)
end

local function skyline(g, x, y, w, h, seed, ruined)
    local bx = x
    local i = 0
    while bx < x + w do
        i = i + 1
        local hh = hash(seed, i, 1)
        local bw = w * (0.06 + (hh % 7) / 100)
        local bh = h * (0.25 + (hh % 45) / 100)
        local lvl = 0.5 + (hh % 4) * 0.12
        local top = y + h - bh
        g:rect(bx, top, math.min(bw, x + w - bx), bh, lvl)
        if g.canvas then
            g:rect(bx + bw * 0.72, top, math.min(bw * 0.28, x + w - bx - bw * 0.72), bh, pat(lvl + 0.1, lvl + 0.2, "check"))
        end
        if ruined and hh % 3 == 0 then
            g:rect(bx + bw * 0.4, top, bw * 0.6, bh * 0.18, 0.05)
        end
        -- windows
        local ws = math.max(2, floor(w / 120))
        for wy = top + bh * 0.15, y + h - ws * 3, ws * 3 do
            for wx = bx + ws, bx + bw - ws * 2, ws * 3 do
                if hash(floor(wx), floor(wy), seed) % 3 ~= 0 and wx < x + w - ws then
                    local lit = hash(floor(wx), floor(wy), seed + tick(g)) % 19 ~= 0
                    g:rect(wx, wy, ws, ws, lit and 0.1 or 0.8)
                end
            end
        end
        bx = bx + bw + w * 0.01
    end
end


------------------------------------------------------------------------
-- Scene elements for composed scenes (fractions of the picture frame)
------------------------------------------------------------------------
local EL = {}
local function T(g) return math.max(1, floor(g.__sw / 300)) end

local function halfdisc(g, cx, base, r, level, tilt)
    local steps = math.max(4, floor(r / 2))
    for i = 0, steps - 1 do
        local dy = r * (steps - i) / steps
        local hw = math.sqrt(math.max(0, r * r - dy * dy))
        local yy = base - dy
        g:rect(cx - hw + (tilt or 0) * dy, yy, 2 * hw, r / steps + 1, level)
    end
end

local function animated_water(g, X, y0, W, y1)
    g:rect(X, y0, W, y1 - y0, pat(0.5, 0.42, "hline"))
    g:rect(X, y0, W, 1, 0.3)
    local rows = math.max(2, floor((y1 - y0) / 4))
    for r = 0, rows - 1 do
        local yy = y0 + 2 + r * (y1 - y0 - 3) / rows
        local dir = (r % 2 == 0) and 1 or -1
        local off = (tick(g) * 3 * dir + r * 17) % 24
        for xx = X - 24, X + W, 24 do
            g:rect(xx + off, yy, 6 + (r % 3) * 2, 1, 0.22)
        end
    end
end
A.animated_water = animated_water

function EL.water(g, X, Y, W, H, yf)
    if g.canvas then return animated_water(g, X, Y + H * yf, W, Y + H) end
    g:rect(X, Y + H * yf, W, H * (1 - yf), 0.5)
    for k = 0, 5 do
        waves(g, X + W * (0.02 + k * 0.16), Y + H * yf + H * 0.03, H * 0.18, k, 1, 0.25)
    end
end
function EL.ground(g, X, Y, W, H, yf, lvl)
    lvl = lvl or 0.35
    g:rect(X, Y + H * yf, W, H * (1 - yf), g.canvas and pat(lvl, lvl + 0.12, "noise") or lvl)
end
function EL.skyline(g, X, Y, W, H, seed, ruined, top, bot, x0, x1)
    x0, x1 = x0 or 0, x1 or 1
    skyline(g, X + W * x0, Y + H * top, W * (x1 - x0), H * (bot - top), seed, ruined)
end
function EL.palm(g, X, Y, W, H, xf, yf, sz) palm(g, X + W * xf, Y + H * yf, H * sz) end
function EL.sprite(g, X, Y, W, H, name, xf, yf, wf, hf)
    local b = ({ 0, -1, 0, 1 })[(frame(g) + floor(xf * 10)) % 4 + 1]
    A.sprite(g, name, X + W * xf, Y + H * yf + b, W * wf, H * hf)
end
function EL.pier(g, X, Y, W, H, yf, x0, x1)
    local y = Y + H * yf
    g:rect(X + W * x0, y, W * (x1 - x0), H * 0.035, 0.85)
    for px = x0, x1, 0.05 do g:rect(X + W * px, y, math.max(2, W * 0.006), H * 0.12, 0.8) end
end
function EL.pierhead(g, X, Y, W, H, xf)
    local x, y = X + W * xf, Y + H * 0.33
    g:rect(x, y, W * 0.16, H * 0.2, 0.2)
    g:border(x, y, W * 0.16, H * 0.2, T(g), 1)
    A.tri(g, x - W * 0.01, y - H * 0.12, W * 0.18, H * 0.12, 0.8)
end
function EL.boat(g, X, Y, W, H, xf, wf, yf)
    local x, y, w = X + W * xf, Y + H * yf + ({ 0, 1, 0, -1 })[(frame(g) + floor(xf * 10)) % 4 + 1], W * wf
    g:rect(x, y - H * 0.06, w, H * 0.06, 0.9)
    A.tri(g, x + w, y - H * 0.06, W * 0.03, H * 0.06, 0.9)
    g:rect(x + w * 0.2, y - H * 0.13, w * 0.35, H * 0.07, 0.15)
    g:rect(x + w * 0.45, y - H * 0.35, math.max(2, W * 0.005), H * 0.22, 0.9)
end
function EL.yacht(g, X, Y, W, H, xf, wf, yf)
    local x, y, w = X + W * xf, Y + H * yf + ({ 0, 1, 0, -1 })[(frame(g) + 1) % 4 + 1], W * wf
    g:rect(x, y - H * 0.1, w, H * 0.1, 0.9)
    g:rect(x + w * 0.1, y - H * 0.2, w * 0.7, H * 0.1, 0.12)
    g:border(x + w * 0.1, y - H * 0.2, w * 0.7, H * 0.1, T(g), 1)
    g:rect(x + w * 0.25, y - H * 0.29, w * 0.4, H * 0.09, 0.2)
    for k = 0, 4 do g:rect(x + w * (0.15 + k * 0.13), y - H * 0.17, w * 0.06, H * 0.04, 0.8) end
end
function EL.flag(g, X, Y, W, H, xf, yf, levels)
    local x, y = X + W * xf, Y + H * yf
    g:rect(x, y, math.max(2, W * 0.006), H * 0.45, 0.9)
    local n = #levels
    local segs = 5
    for k = 0, segs - 1 do
        local dy = math.sin((k + tick(g)) * 1.3) * H * 0.012 * k
        for i, l in ipairs(levels) do
            g:rect(x + W * 0.006 + k * W * 0.02, y + dy + (i - 1) * H * 0.12 / n, W * 0.02 + 0.5, H * 0.12 / n + 1, l)
        end
    end
end
function EL.wall(g, X, Y, W, H, x0, x1, yf, hf, cren, pattern)
    local x, y, w, h = X + W * x0, Y + H * yf, W * (x1 - x0), H * hf
    g:rect(x, y, w, h, 0.25)
    local cw = w / 14
    for k = 0, 13, 2 do g:rect(x + k * cw, y - h * cren, cw, h * cren, 0.25) end
    if pattern == "dots" then
        for k = 1, 40 do
            local hh = hash(k, 3, 7)
            g:rect(x + (hh % 97) / 97 * w, y + (floor(hh / 97) % 90) / 100 * h, math.max(2, W / 150), math.max(2, W / 200), 0.05)
        end
    end
    g:border(x, y, w, h, T(g), 1)
end
function EL.lighthouse(g, X, Y, W, H, xf, base, hf)
    local lw = W * 0.07
    local lx = X + W * xf - lw / 2
    local top = Y + H * (base - hf)
    local bh = H * hf
    for k = 0, 5 do
        g:rect(lx + k * lw * 0.02, top + bh * k / 6, lw - k * lw * 0.04, bh / 6 + 1, k % 2 == 0 and 0.95 or 0.1)
    end
    local on = frame(g) % 2 == 0
    g:rect(lx + lw * 0.1, top - H * 0.08, lw * 0.8, H * 0.08, on and 0.03 or 0.3)
    A.tri(g, lx, top - H * 0.15, lw, H * 0.07, 1)
    if g.canvas then
        local by = top - H * 0.05
        if on then
            g:poly({ lx, by - 1, lx - W * 0.22, by - H * 0.06, lx - W * 0.22, by + H * 0.04 }, pat(0.0, 0.3, "check"))
        else
            g:poly({ lx + lw, by - 1, lx + lw + W * 0.22, by - H * 0.06, lx + lw + W * 0.22, by + H * 0.04 }, pat(0.0, 0.3, "check"))
        end
    end
end
function EL.hut(g, X, Y, W, H, xf)
    local x, base = X + W * xf, Y + H * 0.5
    local w = W * 0.15
    for k = 0, 3 do g:rect(x + k * w / 3, base, math.max(2, W * 0.006), H * 0.3, 0.8) end
    g:rect(x - W * 0.01, base - H * 0.02, w + W * 0.02, H * 0.03, 0.85)
    g:rect(x, base - H * 0.17, w, H * 0.15, 0.3)
    g:border(x, base - H * 0.17, w, H * 0.15, T(g), 1)
    A.tri(g, x - W * 0.015, base - H * 0.3, w + W * 0.03, H * 0.13, 0.8)
    g:rect(x + w * 0.4, base - H * 0.1, w * 0.2, H * 0.08, 0.9)
end
function EL.causeway(g, X, Y, W, H, yf)
    local y = Y + H * yf
    g:rect(X, y, W, H * 0.025, 0.75)
    for k = 0, 19 do g:rect(X + W * k / 20, y, math.max(2, W * 0.004), H * 0.08, 0.8) end
end
function EL.airboat(g, X, Y, W, H, xf, yf)
    local x, y = X + W * xf, Y + H * yf
    g:rect(x, y, W * 0.14, H * 0.04, 0.9)
    g:circle(x + W * 0.12, y - H * 0.08, H * 0.08, 1)
    g:circle(x + W * 0.12, y - H * 0.08, H * 0.06, 0.1)
    if frame(g) % 2 == 0 then
        g:rect(x + W * 0.12 - 1, y - H * 0.14, 2, H * 0.12, 0.7)
    else
        g:rect(x + W * 0.12 - H * 0.06, y - H * 0.08 - 1, H * 0.12, 2, 0.7)
    end
    g:rect(x + W * 0.03, y - H * 0.05, W * 0.03, H * 0.05, 0.6)
end
function EL.castle(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.8
    local function tower(tx, tw, th)
        g:rect(tx, base - th, tw, th, 0.1)
        g:border(tx, base - th, tw, th, T(g), 1)
        for k = 0, 2 do g:circle(tx + tw * (0.17 + k * 0.33), base - th, tw * 0.15, 0.1) end
        for k = 0, 2 do g:rect(tx + tw * 0.4, base - th + th * (0.2 + k * 0.25), tw * 0.2, th * 0.1, 0.8) end
    end
    tower(x + w * 0.05, w * 0.6, H * 0.4)
    tower(x - w * 0.15, w * 0.25, H * 0.55)
    tower(x + w * 0.62, w * 0.25, H * 0.55)
    g:rect(x + w * 0.27, base - H * 0.15, w * 0.15, H * 0.15, 0.9)
end
function EL.longbuilding(g, X, Y, W, H, x0, x1, top, hf)
    local x, w = X + W * x0, W * (x1 - x0)
    local y = Y + H * top
    local h = H * (0.8 - top)
    g:rect(x, y, w, h, 0.45)
    g:border(x, y, w, h, T(g), 1)
    for k = 0, 9 do
        local wx = x + w * (0.04 + k * 0.096)
        g:rect(wx, y + h * 0.3, w * 0.05, h * 0.4, 0.1)
        g:circle(wx + w * 0.025, y + h * 0.3, w * 0.025, 0.1)
    end
end
function EL.minaret(g, X, Y, W, H, xf, top)
    local x = X + W * xf
    local y = Y + H * top
    local tw = W * 0.04
    g:rect(x - tw / 2, y + H * 0.08, tw, Y + H * 0.48 - y, 0.3)
    g:border(x - tw / 2, y + H * 0.08, tw, Y + H * 0.48 - y, T(g), 1)
    g:circle(x, y + H * 0.06, W * 0.04, 0.2)
    A.tri(g, x - W * 0.01, y - H * 0.06, W * 0.02, H * 0.08, 1)
    g:rect(x - W * 0.006, y + H * 0.15, W * 0.012, H * 0.04, 0.9)
end
function EL.brick(g, X, Y, W, H, xf, wf, top)
    local x, w = X + W * xf, W * wf
    local y = Y + H * top
    local h = H * 0.8 - (y - Y)
    g:rect(x, y, w, h, 0.55)
    for r = 1, 8 do g:rect(x, y + h * r / 9, w, 1, 0.75) end
    for k = 0, 3 do
        for r = 0, 1 do
            g:rect(x + w * (0.08 + k * 0.23), y + h * (0.15 + r * 0.42), w * 0.12, h * 0.25, 0.12)
        end
    end
    g:border(x, y, w, h, T(g), 1)
end
local function smoke(g, x, y, H, W)
    for k = 0, 2 do
        local t = (tick(g) + k * 2) % 6
        g:circle(x + t * W * 0.012, y - t * H * 0.035, H * (0.025 + t * 0.008), 0.18 + k * 0.04)
    end
end
A.smoke = smoke

function EL.chimney(g, X, Y, W, H, xf, top)
    g:rect(X + W * xf, Y + H * top, W * 0.035, H * 0.3, 0.75)
    smoke(g, X + W * (xf + 0.02), Y + H * (top - 0.03), H, W)
end
function EL.balcony(g, X, Y, W, H, x0, x1, yf)
    local x, w, y = X + W * x0, W * (x1 - x0), Y + H * yf
    g:rect(x, y, w, math.max(2, H * 0.015), 1)
    for px = 0, 1, 0.06 do g:rect(x + w * px, y, math.max(1, W / 300), H * 0.06, 1) end
    g:rect(x, y + H * 0.06, w, math.max(2, H * 0.012), 1)
end
function EL.bowl(g, X, Y, W, H, x0, x1, top)
    local x, w = X + W * x0, W * (x1 - x0)
    local y = Y + H * top
    local h = H * 0.8 - y + Y
    for r = 0, 4 do
        local inset = w * 0.02 * r
        g:rect(x + inset, y + h * r / 5, w - 2 * inset, h / 5 + 1, r % 2 == 0 and 0.55 or 0.4)
    end
    for k = 0, 10 do g:rect(x + w * (0.02 + k * 0.096), y, math.max(2, W * 0.006), h, 0.75) end
    for _, px in ipairs({ 0.03, 0.95 }) do
        g:rect(x + w * px, y - H * 0.25, math.max(2, W * 0.008), H * 0.25, 0.9)
        g:rect(x + w * px - W * 0.025, y - H * 0.27, W * 0.05, H * 0.04, 0.9)
    end
end
function EL.pirateship(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.5
    g:rect(x, base, w, H * 0.1, 0.9)
    A.tri(g, x - w * 0.12, base - H * 0.02, w * 0.12, H * 0.12, 0.9)
    for k, mx in ipairs({ 0.25, 0.6 }) do
        g:rect(x + w * mx, base - H * 0.38, math.max(2, W * 0.007), H * 0.38, 1)
        g:rect(x + w * mx - w * 0.14, base - H * (0.33 - k * 0.0), w * 0.28, H * 0.12, 0.08)
        g:border(x + w * mx - w * 0.14, base - H * 0.33, w * 0.28, H * 0.12, T(g), 1)
        g:rect(x + w * mx - w * 0.11, base - H * 0.19, w * 0.22, H * 0.1, 0.08)
        g:border(x + w * mx - w * 0.11, base - H * 0.19, w * 0.22, H * 0.1, T(g), 1)
    end
    g:rect(x + w * 0.6, base - H * 0.46, W * 0.05, H * 0.07, 1)
    g:circle(x + w * 0.6 + W * 0.025, base - H * 0.425, H * 0.018, 0)
end
function EL.house(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.72
    g:rect(x, base - H * 0.3, w, H * 0.3, 0.12)
    g:border(x, base - H * 0.3, w, H * 0.3, T(g), 1)
    A.tri(g, x - w * 0.05, base - H * 0.46, w * 1.1, H * 0.16, 0.7)
    for k = 0, 3 do g:rect(x + w * (0.1 + k * 0.25), base - H * 0.27, w * 0.06, H * 0.27, 0.6) end
end
function EL.balustrade(g, X, Y, W, H, yf)
    local y = Y + H * yf
    g:rect(X, y - H * 0.1, W, H * 0.025, 0.85)
    for px = 0, 1, 0.025 do g:rect(X + W * px, y - H * 0.08, math.max(2, W * 0.006), H * 0.08, 0.75) end
    g:rect(X, y - H * 0.01, W, H * 0.02, 0.85)
end
function EL.terminal(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.75
    g:rect(x, base - H * 0.25, w, H * 0.25, 0.55)
    g:rect(x + w * 0.03, base - H * 0.2, w * 0.94, H * 0.08, 0.12)
    for k = 0, 11 do g:rect(x + w * (0.03 + k * 0.08), base - H * 0.2, 1, H * 0.08, 0.6) end
    g:rect(x - w * 0.02, base - H * 0.28, w * 1.04, H * 0.04, 0.85)
end
function EL.plane(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local y = Y + H * 0.58
    g:rect(x, y, w, H * 0.08, 0.25)
    g:border(x, y, w, H * 0.08, T(g), 1)
    A.tri(g, x + w * 0.8, y - H * 0.18, w * 0.18, H * 0.18, 0.7)
    g:rect(x + w * 0.35, y + H * 0.05, w * 0.3, H * 0.04, 0.8)
    g:circle(x, y + H * 0.04, H * 0.04, 0.25)
    for k = 0, 7 do g:rect(x + w * (0.1 + k * 0.08), y + H * 0.02, w * 0.03, H * 0.025, 0.85) end
end
function EL.tower(g, X, Y, W, H, xf, top, wf, hf)
    local x, y, w, h = X + W * xf, Y + H * top, W * wf, H * hf
    g:rect(x, y, w, h, 0.55)
    g:border(x, y, w, h, T(g), 1)
    for r = 0, 6 do g:rect(x + w * 0.2, y + h * (0.08 + r * 0.13), w * 0.6, h * 0.05, 0.12) end
end
function EL.hangar(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.75
    halfdisc(g, x + w / 2, base, w / 2.2, 0.5, 0)
    g:rect(x + w * 0.3, base - H * 0.15, w * 0.4, H * 0.15, 0.9)
end
function EL.box(g, X, Y, W, H, x0, x1, top, bot)
    local x, y, w, h = X + W * x0, Y + H * top, W * (x1 - x0), H * (bot - top)
    g:rect(x, y, w, h, 0.4)
    for r = 1, 3 do g:rect(x, y + h * r / 4, w, 1, 0.55) end
    g:border(x, y, w, h, T(g), 1)
end
function EL.bubble(g, X, Y, W, H, xf, yf, rf)
    local cx, cy, r = X + W * xf, Y + H * yf, H * rf
    g:circle(cx, cy, r, 1)
    g:circle(cx, cy, r - T(g) * 2, 0.15)
    for k = -2, 2 do
        g:rect(cx + k * r / 3, cy - r * 0.8, 1, r * 1.6, 0.6)
        g:rect(cx - r * 0.8, cy + k * r / 3, r * 1.6, 1, 0.6)
    end
end
function EL.clock(g, X, Y, W, H, xf, yf)
    local cx, cy = X + W * xf, Y + H * yf
    g:circle(cx, cy, H * 0.08, 1)
    g:circle(cx, cy, H * 0.065, 0.05)
    local a = tick(g) * math.pi / 6
    if g.canvas then
        g:line(cx, cy, cx + math.sin(a) * H * 0.055, cy - math.cos(a) * H * 0.055, 1)
        g:line(cx, cy, cx + math.sin(a / 12) * H * 0.035, cy - math.cos(a / 12) * H * 0.035, 1)
    else
        g:rect(cx, cy - H * 0.05, math.max(2, W * 0.005), H * 0.05, 1)
    end
    g:rect(cx - H * 0.02, cy + H * 0.07, H * 0.03, H * 0.1, 0.05)
    g:border(cx - H * 0.02, cy + H * 0.07, H * 0.03, H * 0.1, 1, 1)
end
function EL.tiltdome(g, X, Y, W, H, xf, wf)
    local cx, w = X + W * xf, W * wf
    local base = Y + H * 0.78
    g:rect(cx - w / 2, base - H * 0.1, w, H * 0.1, 0.6)
    halfdisc(g, cx, base - H * 0.1, w / 2.3, 0.2, 0.25)
    for k = -3, 3 do g:rect(cx + k * w / 8, base - H * 0.38, 1, H * 0.28, 0.5) end
end
function EL.waterfall(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    g:rect(x, Y + H * 0.25, w, H * 0.4, 0.75)
    for k = 0, 4 do
        g:rect(x + w * (0.15 + k * 0.17), Y + H * 0.3, w * 0.06, H * 0.38, 0.1)
        for j = 0, 3 do
            g:rect(x + w * (0.15 + k * 0.17), Y + H * (0.3 + ((j * 0.1 + frame(g) * 0.025) % 0.38)), w * 0.06, 1, 0.35)
        end
    end
    g:rect(x - w * 0.2, Y + H * 0.65, w * 1.4, H * 0.08, 0.4)
end
function EL.oak(g, X, Y, W, H, xf, yf, rf)
    local cx, cy, r = X + W * xf, Y + H * yf, H * rf
    g:rect(cx - W * 0.012, cy, W * 0.024, H * 0.8 + Y - cy - H * 0.0, 0.85)
    g:circle(cx - r * 0.6, cy, r * 0.8, 0.65)
    g:circle(cx + r * 0.6, cy, r * 0.8, 0.6)
    g:circle(cx, cy - r * 0.5, r, 0.7)
end
function EL.cablebridge(g, X, Y, W, H, yf)
    local y = Y + H * yf
    local pyl = { 0.3, 0.7 }
    -- deck with a broken gap in the middle
    g:rect(X, y, W * 0.47, H * 0.04, 0.85)
    g:rect(X + W * 0.53, y, W * 0.47, H * 0.04, 0.85)
    for _, p in ipairs(pyl) do
        local px = X + W * p
        g:rect(px - W * 0.012, Y + H * 0.08, W * 0.024, y - Y - H * 0.08 + H * 0.25, 0.9)
        for k = 1, 6 do
            for side = -1, 1, 2 do
                for t = 0, 1, 0.08 do
                    local cx = px + side * W * 0.022 * k * t * 6
                    local cy = Y + H * 0.1 + t * (y - Y - H * 0.1)
                    if side == 1 and p == 0.3 and cx > X + W * 0.47 then break end
                    if side == -1 and p == 0.7 and cx < X + W * 0.53 then break end
                    g:rect(cx, cy, 2, 2, 0.35)
                end
            end
        end
    end
end
function EL.fountain(g, X, Y, W, H, xf)
    local cx = X + W * xf
    local base = Y + H * 0.62
    g:rect(cx - W * 0.16, base - H * 0.06, W * 0.32, H * 0.06, 0.6)
    g:rect(cx - W * 0.1, base - H * 0.18, W * 0.2, H * 0.05, 0.6)
    g:rect(cx - W * 0.015, base - H * 0.18, W * 0.03, H * 0.12, 0.6)
    g:rect(cx - W * 0.05, base - H * 0.28, W * 0.1, H * 0.04, 0.6)
    for k = -2, 2 do
        local jh = H * (0.22 + 0.05 * ({ 0, 1, 2, 1 })[(frame(g) + k + 2) % 4 + 1] / 2)
        g:rect(cx + k * W * 0.02, base - H * 0.28 - jh, math.max(2, W * 0.004), jh, 0.25)
        g:circle(cx + k * W * 0.02, base - H * 0.28 - jh, W * 0.006, 0.15)
    end
end
function EL.train(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.78
    g:rect(x, base - H * 0.22, W * 0.22, H * 0.14, 0.9)
    g:rect(x + W * 0.22, base - H * 0.32, W * 0.1, H * 0.24, 0.85)
    g:rect(x + W * 0.03, base - H * 0.34, W * 0.03, H * 0.12, 0.9)
    smoke(g, x + W * 0.045, base - H * 0.36, H, W)
    for k = 0, 3 do g:circle(x + W * (0.04 + k * 0.08), base - H * 0.05, H * 0.05, 0.95) end
    g:rect(x - W * 0.05, base, W * 0.45, math.max(2, H * 0.015), 0.6)
end
function EL.wheel(g, X, Y, W, H, xf, rf)
    local cx, r = X + W * xf, H * rf
    local cy = Y + H * 0.82 - r - H * 0.06
    g:circle(cx, cy, r, 1)
    g:circle(cx, cy, r - math.max(2, T(g) * 2), 0.03)
    for a = 0, 11 do
        local ang = a * math.pi / 6 + tick(g) * math.pi / 24
        for t = 0.1, 1, 0.1 do g:rect(cx + math.cos(ang) * r * t, cy + math.sin(ang) * r * t, 2, 2, 0.6) end
        g:rect(cx + math.cos(ang) * r - W * 0.012, cy + math.sin(ang) * r, W * 0.024, H * 0.035, 0.85)
    end
    g:circle(cx, cy, r * 0.1, 1)
    g:rect(cx - W * 0.06, cy, W * 0.012, Y + H * 0.82 - cy, 0.85)
    g:rect(cx + W * 0.05, cy, W * 0.012, Y + H * 0.82 - cy, 0.85)
end
function EL.volcano(g, X, Y, W, H, xf)
    local x = X + W * xf
    A.tri(g, x, Y + H * 0.3, W * 0.3, H * 0.5, 0.7)
    g:rect(x + W * 0.12, Y + H * 0.3, W * 0.06, H * 0.05, 0.95)
    smoke(g, x + W * 0.15, Y + H * 0.26, H, W)
end
function EL.coaster(g, X, Y, W, H, xf)
    local cx, cy, r = X + W * xf + W * 0.1, Y + H * 0.45, H * 0.22
    g:circle(cx, cy, r, 0.9)
    g:circle(cx, cy, r - math.max(3, T(g) * 3), 0.03)
    for k = 0, 4 do g:rect(X + W * xf + k * W * 0.05, cy, math.max(2, W * 0.005), Y + H * 0.8 - cy, 0.6) end
    g:rect(X + W * (xf - 0.05), Y + H * 0.67, W * 0.35, math.max(2, H * 0.02), 0.85)
    local a = tick(g) * math.pi / 3
    g:rect(cx + math.cos(a) * r - W * 0.015, cy + math.sin(a) * r - H * 0.02, W * 0.03, H * 0.04, 1)
end
function EL.droptower(g, X, Y, W, H, xf)
    local x = X + W * xf
    g:rect(x - W * 0.012, Y + H * 0.05, W * 0.024, H * 0.75, 0.85)
    local cy = ({ 0.1, 0.35, 0.68, 0.35 })[frame(g) + 1]
    g:rect(x - W * 0.04, Y + H * cy, W * 0.08, H * 0.05, 0.4)
end
function EL.belltower(g, X, Y, W, H, xf)
    local x = X + W * xf - W * 0.06
    local w = W * 0.12
    g:rect(x, Y + H * 0.22, w, H * 0.58, 0.55)
    for r = 1, 10 do g:rect(x, Y + H * (0.22 + r * 0.055), w, 1, 0.75) end
    g:circle(x + w / 2, Y + H * 0.32, w * 0.3, 0.05)
    g:rect(x + w / 2, Y + H * 0.26, 2, H * 0.06, 1)
    g:rect(x + w * 0.25, Y + H * 0.42, w * 0.5, H * 0.1, 0.9)
    A.tri(g, x - w * 0.05, Y + H * 0.02, w * 1.1, H * 0.2, 0.75)
end
function EL.bathouse(g, X, Y, W, H, xf)
    local x = X + W * xf
    g:rect(x + W * 0.04, Y + H * 0.42, W * 0.02, H * 0.38, 0.85)
    g:rect(x, Y + H * 0.2, W * 0.1, H * 0.22, 0.6)
    A.tri(g, x - W * 0.01, Y + H * 0.1, W * 0.12, H * 0.1, 0.85)
    for k = 1, 4 do g:rect(x, Y + H * (0.2 + k * 0.044), W * 0.1, 1, 0.9) end
end
function EL.screendome(g, X, Y, W, H, xf)
    local cx = X + W * xf
    local base = Y + H * 0.8
    halfdisc(g, cx, base, H * 0.45, 0.25, 0)
    for k = -4, 4 do g:rect(cx + k * H * 0.09, base - H * 0.42, 1, H * 0.42, 0.55) end
    for r = 1, 4 do g:rect(cx - H * 0.45, base - r * H * 0.09, H * 0.9, 1, 0.55) end
end
function EL.sinkhole(g, X, Y, W, H, xf)
    local cx = X + W * xf
    local top = Y + H * 0.35
    for r = 0, 6 do
        local w = W * (0.7 - r * 0.09)
        g:rect(cx - w / 2, top + r * H * 0.08, w, H * 0.08 + 1, 0.35 + r * 0.08)
    end
    g:rect(cx - W * 0.05, top + H * 0.52, W * 0.1, H * 0.05, 0.3)
end
function EL.pine(g, X, Y, W, H, xf)
    local x = X + W * xf
    A.tri(g, x - W * 0.05, Y + H * 0.1, W * 0.1, H * 0.6, 0.8)
    g:rect(x - W * 0.008, Y + H * 0.7, W * 0.016, H * 0.15, 0.9)
end
function EL.grass(g, X, Y, W, H, yf)
    for k = 1, 60 do
        local hh = hash(k, 9, 4)
        local sw = ((k + frame(g)) % 4 == 0) and 1 or 0
        g:rect(X + W * (hh % 100) / 100 + sw, Y + H * (yf + (floor(hh / 100) % 35) / 100), math.max(1, W / 300), H * 0.05, 0.6)
    end
end
function EL.obstower(g, X, Y, W, H, xf)
    local x = X + W * xf
    g:rect(x - W * 0.05, Y + H * 0.25, W * 0.1, H * 0.04, 0.85)
    g:rect(x - W * 0.045, Y + H * 0.29, W * 0.01, H * 0.5, 0.85)
    g:rect(x + W * 0.035, Y + H * 0.29, W * 0.01, H * 0.5, 0.85)
    for k = 1, 3 do g:rect(x - W * 0.045, Y + H * (0.29 + k * 0.12), W * 0.09, math.max(1, H * 0.01), 0.7) end
    A.tri(g, x - W * 0.06, Y + H * 0.15, W * 0.12, H * 0.1, 0.8)
end
function EL.oldcap(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.8
    g:rect(x, base - H * 0.3, W * 0.36, H * 0.3, 0.1)
    g:border(x, base - H * 0.3, W * 0.36, H * 0.3, T(g), 1)
    halfdisc(g, x + W * 0.18, base - H * 0.3, W * 0.07, 0.3, 0)
    for k = 0, 5 do
        g:rect(x + W * (0.02 + k * 0.055), base - H * 0.2, W * 0.03, H * 0.07, 0.85)
        g:rect(x + W * (0.02 + k * 0.055) + W * 0.03, base - H * 0.2, W * 0.025, H * 0.07, 0.1)
    end
    for k = 0, 3 do g:rect(x + W * (0.05 + k * 0.09), base - H * 0.12, W * 0.015, H * 0.12, 0.55) end
end
function EL.arches(g, X, Y, W, H, x0, x1)
    local x, w = X + W * x0, W * (x1 - x0)
    local top = Y + H * 0.25
    g:rect(x, top, w, Y + H * 0.8 - top, 0.6)
    for r = 1, 10 do g:rect(x, top + H * r * 0.055, w, 1, 0.75) end
    for row = 0, 1 do
        for k = 0, 8 do
            local ax = x + w * (0.03 + k * 0.11)
            local ay = top + H * (0.08 + row * 0.25)
            g:rect(ax, ay + H * 0.05, w * 0.06, H * 0.14, 0.95)
            g:circle(ax + w * 0.03, ay + H * 0.05, w * 0.03, 0.95)
        end
    end
end
function EL.cottage(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.73
    g:rect(x, base - H * 0.18, W * 0.2, H * 0.18, 0.1)
    g:border(x, base - H * 0.18, W * 0.2, H * 0.18, T(g), 1)
    A.tri(g, x - W * 0.02, base - H * 0.32, W * 0.24, H * 0.14, 0.6)
    g:rect(x + W * 0.08, base - H * 0.1, W * 0.04, H * 0.1, 0.9)
end
function EL.church(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.8
    g:rect(x, base - H * 0.3, W * 0.25, H * 0.3, 0.12)
    g:border(x, base - H * 0.3, W * 0.25, H * 0.3, T(g), 1)
    A.tri(g, x - W * 0.01, base - H * 0.42, W * 0.27, H * 0.12, 0.55)
    g:rect(x + W * 0.25, base - H * 0.55, W * 0.08, H * 0.55, 0.12)
    g:border(x + W * 0.25, base - H * 0.55, W * 0.08, H * 0.55, T(g), 1)
    g:circle(x + W * 0.29, base - H * 0.45, W * 0.018, 0.9)
    g:rect(x + W * 0.1, base - H * 0.15, W * 0.05, H * 0.15, 0.9)
end
function EL.councilhouse(g, X, Y, W, H, xf)
    local cx = X + W * xf + W * 0.12
    halfdisc(g, cx, Y + H * 0.8, W * 0.17, 0.65, 0)
    A.tri(g, cx - W * 0.08, Y + H * 0.38, W * 0.16, H * 0.12, 0.7)
    for k = 0, 8 do g:rect(cx - W * 0.16 + k * W * 0.04, Y + H * 0.62, 1, H * 0.18, 0.8) end
end
function EL.mound(g, X, Y, W, H, xf, wf, hf)
    local x, w = X + W * xf, W * wf
    local base = Y + H * 0.8
    local steps = 8
    for i = 0, steps - 1 do
        local ww = w * (1 - i * 0.07)
        g:rect(x + (w - ww) / 2, base - H * hf * (i + 1) / steps, ww, H * hf / steps + 1, 0.4 + (i % 2) * 0.05)
    end
end
function EL.freedomtower(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.82
    g:rect(x, base - H * 0.3, W * 0.3, H * 0.3, 0.12)
    g:border(x, base - H * 0.3, W * 0.3, H * 0.3, T(g), 1)
    g:rect(x + W * 0.1, base - H * 0.65, W * 0.1, H * 0.35, 0.15)
    g:border(x + W * 0.1, base - H * 0.65, W * 0.1, H * 0.35, T(g), 1)
    g:rect(x + W * 0.12, base - H * 0.75, W * 0.06, H * 0.1, 0.4)
    halfdisc(g, x + W * 0.15, base - H * 0.75, W * 0.03, 0.6, 0)
    for r = 0, 3 do g:rect(x + W * 0.13, base - H * (0.6 - r * 0.08), W * 0.04, H * 0.04, 0.8) end
end
function EL.shopfront(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.8
    g:rect(x, base - H * 0.42, W * 0.27, H * 0.42, 0.3 + hash(floor(xf * 100), 1, 2) % 3 * 0.12)
    for k = 0, 5 do g:rect(x + W * k * 0.045, base - H * 0.3, W * 0.045, H * 0.07, k % 2 == 0 and 0.9 or 0.05) end
    g:rect(x + W * 0.03, base - H * 0.2, W * 0.12, H * 0.12, 0.1)
    g:rect(x + W * 0.18, base - H * 0.2, W * 0.06, H * 0.2, 0.85)
end
function EL.table(g, X, Y, W, H, xf)
    local x = X + W * xf
    local y = Y + H * 0.83
    g:rect(x, y, W * 0.18, H * 0.03, 0.9)
    g:rect(x + W * 0.08, y, W * 0.02, H * 0.12, 0.9)
    for k = 0, 3 do g:rect(x + W * (0.02 + k * 0.04), y - H * 0.02, W * 0.02, H * 0.02, 0.05) end
    A.sprite(g, "human", x - W * 0.1, y - H * 0.18, W * 0.1, H * 0.3)
    A.sprite(g, "human", x + W * 0.18, y - H * 0.18, W * 0.1, H * 0.3)
end
function EL.muralwall(g, X, Y, W, H, xf, wf)
    local x, w = X + W * xf, W * wf
    local top = Y + H * 0.2
    local h = Y + H * 0.82 - top
    g:rect(x, top, w, h, 0.1)
    g:border(x, top, w, h, T(g), 1)
    local seed = floor(xf * 100)
    for k = 1, 6 do
        local hh = hash(seed, k, 3)
        local px, py = x + w * (hh % 80) / 100, top + h * (floor(hh / 80) % 70) / 100
        local kind = hh % 3
        if kind == 0 then g:circle(px + w * 0.08, py + h * 0.12, h * 0.12, 0.3 + (hh % 5) * 0.12)
        elseif kind == 1 then A.tri(g, px, py, w * 0.2, h * 0.25, 0.4 + (hh % 4) * 0.12)
        else for r = 0, 3 do g:rect(px, py + r * h * 0.05, w * 0.22, h * 0.025, 0.85) end end
    end
end
function EL.decohotel(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.8
    local w = W * 0.28
    local lvl = 0.12 + hash(floor(xf * 100), 2, 2) % 3 * 0.1
    g:rect(x, base - H * 0.45, w, H * 0.45, lvl)
    g:rect(x + w * 0.3, base - H * 0.58, w * 0.4, H * 0.13, lvl)
    g:rect(x + w * 0.44, base - H * 0.7, w * 0.12, H * 0.12, lvl)
    for r = 0, 2 do g:rect(x, base - H * (0.38 - r * 0.11), w, H * 0.02, 0.7) end
    if (tick(g) + floor(xf * 10)) % 5 ~= 0 then
        g:border(x + w * 0.2, base - H * 0.55, w * 0.6, H * 0.07, math.max(1, T(g)) * 2, 0.9)
    end
    g:border(x, base - H * 0.45, w, H * 0.45, T(g), 1)
end
function EL.cruiseship(g, X, Y, W, H, xf)
    local x = X + W * xf
    local wl = Y + H * 0.72
    g:rect(x, wl - H * 0.15, W * 0.84, H * 0.15, 0.85)
    A.tri(g, x + W * 0.84, wl - H * 0.15, W * 0.06, H * 0.15, 0.85)
    for d = 0, 4 do
        local dw = W * (0.75 - d * 0.04)
        g:rect(x + W * 0.04, wl - H * (0.22 + d * 0.07), dw, H * 0.07, 0.06)
        g:border(x + W * 0.04, wl - H * (0.22 + d * 0.07), dw, H * 0.07, 1, 0.8)
        for k = 0, 22 do g:rect(x + W * 0.06 + k * dw / 24, wl - H * (0.2 + d * 0.07), dw / 60, H * 0.03, 0.75) end
    end
    g:rect(x + W * 0.55, wl - H * 0.62, W * 0.07, H * 0.15, 0.8)
    g:rect(x + W * 0.55, wl - H * 0.62, W * 0.07, H * 0.04, 0.2)
    smoke(g, x + W * 0.585, wl - H * 0.64, H, W)
end
function EL.villa(g, X, Y, W, H, xf)
    local x = X + W * xf
    local base = Y + H * 0.78
    g:rect(x, base - H * 0.42, W * 0.5, H * 0.42, 0.1)
    g:border(x, base - H * 0.42, W * 0.5, H * 0.42, T(g), 1)
    for k = 0, 7 do g:rect(x + W * (0.03 + k * 0.06), base - H * 0.32, W * 0.02, H * 0.32, 0.6) end
    for k = 0, 7 do g:rect(x + W * (0.03 + k * 0.06), base - H * 0.39, W * 0.03, H * 0.04, 0.8) end
    for k = 0, 3 do g:rect(x - W * 0.08 + k * W * 0.02, base + k * H * 0.0, W * 0.66 - k * 0.0, H * 0.02, 0.55) end
    A.tri(g, x - W * 0.02, base - H * 0.52, W * 0.54, H * 0.1, 0.55)
end
function EL.medtower(g, X, Y, W, H, xf)
    local x = X + W * xf
    local w = W * 0.1
    local top = Y + H * 0.12
    local base = Y + H * 0.78
    g:rect(x, top, w, base - top, 0.15)
    g:border(x, top, w, base - top, T(g), 1)
    for r = 0, 2 do
        local wy = top + H * (0.08 + r * 0.16)
        g:rect(x + w * 0.3, wy + H * 0.02, w * 0.4, H * 0.08, 0.85)
        g:circle(x + w * 0.5, wy + H * 0.02, w * 0.2, 0.85)
    end
    A.tri(g, x - w * 0.15, top - H * 0.1, w * 1.3, H * 0.1, 0.6)
    g:rect(x + w * 0.45, top - H * 0.16, math.max(2, W * 0.005), H * 0.06, 0.9)
end
-- helicopter parked on a landing pad, nose to the left, rotor turning slowly
function EL.helipad(g, X, Y, W, H, xf, yf)
    g:rect(X + W * (xf - 0.02), Y + H * yf, W * 0.26, H * 0.03, 0.6)
    g:rect(X + W * (xf + 0.04), Y + H * yf, W * 0.06, H * 0.012, 0.05)
end
-- flying = true: no pad below it, and it bobs in the air
function EL.helicopter(g, X, Y, W, H, xf, yf, flying)
    local x, base = X + W * xf, Y + H * yf
    local px = math.max(1, W / 260)
    local cx, cy = x + W * 0.07, base - H * 0.15
    if flying then
        base = base + wob(g, H * 0.015)
        cy = base - H * 0.15
    else
        EL.helipad(g, X, Y, W, H, xf, yf)
    end
    -- tail boom, fin and tail rotor
    g:poly({ cx + W * 0.03, cy - H * 0.05, x + W * 0.215, cy - H * 0.045, x + W * 0.215, cy - H * 0.015, cx + W * 0.03, cy + H * 0.04 }, 0.85)
    g:poly({ x + W * 0.195, cy - H * 0.03, x + W * 0.21, cy - H * 0.14, x + W * 0.225, cy - H * 0.14, x + W * 0.22, cy - H * 0.02 }, 0.85)
    if frame(g) % 2 == 0 then
        g:rect(x + W * 0.216, cy - H * 0.16, px, H * 0.12, 0.45)
    else
        g:rect(x + W * 0.2, cy - H * 0.1, W * 0.034, px, 0.45)
    end
    -- cabin, windows, stripe
    g:ellipse(cx, cy, W * 0.065, H * 0.095, 0.85)
    g:ellipse(cx - W * 0.03, cy - H * 0.02, W * 0.026, H * 0.05, 0.1)
    g:rect(cx + W * 0.004, cy - H * 0.055, W * 0.016, H * 0.05, 0.1)
    g:rect(cx + W * 0.026, cy - H * 0.055, W * 0.014, H * 0.05, 0.1)
    g:rect(cx - W * 0.05, cy + H * 0.035, W * 0.1, px, 0.1)
    -- skids
    g:rect(cx - W * 0.03, cy + H * 0.08, px, H * 0.06, 1)
    g:rect(cx + W * 0.03, cy + H * 0.08, px, H * 0.06, 1)
    g:rect(cx - W * 0.06, base - H * 0.015, W * 0.12, H * 0.015, 1)
    -- mast and main rotor
    g:rect(cx - px, cy - H * 0.15, 2 * px, H * 0.07, 1)
    local half = W * ({ 0.13, 0.08, 0.03, 0.08 })[frame(g) + 1]
    g:rect(cx - half, cy - H * 0.16, 2 * half, math.max(1, H * 0.014), 1)
end
-- security guard: dark suit, sunglasses, hands folded
function EL.guard(g, X, Y, W, H, xf, yf, size)
    local u = H * (size or 0.02)
    local x, base = X + W * xf, Y + H * yf
    local look = ({ 0, 0, 1, 0 })[(frame(g) + floor(xf * 20)) % 4 + 1]
    g:rect(x - 3 * u, base - 5 * u, 2.4 * u, 5 * u, 1)
    g:rect(x + 0.6 * u, base - 5 * u, 2.4 * u, 5 * u, 1)
    g:rect(x - 3.5 * u, base - 12 * u, 7 * u, 7.5 * u, 0.92)
    g:poly({ x - 1.5 * u, base - 12 * u, x + 1.5 * u, base - 12 * u, x, base - 8 * u }, 0)
    g:rect(x - 1.5 * u, base - 7.5 * u, 3 * u, 1.2 * u, 0.3)
    g:rect(x - 2 * u, base - 16 * u, 4 * u, 4 * u, 0.3)
    g:rect(x - 2 * u, base - 17 * u, 4 * u, 1.4 * u, 1)
    g:rect(x - 2 * u + look, base - 14.8 * u, 4 * u, 1.2 * u, 1)
end
-- helicopter pilot: helmet, flight suit, one arm waving
function EL.pilot(g, X, Y, W, H, xf, yf)
    local u = H * 0.016
    local x, base = X + W * xf, Y + H * yf
    local wave = ({ -2, 0, 2, 0 })[frame(g) + 1] * u
    g:rect(x - 2.6 * u, base - 5 * u, 2.2 * u, 5 * u, 0.75)
    g:rect(x + 0.4 * u, base - 5 * u, 2.2 * u, 5 * u, 0.75)
    g:rect(x - 3 * u, base - 12 * u, 6 * u, 7.5 * u, 0.6)
    g:rect(x - 0.4 * u, base - 12 * u, math.max(1, 0.8 * u), 7 * u, 0.95)
    g:rect(x + 2.6 * u, base - 11.5 * u, 1.8 * u, 6 * u, 0.7)
    g:line(x - 2.5 * u, base - 11 * u, x - 5 * u + wave, base - 18 * u, 0.7, math.max(2, 1.6 * u))
    g:circle(x - 5 * u + wave, base - 18.6 * u, 1.2 * u, 0.3)
    g:rect(x - 1.8 * u, base - 15.5 * u, 3.6 * u, 3.5 * u, 0.3)
    g:circle(x, base - 15.6 * u, 2.6 * u, 0.95)
    g:rect(x - 1.8 * u, base - 15 * u, 3.6 * u, 1.6 * u, 0.15)
end
-- the Florida shore falling behind
function EL.coast(g, X, Y, W, H, yf)
    local y = Y + H * yf
    g:poly({ X, y - H * 0.02, X + W * 0.14, y, X + W * 0.24, y + H * 0.05, X + W * 0.12, y + H * 0.12, X, y + H * 0.17 }, pat(0.15, 0.27, "noise"))
end
-- estate wall with a barred gate between x0 and x1
function EL.gate(g, X, Y, W, H, x0, x1)
    local top, base = Y + H * 0.68, Y + H * 0.93
    local px = math.max(1, W / 260)
    for _, s in ipairs({ { 0, x0 }, { x1, 1 } }) do
        g:rect(X + W * s[1], top, W * (s[2] - s[1]), base - top, pat(0.18, 0.28, "brick"))
        g:rect(X + W * s[1], top - H * 0.02, W * (s[2] - s[1]), H * 0.03, 0.8)
    end
    for _, xf in ipairs({ x0, x1 }) do
        g:rect(X + W * (xf - 0.015), top - H * 0.08, W * 0.03, base - top + H * 0.08, 0.35)
        g:border(X + W * (xf - 0.015), top - H * 0.08, W * 0.03, base - top + H * 0.08, T(g), 1)
        g:circle(X + W * xf, top - H * 0.1, H * 0.03, 0.9)
    end
    local n = 12
    for k = 1, n - 1 do
        g:rect(X + W * (x0 + (x1 - x0) * k / n), top - H * 0.03, px, base - top + H * 0.03, 1)
    end
    g:rect(X + W * x0, top, W * (x1 - x0), px, 1)
    g:rect(X + W * x0, base - H * 0.05, W * (x1 - x0), px, 1)
end
function EL.barge(g, X, Y, W, H, xf)
    local x = X + W * xf
    g:rect(x, Y + H * 0.84, W * 0.3, H * 0.06, 0.45)
    g:rect(x + W * 0.05, Y + H * 0.79, W * 0.2, H * 0.05, 0.4)
    g:rect(x + W * 0.13, Y + H * 0.73, W * 0.04, H * 0.06, 0.4)
end

function EL.walkers(g, X, Y, W, H, yf, n) A.walkers(g, X, Y, W, H, Y + H * yf, n) end

function A.composed(g, spec, x, y, w, h)
    g.__sw = w
    for _, e in ipairs(spec) do
        local fn = EL[e[1]]
        if fn then
            fn(g, x, y, w, h, unpack(e, 2))
        end
    end
end

-- dithered sky, sun, drifting clouds
local function sky(g, x, y, w, h)
    local bands = {
        { 0.00, 0.10, pat(0.24, 0.14, "check") },
        { 0.10, 0.22, pat(0.14, 0.07, "check") },
        { 0.22, 0.36, pat(0.07, 0.02, "dots") },
        { 0.36, 0.52, pat(0.02, 0.08, "sparse") },
        { 0.52, 1.00, 0.02 },
    }
    for _, bnd in ipairs(bands) do
        g:rect(x, y + h * bnd[1], w, h * (bnd[2] - bnd[1]) + 1, bnd[3])
    end
    g:circle(x + w * 0.82, y + h * 0.22, h * 0.13, pat(0.12, 0.2, "check"))
    g:circle(x + w * 0.82, y + h * 0.22, h * 0.10, 0.06)
    for _, c in ipairs({ { 0.1, 0.12, 1.0 }, { 0.55, 0.2, 0.7 }, { 0.85, 0.08, 0.8 } }) do
        local cx = x + w * c[1]
        local cy = y + h * c[2]
        local sz = h * 0.05 * c[3]
        g:ellipse(cx, cy + sz * 0.5, sz * 3.2, sz * 0.9, 0.12)
        g:ellipse(cx, cy, sz * 2.6, sz, 0.0)
        g:ellipse(cx + sz * 1.2, cy - sz * 0.6, sz * 1.5, sz, 0.0)
        g:ellipse(cx - sz * 1.0, cy - sz * 0.3, sz * 1.2, sz * 0.8, 0.0)
    end
end

-- a few birds in the sky (static: the sky does not animate)
local function birds(g, x, y, w, h)
    for i = 0, 2 do
        local bx = x + (0.2 + i * 0.27) * w
        local by = y + h * (0.1 + i * 0.07)
        local up = i % 2 == 0
        if up then
            g:line(bx - 3, by - 2, bx, by, 0.85)
            g:line(bx, by, bx + 3, by - 2, 0.85)
        else
            g:line(bx - 3, by + 1, bx, by, 0.85)
            g:line(bx, by, bx + 3, by + 1, 0.85)
        end
    end
end

-- subtle film grain on mid-tone areas (gives flat fills a dithered texture)
local function grain(g)
    local d, w = g.d, g.w
    for yy = 0, g.h - 1 do
        local base = yy * w + 1
        for xx = 0, w - 1 do
            if (xx * 7 + yy * 13 + xx * yy) % 17 == 0 then
                local v = d[base + xx]
                if v and v >= 0.25 and v <= 0.9 then d[base + xx] = v + 0.1 end
            end
        end
    end
end

-- distant treeline / shore along the horizon
local function far(g, x, y, w, h)
    local lv = pat(0.13, 0.22, "check")
    for i = 0, 24 do
        local cx = x + w * i / 24
        local r = h * (0.04 + (hash(i, 7, 3) % 4) * 0.012)
        g:circle(cx, y + h * 0.62, r, lv)
    end
    g:rect(x, y + h * 0.62, w, h * 0.2, lv)
end

-- little people walking along a street or quay
local function walkers(g, x, y, w, h, gy, n)
    local t = tick(g)
    for i = 1, n or 2 do
        local speed = 0.012 + i * 0.004
        local dir = (i % 2 == 0) and -1 or 1
        local px = ((i * 0.37 + dir * t * speed) % 1.1) - 0.05
        local fy = gy - h * 0.13 + (((t + i) % 2 == 0) and 0 or -1)
        A.sprite(g, (i % 3 == 0) and "gunman" or "human", x + w * px, fy, w * 0.045, h * 0.13)
    end
end
A.walkers = walkers

local function scene_raw(g, kind, x, y, w, h)
    g.__sw = w
    sky(g, x, y, w, h)
    far(g, x, y, w, h)
    local ground = y + h * 0.78
    local f, t = frame(g), tick(g)
    if A.specs and A.specs[kind] then
        A.composed(g, A.specs[kind], x, y, w, h)
    elseif kind == "outpost" then
        animated_water(g, x, ground, w, y + h)
        -- containers
        for i = 0, 3 do
            local cx = x + w * (0.08 + i * 0.13)
            g:rect(cx, ground - h * 0.2, w * 0.12, h * 0.2, pat(0.45 + (i % 2) * 0.25, 0.55 + (i % 2) * 0.25, "vline"))
            g:rect(cx, ground - h * 0.2, w * 0.12, 1, 0.9)
            g:rect(cx + w * 0.01, ground - h * 0.18, 1, h * 0.16, 0.9)
            g:rect(cx + w * 0.1, ground - h * 0.18, 1, h * 0.16, 0.9)
        end
        g:rect(x + w * 0.07, ground - h * 0.24, w * 0.2, h * 0.04, pat(0.55, 0.7, "check"))
        -- radio mast with blinking light
        g:rect(x + w * 0.66, y + h * 0.12, math.max(2, w * 0.008), ground - y - h * 0.12, 1)
        g:rect(x + w * 0.62, y + h * 0.2, w * 0.09, math.max(1, h * 0.015), 1)
        g:rect(x + w * 0.63, y + h * 0.34, w * 0.07, math.max(1, h * 0.015), 1)
        g:circle(x + w * 0.664, y + h * 0.1, h * 0.025, f % 2 == 0 and 0.0 or 0.6)
        -- waving flag
        g:rect(x + w * 0.55, y + h * 0.3, math.max(2, w * 0.006), ground - y - h * 0.3, 0.9)
        EL.flag(g, x, y, w, h, 0.55, 0.3, { 0.7, 0.35, 0.7 })
        palm(g, x + w * 0.85, ground, h * 0.6)
        g:rect(x, ground - h * 0.03, w, h * 0.03, pat(0.8, 0.9, "check"))
        walkers(g, x, y, w, h, ground - h * 0.03, 2)
    elseif kind == "city" then
        animated_water(g, x, ground, w, y + h)
        skyline(g, x, y + h * 0.1, w, ground - y - h * 0.1, 7, true)
    elseif kind == "drowned" then
        skyline(g, x, y + h * 0.08, w, ground - y - h * 0.08, 13, false)
        local wl = y + h * 0.62
        animated_water(g, x, wl, w, y + h)
        -- reflections
        for k = 0, 6 do
            g:rect(x + w * (0.05 + k * 0.14) + (t % 2), wl + h * 0.05, w * 0.05, 1, 0.65)
        end
        -- flickering neon signs
        for k = 0, 2 do
            if (t + k) % 4 ~= 0 then
                local nx = x + w * (0.12 + k * 0.3)
                g:border(nx, y + h * (0.22 + k * 0.05), w * 0.1, h * 0.06, 2, 0)
            end
        end
        -- boat moving between towers
        local bx = x + w * (0.1 + ((t * 0.02) % 0.8))
        g:rect(bx, wl + h * 0.12, w * 0.16, h * 0.05, 1)
        g:rect(bx + w * 0.06, wl + h * 0.06, w * 0.05, h * 0.06, 0.8)
    elseif kind == "rocket" then
        g:rect(x, ground, w, y + h - ground, pat(0.25, 0.35, "noise"))
        -- launch tower with cross-bracing and a crew arm
        local px = math.max(1, w / 260)
        local tx, tw = x + w * 0.36, w * 0.055
        local ttop = y + h * 0.1
        g:rect(tx, ttop, tw, ground - ttop, pat(0.45, 0.6, "check"))
        g:rect(tx, ttop, px, ground - ttop, 0.95)
        g:rect(tx + tw - px, ttop, px, ground - ttop, 0.95)
        for k = 0, 7 do
            local ky = ttop + (ground - ttop) * k / 8
            g:rect(tx, ky, tw, px, 0.95)
            g:line(tx, ky, tx + tw, ky + (ground - ttop) / 8, 0.9)
        end
        g:rect(tx + tw * 0.45, y + h * 0.01, px, h * 0.09, 0.9)
        -- slim white two-stage booster: wide fairing, black interstage,
        -- grid fins and folded landing legs
        local cx, rw = x + w * 0.5, w * 0.027
        local rx = cx - rw / 2
        local fw = rw * 1.6
        local base = ground - h * 0.05
        local function body(bx, by, bw, bh)
            g:rect(bx, by, bw, bh, 0.0)
            g:rect(bx + bw * 0.68, by, bw * 0.32, bh, pat(0.12, 0.3, "check"))
            g:rect(bx - px, by, px, bh, 0.9)
            g:rect(bx + bw, by, px, bh, 0.9)
        end
        body(rx, y + h * 0.24, rw, base - y - h * 0.24)
        body(cx - fw / 2, y + h * 0.13, fw, h * 0.09)
        for k = 0, 11 do -- pointed nose cone
            local q = k / 12
            local hw = fw / 2 * (1 - q ^ 1.8)
            local ny = y + h * 0.13 - h * 0.11 * (k + 1) / 12
            g:rect(cx - hw - px, ny, 2 * hw + 2 * px, h * 0.01 + 1, 0.9)
            g:rect(cx - hw, ny + px, 2 * hw, h * 0.01 + 1, 0.0)
        end
        g:poly({ cx - fw / 2 - px, y + h * 0.215, cx + fw / 2 + px, y + h * 0.215, rx + rw + px, y + h * 0.25, rx - px, y + h * 0.25 }, 0.55)
        g:rect(rx - px, y + h * 0.36, rw + 2 * px, h * 0.055, 1) -- interstage
        for _, side in ipairs({ -1, 1 }) do
            local ex = side < 0 and rx - px or rx + rw + px
            -- grid fin
            g:rect(side < 0 and ex - w * 0.016 or ex, y + h * 0.42, w * 0.016, h * 0.035, pat(0.95, 0.5, "check"))
            -- folded landing leg
            g:poly({ ex, base - h * 0.2, ex + side * w * 0.012, base - h * 0.01, ex, base - h * 0.01 }, 0.95)
        end
        g:rect(rx, base - h * 0.13, rw, h * 0.13, pat(0.25, 0.5, "noise")) -- soot
        for k = 0, 2 do g:rect(rx + rw * (0.08 + k * 0.33), base, rw * 0.2, h * 0.02, 1) end
        -- crew arm to the upper stage, and the launch mount
        g:rect(tx + tw, y + h * 0.27, rx - tx - tw, h * 0.025, 0.85)
        g:rect(cx - w * 0.045, ground - h * 0.03, w * 0.09, h * 0.03, 0.9)
        -- venting steam
        for k = 0, 1 do
            local st = (t + k * 2) % 4
            g:ellipse(cx + (k == 0 and -1 or 1) * w * (0.045 + st * 0.02), ground - h * (0.02 + st * 0.03), w * (0.02 + st * 0.01), h * 0.03, 0.08)
        end
        g:rect(x + w * 0.7, ground - h * 0.1, w * 0.2, h * 0.1, pat(0.62, 0.72, "brick"))
        g:rect(x + w * 0.77, ground - h * 0.07, w * 0.06, h * 0.07, 1)
        reeds(g, x + w * 0.05, ground - h * 0.1, h * 0.25, 3, 3)
    elseif kind == "commune" then
        g:rect(x, ground, w, y + h - ground, pat(0.3, 0.42, "noise"))
        for i = 0, 2 do
            local hx = x + w * (0.08 + i * 0.28)
            g:rect(hx, ground - h * 0.18, w * 0.14, h * 0.18, pat(0.18, 0.26, "hline"))
            g:border(hx, ground - h * 0.18, w * 0.14, h * 0.18, 2, 1)
            A.tri(g, hx - w * 0.01, ground - h * 0.32, w * 0.16, h * 0.14, pat(0.7, 0.8, "diag"))
            g:rect(hx + w * 0.055, ground - h * 0.09, w * 0.03, h * 0.09, 0.9)
            g:rect(hx + w * 0.015, ground - h * 0.14, w * 0.03, h * 0.04, 0.6)
            if i == 1 then
                g:rect(hx + w * 0.1, ground - h * 0.36, w * 0.02, h * 0.08, 0.8)
                smoke(g, hx + w * 0.11, ground - h * 0.38, h, w)
            end
        end
        -- vegetable rows
        for r = 0, 2 do g:rect(x + w * 0.05, ground + h * (0.05 + r * 0.06), w * 0.6, 1, 0.65) end
        walkers(g, x, y, w, h, ground + h * 0.02, 2)
        g:circle(x + w * 0.83, ground - h * 0.38, h * 0.22, pat(0.6, 0.72, "fur"))
        g:circle(x + w * 0.74, ground - h * 0.3, h * 0.15, pat(0.55, 0.68, "fur"))
        g:rect(x + w * 0.81, ground - h * 0.2, w * 0.03, h * 0.2, 0.9)
    elseif kind == "market" then
        g:rect(x, ground, w, y + h - ground, pat(0.4, 0.5, "check"))
        for i = 0, 3 do
            local sx = x + w * (0.05 + i * 0.235)
            g:rect(sx, ground - h * 0.3, w * 0.2, h * 0.3, pat(0.12, 0.2, "hline"))
            for k = 0, 4 do
                g:rect(sx + k * w * 0.04, ground - h * 0.4, w * 0.02, h * 0.1, 0.85)
                g:rect(sx + k * w * 0.04 + w * 0.02, ground - h * 0.4, w * 0.02, h * 0.1, 0.3)
            end
            g:rect(sx + w * 0.02, ground - h * 0.18, w * 0.16, h * 0.06, 0.6)
            for k = 0, 3 do g:circle(sx + w * (0.04 + k * 0.04), ground - h * 0.2, h * 0.015, 0.75) end
        end
        -- crane with swinging hook
        g:rect(x + w * 0.9, y + h * 0.1, math.max(2, w * 0.01), ground - y - h * 0.4, 0.9)
        g:rect(x + w * 0.7, y + h * 0.1, w * 0.21, math.max(1, h * 0.015), 0.9)
        local hx = x + w * 0.74 + wob(g, w * 0.01)
        g:line(x + w * 0.74, y + h * 0.11, hx, y + h * 0.3, 0.8)
        g:rect(hx - 2, y + h * 0.3, 4, 3, 1)
        walkers(g, x, y, w, h, ground + h * 0.12, 3)
    elseif kind == "lighthouse" then
        animated_water(g, x, ground - h * 0.05, w, y + h)
        EL.lighthouse(g, x, y, w, h, 0.47, 0.78, 0.53)
        g:rect(x + w * 0.38, ground - h * 0.06, w * 0.2, h * 0.06, pat(0.55, 0.7, "noise"))
        palm(g, x + w * 0.15, ground - h * 0.02, h * 0.5)
    elseif kind == "capitol" then
        g:rect(x, ground, w, y + h - ground, pat(0.32, 0.42, "noise"))
        local tx = x + w * 0.43
        g:rect(tx, y + h * 0.1, w * 0.14, ground - y - h * 0.1, 0.55)
        g:rect(tx + w * 0.1, y + h * 0.1, w * 0.04, ground - y - h * 0.1, pat(0.62, 0.72, "check"))
        for wy = 0, 7 do
            g:rect(tx + w * 0.02, y + h * (0.14 + wy * 0.07), w * 0.1, math.max(1, h * 0.015), 0.85)
        end
        g:line(tx + w * 0.08, y + h * 0.1, tx + w * 0.06, y + h * 0.2, 0.05)
        g:line(tx + w * 0.06, y + h * 0.2, tx + w * 0.09, y + h * 0.32, 0.05)
        for _, dx in ipairs({ 0.2, 0.62 }) do
            g:rect(x + w * dx, ground - h * 0.22, w * 0.16, h * 0.22, pat(0.28, 0.36, "hline"))
            g:circle(x + w * (dx + 0.08), ground - h * 0.22, w * 0.05, pat(0.4, 0.5, "check"))
            for c = 0, 3 do
                g:rect(x + w * (dx + 0.015 + c * 0.04), ground - h * 0.18, w * 0.012, h * 0.18, 0.75)
            end
        end
        EL.flag(g, x, y, w, h, 0.5, 0.0, { 0.75, 0.2 })
        walkers(g, x, y, w, h, ground + h * 0.1, 2)
    elseif kind == "fort" then
        animated_water(g, x, ground, w, y + h)
        local fy = ground - h * 0.35
        g:rect(x + w * 0.1, fy, w * 0.8, h * 0.35, pat(0.55, 0.68, "brick"))
        for k = 0, 9 do
            g:rect(x + w * (0.1 + k * 0.08), fy - h * 0.06, w * 0.05, h * 0.06, 0.6)
        end
        g:rect(x + w * 0.1, fy + h * 0.3, w * 0.8, h * 0.05, 0.75)
        g:rect(x + w * 0.45, ground - h * 0.18, w * 0.1, h * 0.18, 1)
        g:circle(x + w * 0.5, ground - h * 0.18, w * 0.05, 1)
        g:rect(x + w * 0.5, fy - h * 0.3, math.max(2, w * 0.006), h * 0.24, 0.9)
        EL.flag(g, x, y, w, h, 0.5, 0.05, { 0.85, 0.2, 0.85 })
        for k = 0, 2 do g:rect(x + w * (0.2 + k * 0.25), fy + h * 0.1, w * 0.04, h * 0.02, 1) end
    elseif kind == "speedway" then
        g:rect(x, ground - h * 0.02, w, y + h - ground + h * 0.02, pat(0.65, 0.75, "noise"))
        for r = 0, 4 do
            g:rect(x + w * (0.05 + r * 0.02), ground - h * (0.1 + r * 0.08), w * (0.9 - r * 0.04), h * 0.06, pat(0.35 + (r % 2) * 0.2, 0.45 + (r % 2) * 0.2, "dots"))
        end
        g:rect(x + w * 0.05, ground - h * 0.55, w * 0.9, h * 0.04, 0.9)
        for _, dx in ipairs({ 0.12, 0.88 }) do
            g:rect(x + w * dx, y + h * 0.08, math.max(2, w * 0.008), h * 0.35, 0.9)
            g:rect(x + w * dx - w * 0.03, y + h * 0.06, w * 0.06, h * 0.05, f % 2 == 0 and 0.05 or 0.6)
        end
        g:rect(x, ground + h * 0.12, w, 1, 0.2)
        -- race car circling the track
        local cx = x + w * ((0.05 + t * 0.09) % 1.1 - 0.1)
        g:rect(cx, ground + h * 0.04, w * 0.14, h * 0.06, 1)
        g:rect(cx + w * 0.03, ground + h * 0.0, w * 0.07, h * 0.05, 1)
        g:circle(cx + w * 0.03, ground + h * 0.1, h * 0.03, 0.4)
        g:circle(cx + w * 0.11, ground + h * 0.1, h * 0.03, 0.4)
        g:ellipse(cx - w * 0.04, ground + h * 0.07, w * 0.03, h * 0.02, 0.2)
    elseif kind == "swamp" then
        animated_water(g, x, ground - h * 0.06, w, y + h)
        for i = 0, 4 do
            local tx = x + w * (0.05 + i * 0.2)
            g:poly({ tx - w * 0.015, ground - h * 0.06, tx + w * 0.005, y + h * 0.3, tx + w * 0.02, y + h * 0.3, tx + w * 0.04, ground - h * 0.06 }, 0.85)
            g:ellipse(tx, y + h * 0.27, w * 0.07, h * 0.04, pat(0.65, 0.78, "fur"))
            g:ellipse(tx + w * 0.02, y + h * 0.21, w * 0.05, h * 0.035, pat(0.62, 0.75, "fur"))
            for m = 0, 2 do
                g:rect(tx - w * 0.03 + m * w * 0.03, y + h * 0.3, 1, h * (0.08 + (m + i) % 3 * 0.04), 0.5)
            end
        end
        -- eyes in the water (blinking)
        g:rect(x + w * 0.55, ground - h * 0.02, w * 0.12, h * 0.03, 1)
        if f ~= 3 then
            g:circle(x + w * 0.57, ground - h * 0.03, h * 0.02, 0)
            g:circle(x + w * 0.63, ground - h * 0.03, h * 0.02, 0)
        end
        g:rect(x + w * 0.5 - (t % 4), ground, w * 0.2, 1, 0.25)
    else
        g:rect(x, ground, w, y + h - ground, 0.4)
    end
    birds(g, x, y, w, h)
    grain(g)
end

-- draw a location picture: rendered on a low-res canvas, shown as chunky pixels
function A.scene(g, kind, x, y, w, h, t)
    t = t or 0
    local scale = math.max(1, floor(w / 260))
    local cw, ch = floor(w / scale), floor(h / scale)
    local cv = PX.new(cw, ch, 0)
    cv.tick, cv.frame = t, t % 4
    scene_raw(cv, kind, 0, 0, cw, ch)
    g:pixels(cv, x + floor((w - cw * scale) / 2), y + floor((h - ch * scale) / 2), scale)
    g:border(x, y, w, h, math.max(2, floor(w / 200)), 1)
end

return A
