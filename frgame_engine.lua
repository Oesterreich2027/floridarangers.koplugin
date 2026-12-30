-- Florida Rangers: game engine (rules + screens).
-- Pure Lua: draws through a "gfx" adapter and receives taps as x/y,
-- so it runs unchanged inside KOReader and in the desktop test harness.

local D = require("frgame_data")
local M = require("frgame_map")
local A = require("frgame_art")
local FO = require("frgame_foes")
local TM = require("frgame_team")
local TI = require("frgame_title")
local C = require("frgame_citydata")
local CM = require("frgame_cities")

-- merge the city/fort content into the main tables (once)
if not D._merged then
    D._merged = true
    for _, k in ipairs({ "enemies", "weapons", "shops", "places", "fights", "rewards", "loot", "talk" }) do
        for id, v in pairs(C[k]) do D[k][id] = v end
    end
    D.spots = C.spots
    for pid, cid in pairs(C.city_entries) do
        table.insert(D.places[pid].actions, 1, { "Enter the city", "city:" .. cid })
    end
    D.talk_reveals = {
        archivist = { "keywest", "tallahassee", "shrine" },
        harbormaster = { "daytona" },
        fixer = { "keywest", "shrine" },
        sergeant = { "tallahassee" },
    }
    for id, v in pairs(C.talk_reveals) do D.talk_reveals[id] = v end
    A.specs = C.scenes
    -- the rocket launcher costs twice as much as the most expensive other weapon
    local top = 0
    for id, w in pairs(D.weapons) do
        if id ~= "rocket" and (w.price or 0) > top then top = w.price end
    end
    D.weapons.rocket.price = 2 * top
end

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local function rnd(a, b)
    if b < a then return a end
    return math.random(a, b)
end

local function roll(d)
    local t = d[3] or 0
    for _ = 1, d[1] do t = t + math.random(1, d[2]) end
    return t
end

local function dice_str(d)
    local s = d[1] .. "d" .. d[2]
    if (d[3] or 0) > 0 then s = s .. "+" .. d[3] end
    return s
end

local function avg_dmg(w)
    return (w.dmg[1] * (w.dmg[2] + 1) / 2 + (w.dmg[3] or 0)) * (w.shots or 1)
end

local function clamp(v, a, b) return max(a, min(b, v)) end

local function key(x, y) return y * 1000 + x end

local E = {}
E.__index = E

function E.new(opts)
    local self = setmetatable({}, E)
    opts = opts or {}
    self.storage = opts.storage
    self.on_quit = opts.on_quit
    self.maps = {}
    self.explored_by = {}
    self:useMap("world")
    self.log = {}
    self.buttons = {}
    self.anim_tick = 0
    self.prefs = { animate = true }
    if self.storage and self.storage.loadPrefs then
        local ok, p = pcall(self.storage.loadPrefs)
        if ok and type(p) == "table" then
            for k, v in pairs(p) do self.prefs[k] = v end
        end
    end
    self.screen = "title"
    self.want_full = true
    self.grace = 0
    return self
end

------------------------------------------------------------------------
-- maps: the Florida map plus one walkable map per city
------------------------------------------------------------------------
function E:mapObj(id)
    local m = self.maps[id]
    if m then return m end
    local src
    if id == "world" then
        src = M
        m = { kind = "world", terrain = D.terrain, blocked = D.blocked_msg, places = M.locations, name = "Florida" }
    else
        src = CM[id]
        m = { kind = "city", terrain = C.city_terrain, blocked = C.city_blocked, places = src.spots,
              name = src.name, start = src.start }
    end
    m.id, m.W, m.H = id, src.w, src.h
    m.grid, m.place_at = {}, {}
    for y = 1, src.h do
        local row = src.rows[y]
        local t = {}
        for x = 1, src.w do t[x] = row:sub(x, x) end
        m.grid[y] = t
    end
    for pid, p in pairs(m.places) do m.place_at[key(p.x, p.y)] = pid end
    self.maps[id] = m
    return m
end

function E:useMap(id)
    local m = self:mapObj(id)
    self.m = m
    self.W, self.H, self.grid, self.place_at = m.W, m.H, m.grid, m.place_at
    self.terrain = m.terrain
    self.explored_by[id] = self.explored_by[id] or {}
    self.explored = self.explored_by[id]
end

function E:inCity() return self.m.kind == "city" end

function E:placeDef(id) return D.places[id] or D.spots[id] end

function E:enterCity(cid)
    local s = self.s
    s.wx, s.wy = s.x, s.y
    s.map = cid
    self:useMap(cid)
    s.x, s.y = self.m.start.x, self.m.start.y
    self.grace = 3
    self:reveal()
    self:addLog("The rangers enter " .. self.m.name .. ". Tap a street to walk.")
    self:go("map")
end

function E:leaveCity()
    local s = self.s
    local name = self.m.name
    s.map = nil
    self:useMap("world")
    s.x, s.y = s.wx or s.x, s.wy or s.y
    s.wx, s.wy = nil, nil
    self.grace = 2
    self:addLog("The rangers leave " .. name .. ".")
    self:go("map")
end

------------------------------------------------------------------------
-- helpers
------------------------------------------------------------------------
function E:cell(x, y)
    if x < 1 or y < 1 or x > self.W or y > self.H then return "~" end
    return self.grid[y][x]
end

function E:passable(x, y)
    local t = self.terrain[self:cell(x, y)]
    return t and t.pass
end

function E:addLog(msg)
    table.insert(self.log, msg)
    while #self.log > 30 do table.remove(self.log, 1) end
end

function E:ranger(i) return self.s.party[i], D.party[i] end

function E:alive(perk)
    for i, r in ipairs(self.s.party) do
        if r.hp > 0 and (not perk or D.party[i].perk == perk) then return true end
    end
    return false
end

function E:livingCount()
    local n = 0
    for _, r in ipairs(self.s.party) do if r.hp > 0 then n = n + 1 end end
    return n
end

function E:weapon(r) return D.weapons[r.weapon] or D.weapons.fists end
function E:armor(r) return D.armors[r.armor] or D.armors.none end

function E:tier()
    local t = M.locations.tampa
    local x, y = self.s.x, self.s.y
    if self:inCity() then x, y = self.s.wx or x, self.s.wy or y end
    local d = math.sqrt((x - t.x) ^ 2 + (y - t.y) ^ 2)
    if d < 10 then return 1 elseif d < 22 then return 2 end
    return 3
end

-- iguana country: south of Tampa, except in and around St. Petersburg
function E:southOfTampa()
    local x, y = self.s.x, self.s.y
    if self:inCity() then
        if self.m.id == "stpete" then return false end
        x, y = self.s.wx or x, self.s.wy or y
    end
    local sp = M.locations.stpete
    if sp and max(abs(x - sp.x), abs(y - sp.y)) <= 2 then return false end
    return y > M.locations.tampa.y
end

function E:nearPlace(radius)
    local best, bd
    for id, p in pairs(self.m.places) do
        local d = max(abs(p.x - self.s.x), abs(p.y - self.s.y))
        if d <= radius and (not bd or d < bd) then best, bd = id, d end
    end
    return best, bd
end

function E:xpNext(level) return 100 * level + 50 * level * (level - 1) end

------------------------------------------------------------------------
-- animation: the KOReader widget calls animTick() about once a second and
-- refreshes only animRegion() (the picture), so e-ink stays fast and calm
------------------------------------------------------------------------
function E:animRegion()
    if not self.prefs.animate then return nil end
    -- fights (and their result screen) stay still
    if self.screen == "combat" or (self.screen == "message" and self.msg and self.msg.sprite) then return nil end
    return self.anim_rect
end

function E:animTick()
    self.anim_tick = self.anim_tick + 1
end

function E:setAnimate(on)
    self.prefs.animate = on and true or false
    if self.storage and self.storage.savePrefs then pcall(self.storage.savePrefs, self.prefs) end
end

function E:markAnim(x, y, w, h)
    local r = self.anim_rect
    if not r then
        self.anim_rect = { x = floor(x), y = floor(y), w = floor(w), h = floor(h) }
    else
        local x0, y0 = min(r.x, x), min(r.y, y)
        local x1, y1 = max(r.x + r.w, x + w), max(r.y + r.h, y + h)
        r.x, r.y, r.w, r.h = floor(x0), floor(y0), floor(x1 - x0), floor(y1 - y0)
    end
end

-- animated portrait of a foe group inside a frame
-- foes are drawn still, in their neutral pose (animation pauses during fights)
function E:drawFoe(g, id, e, backdrop, x, y, w, h, phase)
    local f = 0
    local bd = backdrop or "scrub"
    if id == "gar" then bd = "water" end
    local scale = max(1, min(floor(w / FO.W), floor(h / FO.H)))
    local cw = min(FO.W * 3, floor(w / scale))
    local cv = FO.portrait(id, e.sprite, bd, f, 0, cw)
    local pw, ph = cv.w * scale, FO.H * scale
    local px, py = x + floor((w - pw) / 2), y + floor((h - ph) / 2)
    g:pixels(cv, px, py, scale)
    g:border(px - 1, py - 1, pw + 2, ph + 2, 1, 1)
end

function E:takeFullRefresh()
    local f = self.want_full
    self.want_full = false
    return f
end

function E:go(screen)
    if screen ~= self.screen then self.want_full = true end
    self.screen = screen
end

------------------------------------------------------------------------
-- game state
------------------------------------------------------------------------
function E:newGame()
    local s = {
        version = 1, day = 1, steps = 0,
        scrap = D.start.scrap, ammo = D.start.ammo, medkits = D.start.medkits,
        keys = {}, flags = {}, known = { tampa = true }, party = {},
    }
    local p = M.locations.tampa
    s.x, s.y = p.x, p.y
    for _, t in ipairs(D.party) do
        table.insert(s.party, { hp = t.hp, maxhp = t.hp, skill = t.skill, weapon = t.weapon,
                                armor = t.armor, level = 1, xp = 0 })
    end
    self.s = s
    self.explored_by = {}
    self:useMap("world")
    self.log = {}
    self:reveal()
    self:message("Florida, 2087", D.intro, { { "Begin", function() self:enterPlace("tampa") end } }, "outpost")
end

function E:exploredString(id)
    local m = self:mapObj(id)
    local ex = self.explored_by[id] or {}
    local rows = {}
    for y = 1, m.H do
        local r = {}
        for x = 1, m.W do r[x] = ex[key(x, y)] and "1" or "0" end
        rows[y] = table.concat(r)
    end
    return table.concat(rows)
end

function E:parseExplored(id, str)
    local m = self:mapObj(id)
    local ex = {}
    str = str or ""
    for y = 1, m.H do
        for x = 1, m.W do
            local i = (y - 1) * m.W + x
            if str:sub(i, i) == "1" then ex[key(x, y)] = true end
        end
    end
    self.explored_by[id] = ex
end

function E:serialize()
    self.s.explored = self:exploredString("world")
    self.s.city_explored = {}
    for id in pairs(self.explored_by) do
        if id ~= "world" then self.s.city_explored[id] = self:exploredString(id) end
    end
    return self.s
end

function E:hasSave()
    if not self.storage then return false end
    local ok, t = pcall(self.storage.load)
    return ok and type(t) == "table" and t.version == 1
end

function E:save(quiet)
    if not self.storage or not self.s then return end
    local ok, err = pcall(self.storage.save, self:serialize())
    if not quiet then self:addLog(ok and "Game saved." or ("Save failed: " .. tostring(err))) end
end

function E:canSave()
    return self.s and self.screen ~= "combat" and self.screen ~= "gameover"
        and self.screen ~= "title" and self:livingCount() > 0
end

function E:load()
    if not self.storage then return false end
    local ok, t = pcall(self.storage.load)
    if not ok or type(t) ~= "table" or t.version ~= 1 then return false end
    self.s = t
    t.keys = t.keys or {}
    t.flags = t.flags or {}
    t.known = t.known or { tampa = true }
    self.explored_by = {}
    self:parseExplored("world", t.explored)
    for id, str in pairs(t.city_explored or {}) do
        if CM[id] then self:parseExplored(id, str) end
    end
    if t.map and not CM[t.map] then t.map = nil end
    self:useMap(t.map or "world")
    -- the map may have changed since this save was made
    if not self:passable(t.x, t.y) then
        if self:inCity() then
            t.x, t.y = self.m.start.x, self.m.start.y
        else
            t.x, t.y = M.locations.tampa.x, M.locations.tampa.y
        end
    end
    self.log = {}
    if t.flags.left_florida then
        self:go("ending")
        return true
    end
    self:reveal()
    self:addLog("Welcome back, rangers. Day " .. t.day .. ".")
    self.grace = 2
    local here = self.place_at[key(t.x, t.y)]
    if here then self:enterPlace(here) else self:go("map") end
    return true
end

function E:quit()
    if self:canSave() then self:save(true) end
    if self.on_quit then self.on_quit() end
end

------------------------------------------------------------------------
-- exploration
------------------------------------------------------------------------
function E:reveal()
    local s = self.s
    local r = self:alive("scout") and 3 or 2
    for dy = -r, r do
        for dx = -r, r do
            if dx * dx + dy * dy <= r * r + r then
                local x, y = s.x + dx, s.y + dy
                if x >= 1 and y >= 1 and x <= self.W and y <= self.H then
                    self.explored[key(x, y)] = true
                    local id = self.place_at[key(x, y)]
                    if id and not s.known[id] then
                        s.known[id] = true
                        self:addLog("Spotted: " .. self:placeDef(id).label .. ".")
                    end
                end
            end
        end
    end
end

-- move one tile; returns true when something stops the walk
function E:step(dx, dy)
    local s = self.s
    s.x, s.y = s.x + dx, s.y + dy
    s.steps = s.steps + 1
    if s.steps % 24 == 0 then
        s.day = s.day + 1
        self:addLog("Day " .. s.day .. " dawns.")
    end
    if s.steps % 6 == 0 then
        for _, r in ipairs(s.party) do
            if r.hp > 0 and r.hp < r.maxhp then r.hp = r.hp + 1 end
        end
    end
    self:reveal()
    if self:inCity() and self:cell(s.x, s.y) == "E" then
        self:leaveCity()
        return true
    end
    local id = self.place_at[key(s.x, s.y)]
    if id then
        self:enterPlace(id)
        return true
    end
    if self.grace > 0 then
        self.grace = self.grace - 1
        return false
    end
    if self:nearPlace(1) then return false end
    local t = self.terrain[self:cell(s.x, s.y)]
    if t and t.enc and math.random() < t.enc then
        self:randomEncounter(t.tbl, nil)
        return true
    end
    return false
end

-- shortest walkable route (4-way) from the party to (tx, ty).
-- Places are only entered when they are the destination.
function E:findPath(tx, ty)
    local s = self.s
    local W, H = self.W, self.H
    if not self:passable(tx, ty) then
        -- tapped water or a building: aim for the closest walkable tile next to it
        local best, bd
        for dy = -1, 1 do
            for dx = -1, 1 do
                local x, y = tx + dx, ty + dy
                if self:passable(x, y) then
                    local d = abs(x - s.x) + abs(y - s.y)
                    if not bd or d < bd then best, bd = { x, y }, d end
                end
            end
        end
        if not best then return nil end
        tx, ty = best[1], best[2]
    end
    local start = key(s.x, s.y)
    local goal = key(tx, ty)
    if start == goal then return {} end
    local prev = { [start] = false }
    local qx, qy = { s.x }, { s.y }
    local head = 1
    local found = false
    while head <= #qx do
        local x, y = qx[head], qy[head]
        head = head + 1
        for d = 1, 4 do
            local nx = x + (d == 1 and 1 or (d == 2 and -1 or 0))
            local ny = y + (d == 3 and 1 or (d == 4 and -1 or 0))
            local k = key(nx, ny)
            if prev[k] == nil and nx >= 1 and ny >= 1 and nx <= W and ny <= H and self:passable(nx, ny)
                and (k == goal or not self.place_at[k]) then
                prev[k] = key(x, y)
                if k == goal then found = true break end
                qx[#qx + 1], qy[#qy + 1] = nx, ny
            end
        end
        if found then break end
    end
    if not found then return nil end
    local path = {}
    local k = goal
    while k and k ~= start do
        table.insert(path, 1, { k % 1000, floor(k / 1000) })
        k = prev[k]
    end
    return path
end

function E:walkTo(tx, ty)
    local s = self.s
    if tx == s.x and ty == s.y then
        local id = self.place_at[key(s.x, s.y)]
        if id then self:enterPlace(id) end
        return
    end
    local path = self:findPath(tx, ty)
    if not path then
        self:addLog(self.m.blocked[self:cell(tx, ty)] or "There is no way to get there from here.")
        return
    end
    for i, p in ipairs(path) do
        if i > 80 then break end
        if self:step(p[1] - s.x, p[2] - s.y) then return end
    end
end

function E:stepDir(dx, dy)
    local s = self.s
    if self:passable(s.x + dx, s.y + dy) then
        self:step(dx, dy)
    else
        self:addLog(self.m.blocked[self:cell(s.x + dx, s.y + dy)] or "The way is blocked.")
    end
end

function E:rest()
    local s = self.s
    local t = self.terrain[self:cell(s.x, s.y)]
    s.day = s.day + 1
    s.steps = s.steps + 12
    if t and t.enc and math.random() < t.enc * 4 then
        self:addLog("The camp is attacked during the night!")
        self:randomEncounter(t.tbl, "Night attack")
        return
    end
    for _, r in ipairs(s.party) do
        r.hp = min(r.maxhp, max(r.hp, 0) + max(1, floor(r.maxhp / 4)))
    end
    self:addLog("The rangers camp for the night and patch their wounds (day " .. s.day .. ").")
end

function E:useMedkit()
    local s = self.s
    if s.medkits <= 0 then
        self:addLog("No medkits left.")
        return
    end
    local target, worst
    for i, r in ipairs(s.party) do
        local ratio = r.hp / r.maxhp
        if r.hp < r.maxhp and (not worst or ratio < worst) then target, worst = i, ratio end
    end
    if not target then
        self:addLog("Nobody needs a medkit.")
        return
    end
    local r, t = self:ranger(target)
    local amount = roll({ 2, 6, 4 })
    if self:alive("medic") then amount = floor(amount * 1.5) end
    s.medkits = s.medkits - 1
    local was_down = r.hp <= 0
    r.hp = min(r.maxhp, max(r.hp, 0) + amount)
    self:addLog(t.short .. (was_down and " is revived" or " is patched up") .. " (+" .. amount .. " HP).")
    return t.short, amount, was_down
end

------------------------------------------------------------------------
-- places
------------------------------------------------------------------------
function E:enterPlace(id)
    local s = self.s
    local def = self:placeDef(id)
    local gate = def.gate
    if gate and not s.flags[gate.flag] then
        s.known[id] = true
        self:message(def.name, gate.text, { { "Back", function() self:leavePlace() end } }, gate.scene)
        self:save(true)
        return
    end
    if gate and not s.flags["gate_" .. id] then
        s.flags["gate_" .. id] = true
        self:message(def.name, gate.welcome, { { "Go in", function() self:enterPlace(id) end } }, gate.scene)
        return
    end
    s.known[id] = true
    s.flags["visited_" .. id] = true
    self.place = id
    self.place_msg = nil
    self:go("place")
    self:save(true)
end

function E:leavePlace()
    self.grace = 2
    self:go("map")
end

-- a place counts as "done" once any of its one-time actions has been used
function E:placeDone(id)
    local def = self:placeDef(id)
    for _, a in ipairs(def.actions or {}) do
        if a[3] and self.s.flags[a[3]] then return true end
    end
    return false
end

function E:placeActions(id)
    local flags = self.s.flags
    local acts = {}
    for _, a in ipairs(self:placeDef(id).actions or {}) do
        if not (a[3] and flags[a[3]]) and (not a.when or self[a.when](self)) then table.insert(acts, a) end
    end
    return acts
end

-- places can change as the story moves on: the first state whose check passes
function E:placeState(def)
    for _, st in ipairs(def.states or {}) do
        if self[st.when](self) then return st end
    end
end

function E:placeScene(id)
    local def = self:placeDef(id)
    local st = self:placeState(def)
    return st and st.scene or def.scene
end

function E:placeDesc(id)
    local def = self:placeDef(id)
    local st = self:placeState(def)
    if st then return st.desc end
    if def.desc_done and self:placeDone(id) then return def.desc_done end
    return def.desc
end

-- does anyone on the team carry a weapon that breaks hulls?
function E:hasPierce()
    for _, r in ipairs(self.s.party) do
        if self:weapon(r).pierce then return true end
    end
    return false
end

-- the helicopter pilot at Mar-a-Lago: sells the rocket launcher once Drumpf is
-- beaten, flies off, and comes back when the radio works again
function E:drumpfBeaten() return self.s.flags.drumpf_done end

function E:pilotSells()
    local f = self.s.flags
    return f.drumpf_done and not f.canaveral_done and not f.launcher_sold and not self:hasPierce()
end

function E:pilotRides()
    local f = self.s.flags
    return f.drumpf_done and f.canaveral_done and not f.left_florida
end

function E:pilotHere() return self:pilotSells() or self:pilotRides() end

function E:talkPilot(waiting)
    local s = self.s
    local name = "The helicopter pilot"
    local function back() self:go("place") end
    local ride = self:pilotRides()
    if not ride and not self:pilotSells() then return back() end
    local price = ride and D.ride_price or D.weapons.rocket.price
    local text
    if ride then
        text = waiting and D.talk.pilot_ride_wait or D.talk.pilot_ride
    else
        text = waiting and D.talk.pilot_wait or D.talk.pilot_sell
    end
    text = text:format(price)
    if s.scrap < price then text = text .. "\n\nYou have " .. s.scrap .. " scrap. That's not enough yet." end
    local accept = function()
        s.scrap = s.scrap - price
        if ride then return self:leaveFlorida() end
        s.flags.launcher_sold = true
        local who = self:giveGear("w", "rocket")
        self:addLog("New goal: take the rocket launcher to Cape Canaveral.")
        self:save(true)
        self:message(name, D.talk.pilot_sold:format(who), { { "Continue", back } }, "maralago_takeoff")
    end
    local label = (ride and "Fly" or "Buy") .. " (" .. price .. " scrap)"
    local decline = waiting and back or function() self:talkPilot(true) end
    self:message(name, text, {
        { label, accept, disabled = s.scrap < price },
        { waiting and "Back" or "Not yet", decline },
    }, "maralago_pilot")
end

-- the end of the game: no way back to Florida. The flag stays in the save, so
-- "Continue" shows the last screen again and a sequel can pick up from it.
function E:leaveFlorida()
    self.s.flags.left_florida = true
    self:save(true)
    self:message("Out of Florida", D.ending, { { "Continue", function() self:go("ending") end } }, "escape")
end

function E:toTitle()
    self._has_save = nil
    self:useMap("world")
    self:go("title")
end

function E:startFight(id)
    local f = D.fights[id]
    self:startCombat({ groups = f.groups, title = f.title, intro = f.intro, fight = id, boss = f.boss,
                       backdrop = f.backdrop or "interior" })
end

function E:doAction(act)
    local s = self.s
    local kind, arg = act:match("^(%w+):([%w_]+)$")
    if kind == "city" then
        self:enterCity(arg)
    elseif kind == "heal" then
        local cost = tonumber(arg)
        local hurt = false
        for _, r in ipairs(s.party) do if r.hp < r.maxhp then hurt = true end end
        if not hurt then
            self.place_msg = "Everyone is already in good shape."
        elseif s.scrap < cost then
            self.place_msg = "Not enough scrap (" .. cost .. " needed)."
        else
            s.scrap = s.scrap - cost
            for _, r in ipairs(s.party) do r.hp = r.maxhp end
            self.place_msg = "The whole team is healed" .. (cost > 0 and (" for " .. cost .. " scrap.") or ".")
        end
    elseif kind == "shop" then
        self.shop = arg
        self.shop_msg = nil
        self:go("shop")
    elseif kind == "talk" then
        self:talk(arg)
    elseif kind == "pilot" then
        self:talkPilot()
    elseif kind == "fight" then
        if arg == "canaveral" and not s.keys.keycard then
            self:message("Cape Canaveral",
                "The card reader on the blast door blinks red. Without a keycard the door won't move.\n\nCaptain Ortega mentioned Orlando...",
                { { "Back", function() self:go("place") end } }, "rocket")
            return
        end
        if arg == "canaveral" and not self:hasPierce() then
            local hint = "Maybe Captain Ortega in Tampa has heard of something stronger."
            if s.flags.password then hint = "You need the rocket launcher from Mar-a-Lago." end
            self:message("Cape Canaveral",
                "The keycard works, and the blast door opens a hand's width. Behind it stands a robot as tall as a house, plated like a bank vault. Old bullet marks cover its chest. None of them went through.\n\nNothing you carry will scratch it. " .. hint,
                { { "Back", function() self:go("place") end },
                  { "Go in anyway", function() self:startFight("canaveral") end } }, "rocket")
            return
        end
        self:startFight(arg)
    elseif kind == "loot" then
        local l = D.loot[arg]
        s.scrap = s.scrap + (l.scrap or 0)
        s.ammo = s.ammo + (l.ammo or 0)
        s.medkits = s.medkits + (l.medkits or 0)
        s.flags[arg .. "_done"] = true
        local got = {}
        if l.scrap then table.insert(got, l.scrap .. " scrap") end
        if l.ammo then table.insert(got, l.ammo .. " rounds of ammo") end
        if l.medkits then table.insert(got, l.medkits .. (l.medkits == 1 and " medkit" or " medkits")) end
        if l.reveal then
            for y = 1, self.H do
                for x = 1, self.W do self.explored[key(x, y)] = true end
            end
        end
        for _, pid in ipairs(l.reveal_places or {}) do s.known[pid] = true end
        local def = self:placeDef(self.place)
        local text = l.text
        if #got > 0 then text = text .. "\n\nFound: " .. table.concat(got, ", ") .. "." end
        self:message(def.name, text, { { "Continue", function() self:go("place") end } }, def.scene)
    end
end

function E:talk(who)
    local s = self.s
    local text
    local id = self.place
    local def = self:placeDef(id)
    local function back() self:go("place") end
    if who == "captain" then
        if s.keys.keycard and not s.flags.password then
            -- first report after Orlando: the rumor, then the password
            s.flags.password = true
            s.known.canaveral = true
            s.known.maralago = true
            self:addLog("New goal: get the rocket launcher from Mar-a-Lago on Palm Beach.")
            self:message(def.name, D.talk.captain_rumor, { { "Go on", function()
                self:message(def.name, D.talk.captain_password, { { "OK", back } }, def.scene)
            end } }, def.scene)
            return
        elseif s.flags.canaveral_done then
            text = D.talk.captain_done
        elseif s.keys.keycard then
            if self:hasPierce() then
                text = D.talk.captain_key
            elseif s.flags.drumpf_done then
                text = D.talk.captain_buy
            else
                text = D.talk.captain_drumpf
            end
        elseif s.flags.quest then
            text = D.talk.captain_wait
        else
            text = D.talk.captain_first
            s.flags.quest = true
            s.known.orlando = true
            s.known.canaveral = true
            self:addLog("New goal: find a keycard in Orlando.")
        end
    else
        text = D.talk[who] or "They have nothing to say."
        if who == "steward" and not s.flags.drumpf_done then text = D.talk.steward_drumpf end
        for _, p in ipairs(D.talk_reveals[who] or {}) do s.known[p] = true end
    end
    self:message(def.name, text, { { "OK", back } }, self:placeScene(id))
end

------------------------------------------------------------------------
-- shopping
------------------------------------------------------------------------
function E:shopItem(code)
    local kind, id = code:match("^(%a):([%w_]+)$")
    if kind == "w" then
        local w = D.weapons[id]
        local info = dice_str(w.dmg) .. " dmg, " .. w.range .. " ft"
        if (w.shots or 1) > 1 then info = info .. ", burst x" .. w.shots end
        if w.melee then info = dice_str(w.dmg) .. " dmg, melee" end
        return w.name, w.price, info
    elseif kind == "a" then
        local a = D.armors[id]
        return a.name, a.price, "armor class " .. a.ac
    else
        local c = D.consumables[code]
        local have = code == "medkit" and self.s.medkits or self.s.ammo
        return c.name, c.price, "you have " .. have
    end
end

-- who in the party benefits most from a piece of gear
function E:bestTaker(kind, id)
    local best, bestv
    for i, r in ipairs(self.s.party) do
        local cur, new
        if kind == "w" then
            cur, new = avg_dmg(self:weapon(r)), avg_dmg(D.weapons[id])
        else
            cur, new = self:armor(r).ac, D.armors[id].ac
        end
        if new > cur and (not bestv or cur < bestv) then best, bestv = i, cur end
    end
    return best
end

function E:giveGear(kind, id)
    local i = self:bestTaker(kind, id)
    if not i then return nil end
    local r, t = self:ranger(i)
    if kind == "w" then r.weapon = id else r.armor = id end
    return t.short
end

function E:buy(code)
    local s = self.s
    local name, price = self:shopItem(code)
    if s.scrap < price then
        self.shop_msg = "Not enough scrap for the " .. name .. "."
        return
    end
    local kind, id = code:match("^(%a):([%w_]+)$")
    if kind then
        local who = self:giveGear(kind, id)
        if not who then
            self.shop_msg = "Nobody needs that: everyone has something as good or better."
            return
        end
        s.scrap = s.scrap - price
        self.shop_msg = who .. " takes the " .. name .. "."
    elseif code == "medkit" then
        s.scrap = s.scrap - price
        s.medkits = s.medkits + 1
        self.shop_msg = "Bought a medkit."
    else
        s.scrap = s.scrap - price
        s.ammo = s.ammo + 20
        self.shop_msg = "Bought 20 rounds of ammo."
    end
end

------------------------------------------------------------------------
-- combat
------------------------------------------------------------------------
function E:randomEncounter(tbl, title)
    local tier = self:tier()
    local function pick()
        local opts, total = {}, 0
        local list = D.tables[tbl] or D.tables.scrub
        local extra = {}
        if self:inCity() then
            local ct = C.city_tables[self.m.id]
            list = (ct and ct[tbl]) or C.city_tables.default[tbl] or C.city_tables.default.street
            extra = C.city_everywhere
        end
        local south = self:southOfTampa()
        for _, src in ipairs({ list, extra }) do
            for _, e in ipairs(src) do
                if e[3] <= tier and (e[4] ~= "south" or south) then
                    total = total + e[2]
                    table.insert(opts, { e[1], total })
                end
            end
        end
        local r = math.random() * total
        for _, o in ipairs(opts) do if r <= o[2] then return o[1] end end
        return opts[#opts][1]
    end
    local groups = {}
    local id = pick()
    local e = D.enemies[id]
    local n = rnd(e.n[1], e.n[2] + tier - 1)
    table.insert(groups, { id, n, e.ranged and 10 * rnd(5, 8) or 10 * rnd(2, 5) })
    if tier >= 2 and math.random() < 0.3 then
        local id2 = pick()
        if id2 ~= id then
            local e2 = D.enemies[id2]
            table.insert(groups, { id2, rnd(e2.n[1], e2.n[2]), e2.ranged and 10 * rnd(5, 8) or 10 * rnd(3, 6) })
        end
    end
    local first = D.enemies[groups[1][1]]
    local what = groups[1][2] > 1 and (groups[1][2] .. " " .. first.plural) or ("A " .. first.name)
    local intro = what .. " appear" .. (groups[1][2] > 1 and "" or "s") .. " " .. groups[1][3] .. " ft away!"
    if first.appear then
        local verb = first.appear
        if groups[1][2] == 1 then verb = verb:gsub("^(%a+)", "%1s") end
        intro = what .. " " .. verb .. ", " .. groups[1][3] .. " ft away!"
    end
    if #groups > 1 then
        local e2 = D.enemies[groups[2][1]]
        intro = intro .. " " .. groups[2][2] .. " " .. (groups[2][2] > 1 and e2.plural or e2.name) .. " join in."
    end
    local bd = tbl
    if bd == "scrub" or bd == "road" or bd == "forest" or bd == "swamp" or bd == "beach" or bd == "ruins"
        or bd == "street" or bd == "rubble" or bd == "park" or bd == "prairie" then
        -- keep
    else
        bd = "scrub"
    end
    self:startCombat({ groups = groups, title = title or "Encounter", intro = intro, backdrop = bd })
end

function E:startCombat(def)
    local c = { groups = {}, round = 1, title = def.title, fight = def.fight, boss = def.boss,
                xp = 0, scrap = 0, ammo = 0, log = {}, backdrop = def.backdrop or "scrub" }
    for _, gdef in ipairs(def.groups) do
        local e = D.enemies[gdef[1]]
        local g = { id = gdef[1], e = e, hp = {}, maxhp = e.hp * gdef[2], dist = gdef[3] }
        for i = 1, gdef[2] do g.hp[i] = e.hp end
        table.insert(c.groups, g)
    end
    c.first_foe = c.groups[1] and { id = c.groups[1].id, backdrop = c.backdrop }
    if def.intro then table.insert(c.log, def.intro) end
    table.insert(c.log, "Tap a ranger to change orders, then FIGHT.")
    c.orders = {}
    self.combat = c
    self:autoOrders()
    self:go("combat")
end

function E:groupAlive(g)
    local n = 0
    for _, hp in ipairs(g.hp) do if hp > 0 then n = n + 1 end end
    return n
end

function E:groupName(g)
    local n = self:groupAlive(g)
    return n > 1 and g.e.plural or g.e.name
end

function E:nearestGroup()
    local best, bd
    for i, g in ipairs(self.combat.groups) do
        if self:groupAlive(g) > 0 and (not bd or g.dist < bd) then best, bd = i, g.dist end
    end
    return best
end

function E:canHurt(w, g) return w.pierce or not g.e.hull end

-- attack order for ranger i, or cover when nothing left can be hurt
function E:defaultOrder(i)
    local c = self.combat
    local w = self:weapon(self.s.party[i])
    -- shooters pick the first group they can reach, melee fighters the nearest
    local target, near
    for gi, g in ipairs(c.groups) do
        if self:groupAlive(g) > 0 and self:canHurt(w, g) then
            if not near or g.dist < c.groups[near].dist then near = gi end
            if not target and not w.melee and g.dist <= w.range then target = gi end
        end
    end
    target = target or near
    if not target then return { kind = "defend" } end
    return { kind = "attack", g = target }
end

function E:autoOrders()
    for i in ipairs(self.s.party) do self.combat.orders[i] = self:defaultOrder(i) end
end

function E:orderChoices()
    local list = {}
    for gi, g in ipairs(self.combat.groups) do
        if self:groupAlive(g) > 0 then table.insert(list, { kind = "attack", g = gi }) end
    end
    if self.s.medkits > 0 then table.insert(list, { kind = "medkit" }) end
    table.insert(list, { kind = "defend" })
    return list
end

function E:cycleOrder(i)
    local c = self.combat
    local cur = c.orders[i]
    local list = self:orderChoices()
    local idx = 0
    for k, o in ipairs(list) do
        if o.kind == cur.kind and (o.kind ~= "attack" or o.g == cur.g) then idx = k end
    end
    c.orders[i] = list[(idx % #list) + 1]
end

function E:orderLabel(i)
    local c = self.combat
    local o = c.orders[i]
    local r = self.s.party[i]
    if o.kind == "medkit" then return "Use medkit" end
    if o.kind == "defend" then return "Defend" end
    local g = c.groups[o.g]
    if not g then return "Attack" end
    local w = self:weapon(r)
    local label = "Attack " .. self:groupName(g)
    if not w.melee and self.s.ammo <= 0 then
        label = label .. " (no ammo)"
    elseif (w.melee and g.dist > 10) or (not w.melee and g.dist > w.range) then
        label = label .. " (wait)"
    end
    return label
end

function E:clog(msg) table.insert(self.combat.log, msg) end

-- "the Rad Rats", but plain "Donald Drumpf" for named characters
function E:theGroup(g) return (g.e.unique and "" or "the ") .. self:groupName(g) end

function E:rangerAttack(i, gi)
    local s, c = self.s, self.combat
    local r, t = self:ranger(i)
    local g = c.groups[gi]
    if not g or self:groupAlive(g) == 0 then
        gi = self:nearestGroup()
        g = gi and c.groups[gi]
        if not g then return end
        c.orders[i] = { kind = "attack", g = gi }
    end
    local w = self:weapon(r)
    local shots = 1
    if not w.melee then
        shots = w.shots or 1
        if s.ammo <= 0 then
            w = D.weapons.fists
            shots = 1
        else
            shots = min(shots, s.ammo)
        end
    end
    if w.melee and g.dist > 10 then
        self:clog(t.short .. " waits for " .. self:theGroup(g) .. " to close in.")
        return
    end
    if not w.melee and g.dist > w.range then
        self:clog(t.short .. ": " .. self:theGroup(g) .. (self:groupAlive(g) > 1 and " are" or " is") .. " out of range.")
        return
    end
    if not w.melee then s.ammo = s.ammo - shots end
    local results = {}
    for _ = 1, shots do
        local target
        for k, hp in ipairs(g.hp) do if hp > 0 then target = k break end end
        if not target then break end
        local chance = r.skill + (w.acc or 0) - g.e.ac * 5 - (g.dist >= 50 and 10 or 0)
        chance = clamp(chance, 5, 95)
        if math.random(1, 100) <= chance then
            local dmg = roll(w.dmg)
            if w.close and g.dist <= 20 then dmg = dmg + roll({ 1, w.close, 0 }) end
            local blocked = not self:canHurt(w, g)
            if blocked then
                dmg = 0
            elseif g.e.plate and not w.pierce then
                dmg = max(1, dmg - g.e.plate)
            end
            g.hp[target] = g.hp[target] - dmg
            if g.hp[target] <= 0 then
                g.hp[target] = 0
                c.xp = c.xp + g.e.xp
                c.scrap = c.scrap + rnd(g.e.scrap[1], g.e.scrap[2])
                if g.e.ammo then c.ammo = c.ammo + rnd(g.e.ammo[1], g.e.ammo[2]) end
                table.insert(results, dmg .. ", " .. (g.e.defeat or "kills it"))
            elseif blocked then
                table.insert(results, "bounces off")
            else
                table.insert(results, "hit " .. dmg)
            end
        else
            table.insert(results, "miss")
        end
    end
    local verb = w.melee and (w == D.weapons.fists and "punches" or "swings at") or "fires at"
    self:clog(t.short .. " " .. verb .. " " .. (g.e.unique and "" or (g.e.name:find("^[AEIOU]") and "an " or "a ")) .. g.e.name .. ": " .. table.concat(results, ", ") .. ".")
end

function E:enemyPhase()
    local s, c = self.s, self.combat
    for _, g in ipairs(c.groups) do
        local n = self:groupAlive(g)
        if n > 0 then
            local reach = g.e.ranged and g.dist <= g.e.range or (not g.e.ranged and g.dist <= 10)
            if reach then
                local hits, misses, dmg_by = 0, 0, {}
                for _ = 1, n do
                    local targets = {}
                    for i, r in ipairs(s.party) do if r.hp > 0 then table.insert(targets, i) end end
                    if #targets == 0 then break end
                    local i = targets[math.random(1, #targets)]
                    local r, t = self:ranger(i)
                    local ac = self:armor(r).ac + (r.defending and 3 or 0)
                    local chance = clamp(g.e.hit - ac * 5, 5, 95)
                    if math.random(1, 100) <= chance then
                        local dmg = roll(g.e.dmg)
                        if g.e.heavy then dmg = max(1, dmg - g.e.heavy * self:armor(r).ac) end
                        r.hp = r.hp - dmg
                        hits = hits + 1
                        dmg_by[t.short] = (dmg_by[t.short] or 0) + dmg
                        if r.hp <= 0 then
                            r.hp = 0
                            self:clog(t.short .. " goes down!")
                        end
                    else
                        misses = misses + 1
                    end
                end
                local parts = {}
                for i = 1, #D.party do
                    local nm = D.party[i].short
                    if dmg_by[nm] then table.insert(parts, nm .. " -" .. dmg_by[nm]) end
                end
                local line = self:groupName(g) .. " attack: "
                if hits > 0 then
                    line = line .. table.concat(parts, ", ")
                    if misses > 0 then line = line .. "; " .. misses .. " miss" .. (misses > 1 and "es" or "") end
                else
                    line = line .. "all miss"
                end
                self:clog(line .. ".")
            end
            -- repair drones patch up an armored machine
            if g.e.repairs then
                for _, big in ipairs(c.groups) do
                    if big.e.hull and self:groupAlive(big) > 0 and big.hp[1] < big.e.hp then
                        local fix = min(big.e.hp - big.hp[1], n * g.e.repairs)
                        big.hp[1] = big.hp[1] + fix
                        self:clog("The " .. self:groupName(g) .. " patch " .. self:theGroup(big) .. " (+" .. fix .. ").")
                    end
                end
            end
            -- movement
            local old = g.dist
            if not g.e.ranged then
                g.dist = max(10, g.dist - g.e.speed)
            elseif g.e.speed > 0 and g.dist > 30 then
                g.dist = max(30, g.dist - g.e.speed)
            end
            if g.dist ~= old then
                self:clog("The " .. self:groupName(g) .. " close to " .. g.dist .. " ft.")
            end
        end
    end
end

function E:cleanupGroups()
    local c = self.combat
    local keep, remap = {}, {}
    for i, g in ipairs(c.groups) do
        if self:groupAlive(g) > 0 then
            table.insert(keep, g)
            remap[i] = #keep
        end
    end
    c.groups = keep
    for i, o in ipairs(c.orders) do
        if o.kind == "attack" and remap[o.g] then
            o.g = remap[o.g]
        elseif o.kind == "attack" or (o.kind == "medkit" and self.s.medkits <= 0) then
            c.orders[i] = self:defaultOrder(i)
        end
    end
end

function E:fightRound()
    local s, c = self.s, self.combat
    c.log = {}
    for i, r in ipairs(s.party) do
        r.defending = nil
        if r.hp > 0 then
            local o = c.orders[i]
            if o.kind == "attack" then
                self:rangerAttack(i, o.g)
            elseif o.kind == "medkit" then
                if s.medkits > 0 then
                    local who, amount, revived = self:useMedkit()
                    if who then
                        self:clog(D.party[i].short .. " uses a medkit on " .. who .. " (+" .. amount .. (revived and ", back up" or "") .. ").")
                        table.remove(self.log)
                    else
                        self:clog(D.party[i].short .. " finds nobody to heal.")
                        table.remove(self.log)
                    end
                end
            else
                r.defending = true
                self:clog(D.party[i].short .. " takes cover.")
            end
        end
        if #c.groups > 0 then
            local any = false
            for _, g in ipairs(c.groups) do if self:groupAlive(g) > 0 then any = true end end
            if not any then break end
        end
    end
    self:cleanupGroups()
    if #c.groups == 0 then
        return self:winCombat()
    end
    self:enemyPhase()
    for _, r in ipairs(s.party) do r.defending = nil end
    if self:livingCount() == 0 then
        return self:loseCombat()
    end
    c.round = c.round + 1
    self:cleanupGroups()
end

function E:flee()
    local c = self.combat
    local mind = 999
    for _, g in ipairs(c.groups) do mind = min(mind, g.dist) end
    local chance = 40 + (self:alive("leader") and 15 or 0) + floor(mind / 2)
    if c.boss then chance = chance - 15 end
    chance = clamp(chance, 10, 90)
    if math.random(1, 100) <= chance then
        for _, r in ipairs(self.s.party) do r.defending = nil end
        self.combat = nil
        self.grace = 3
        self:addLog("The rangers break away and escape.")
        self:go("map")
    else
        c.log = { "The rangers try to escape but can't break away!" }
        self:enemyPhase()
        if self:livingCount() == 0 then return self:loseCombat() end
        c.round = c.round + 1
        self:cleanupGroups()
    end
end

function E:levelUps()
    local lines = {}
    for i, r in ipairs(self.s.party) do
        while r.xp >= self:xpNext(r.level) do
            r.level = r.level + 1
            local gain = rnd(3, 8)
            r.maxhp = r.maxhp + gain
            r.hp = r.hp + gain
            r.skill = min(95, r.skill + 3)
            table.insert(lines, D.party[i].short .. " reaches level " .. r.level .. " (+" .. gain .. " max HP, +3 skill).")
        end
    end
    return lines
end

function E:winCombat()
    local s, c = self.s, self.combat
    local living = self:livingCount()
    local each = floor(c.xp / max(1, living))
    for _, r in ipairs(s.party) do
        if r.hp > 0 then r.xp = r.xp + each end
    end
    local revived = {}
    for i, r in ipairs(s.party) do
        if r.hp <= 0 then
            r.hp = 1
            table.insert(revived, D.party[i].short)
        end
    end
    local scrap = c.scrap
    if self:alive("mechanic") then scrap = floor(scrap * 1.25 + 0.5) end
    s.scrap = s.scrap + scrap
    s.ammo = s.ammo + c.ammo
    local lines = { "The enemy is beaten. Each standing ranger gains " .. each .. " XP." }
    local found = {}
    if scrap > 0 then table.insert(found, scrap .. " scrap") end
    if c.ammo > 0 then table.insert(found, c.ammo .. " rounds of ammo") end
    if not c.fight and math.random() < 0.15 then
        s.medkits = s.medkits + 1
        table.insert(found, "a medkit")
    end
    if #found > 0 then table.insert(lines, "Found " .. table.concat(found, ", ") .. ".") end
    if #revived > 0 then table.insert(lines, table.concat(revived, ", ") .. " came to, with 1 HP.") end
    for _, l in ipairs(self:levelUps()) do table.insert(lines, l) end

    local fight = c.fight
    local beaten = c.first_foe
    self.combat = nil
    self.grace = 3
    local after = function() self:go("map") end
    local scene
    if fight then
        s.flags[fight .. "_done"] = true
        local rw = D.rewards[fight]
        local pd = self.place and self:placeDef(self.place)
        scene = pd and self:placeScene(self.place)
        if rw then
            table.insert(lines, "")
            table.insert(lines, rw.text)
            if rw.scrap then s.scrap = s.scrap + rw.scrap end
            if rw.ammo then s.ammo = s.ammo + rw.ammo end
            if rw.medkits then s.medkits = s.medkits + rw.medkits end
            if rw.key then s.keys[rw.key] = true end
            if rw.weapon then
                local who = self:giveGear("w", rw.weapon)
                if who then
                    table.insert(lines, who .. " takes the " .. D.weapons[rw.weapon].name .. ".")
                else
                    s.scrap = s.scrap + floor(D.weapons[rw.weapon].price / 2)
                end
            end
            if rw.armor then
                local who = self:giveGear("a", rw.armor)
                if who then
                    table.insert(lines, who .. " puts on the " .. D.armors[rw.armor].name .. ".")
                else
                    s.scrap = s.scrap + 50
                end
            end
        end
        after = function() self:go("place") end
        if fight == "orlando" then
            self:addLog("New goal: report to Captain Ortega in Tampa.")
        elseif fight == "drumpf" then
            self:addLog("New goal: buy the helicopter pilot's rocket launcher.")
            after = function() self:talkPilot() end
        end
        if fight == "canaveral" then
            after = function()
                self:message("Victory", D.victory, { { "Keep exploring", function() self:go("place") end } }, "rocket")
            end
        end
    end
    self:addLog("Victory! +" .. each .. " XP each.")
    self:message("Victory", table.concat(lines, "\n"), { { "Continue", after } }, scene)
    if not scene then self.msg.sprite = beaten end
end

function E:loseCombat()
    self.combat = nil
    self:message("The Rangers have fallen", D.gameover, {
        { "Load save", function()
            if not self:load() then self:newGame() end
        end, disabled = not self:hasSave() },
        { "New game", function() self:newGame() end },
        { "Quit", function() self:quit() end },
    }, "swamp")
    self.screen = "gameover"
end

------------------------------------------------------------------------
-- generic message screen
------------------------------------------------------------------------
function E:message(title, text, buttons, scene)
    self.msg = { title = title, text = text, buttons = buttons, scene = scene }
    self:go("message")
end

------------------------------------------------------------------------
-- input
------------------------------------------------------------------------
function E:tap(x, y)
    local b = self.buttons
    for i = #b, 1, -1 do
        local h = b[i]
        if x >= h.x and y >= h.y and x < h.x + h.w and y < h.y + h.h then
            if h.fn then h.fn(x, y) end
            return true
        end
    end
    return false
end

-- dir: "up" | "down" | "left" | "right" | "back"
function E:key(dir)
    if dir == "back" then
        if self.screen == "map" and self:inCity() then
            self:leaveCity()
        elseif self.screen == "map" or self.screen == "title" then
            self:quit()
        elseif self.screen == "ending" then
            self:toTitle()
        elseif self.screen == "place" then
            self:leavePlace()
        elseif self.screen == "shop" then
            self:go("place")
        elseif self.screen == "party" or self.screen == "overview" then
            self:go("map")
        end
        return
    end
    if self.screen ~= "map" then return end
    local d = ({ up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } })[dir]
    if d then self:stepDir(d[1], d[2]) end
end

function E:fail(err)
    self.msg = { title = "Something broke", text = "The game hit an error:\n\n" .. tostring(err),
                 buttons = { { "Quit", function() if self.on_quit then self.on_quit() end end } } }
    self.screen = "message"
    self.want_full = true
end

------------------------------------------------------------------------
-- drawing helpers
------------------------------------------------------------------------
function E:fonts(g)
    local u = min(g.h, floor(g.w * 1.34))
    self.u = u
    self.f = {
        s = max(12, floor(u * 0.025)),
        n = max(14, floor(u * 0.031)),
        b = max(16, floor(u * 0.040)),
        t = max(22, floor(u * 0.066)),
    }
    self.pad = max(4, floor(min(g.w, g.h) * 0.018))
    self.bw = max(2, floor(u / 300))
end

function E:addHit(x, y, w, h, fn, label)
    table.insert(self.buttons, { x = x, y = y, w = w, h = h, fn = fn, label = label })
end

-- button captions are shouted in the weathered display font
local function shout(str)
    str = str:upper()
    str = str:gsub("ä", "Ä")
    str = str:gsub("ö", "Ö")
    str = str:gsub("ü", "Ü")
    str = str:gsub(" ", "  ")   -- the display font has a very narrow space
    return str
end

function E:btnRadius(w, h)
    return max(4, min(floor(h * 0.24), floor(self.u * 0.017)))
end

-- caption size that fits a button of width w
function E:btnFont(g, w, h, label)
    local avail = w - floor(self.pad * 0.8)
    local px = floor(self.f.n * 1.2)
    local tw = g:textWidth(shout(label), px, false, "display")
    if tw > avail then px = max(floor(self.f.s * 0.8), floor(px * avail / tw)) end
    return px
end

function E:button(g, x, y, w, h, label, fn, opts)
    opts = opts or {}
    local dark = opts.dark
    local disabled = opts.disabled
    local r = self:btnRadius(w, h)
    g:rect(x, y, w, h, dark and 1 or 0, r)
    g:border(x, y, w, h, self.bw, disabled and 0.45 or 1, r)
    if label ~= "" then
        local txt = shout(label)
        local avail = w - floor(self.pad * 0.8)
        local px = opts.font or self:btnFont(g, w, h, label)
        g:text(txt, x + floor((w - avail) / 2), y + floor((h - px) / 2), px,
            { font = "display", color = dark and 0 or (disabled and 0.45 or 1), w = avail,
              align = opts.align or "center", maxw = avail })
    end
    if not disabled then self:addHit(x, y, w, h, fn, opts.id or label) end
end

-- row of equal buttons; items = { {label, fn, dark=, disabled=}, ... }
function E:buttonRow(g, y, h, items)
    local pad = self.pad
    local n = #items
    local w = floor((g.w - pad * (n + 1)) / n)
    local px                    -- one caption size for the whole row
    for _, it in ipairs(items) do
        local p = self:btnFont(g, w, h, it[1])
        if not px or p < px then px = p end
    end
    for i, it in ipairs(items) do
        self:button(g, pad + (i - 1) * (w + pad), y, w, h, it[1], it[2], { dark = it.dark, disabled = it.disabled, font = px })
    end
end

function E:header(g, left, right)
    local hb = floor(self.f.n * 1.55)
    g:rect(0, 0, g.w, hb, 1)
    local rw = 0
    if right then
        rw = g:textWidth(right, self.f.s, false)
        g:text(right, g.w - self.pad - rw, floor((hb - self.f.s) / 2), self.f.s, { color = 0 })
    end
    g:text(left, self.pad, floor((hb - self.f.n) / 2), self.f.n,
        { bold = true, color = 0, maxw = g.w - 3 * self.pad - rw })
    return hb
end

function E:hpBar(g, x, y, w, h, hp, maxhp)
    g:rect(x, y, w, h, 0)
    g:border(x, y, w, h, max(1, floor(self.bw / 2)), 1)
    local fw = floor((w - 4) * clamp(hp / maxhp, 0, 1))
    if fw > 0 then g:rect(x + 2, y + 2, fw, h - 4, 0.7) end
end

------------------------------------------------------------------------
-- screens
------------------------------------------------------------------------
function E:draw(g)
    if self.screen ~= "title" and self.title_drawn then
        TI.clear()                          -- free the poster once we are in the game
        self.title_drawn = nil
    end
    self.buttons = {}
    self.anim_rect = nil
    self:fonts(g)
    local fn = self["draw_" .. self.screen]
    if fn then fn(self, g) end
end

-- whole-Florida picture used on the title screen and the map screen
function E:drawFlorida(g, x0, y0, w, h, mode)
    local ts = min(w / self.W, h / self.H)
    local ox = x0 + floor((w - ts * self.W) / 2)
    local oy = y0 + floor((h - ts * self.H) / 2)
    local function color(ch, gx, gy)
        if mode == "title" then
            if ch == "~" or ch == "-" then return 0.12 end
            if ch == "X" then return 0.32 end
            if ch == "#" or ch == "B" then return 0.45 end
            return 0.88
        end
        local flat = self:inCity() and A.flat_city or A.flat
        if self.explored[key(gx, gy)] then return flat[ch] or 0.5 end
        if ch == "~" or ch == "-" or ch == "X" then return flat[ch] end
        return self:inCity() and 0.8 or 0.2
    end
    for gy = 1, self.H do
        local y = oy + floor((gy - 1) * ts)
        local yh = oy + floor(gy * ts) - y
        local runc, runx
        for gx = 1, self.W + 1 do
            local c = gx <= self.W and color(self.grid[gy][gx], gx, gy) or -1
            if c ~= runc then
                if runc and runc > 0.001 then
                    local xa = ox + floor((runx - 1) * ts)
                    local xb = ox + floor((gx - 1) * ts)
                    g:rect(xa, y, xb - xa, yh, runc)
                end
                runc, runx = c, gx
            end
        end
    end
    return ox, oy, ts
end

function E:draw_title(g)
    local pad = self.pad
    g:rect(0, 0, g.w, g.h, 0)
    local bh = floor(self.u * 0.075)
    local by = g.h - pad - bh               -- New game / Quit
    local sy = by - pad - bh                -- Start
    local ph = sy - pad                     -- poster above the buttons
    local cv = TI.poster(g, g.w, ph, D.TITLE_WORD1, D.TITLE_WORD2, D.SUBTITLE:upper())
    g:pixels(cv, 0, 0, 1)
    g:rect(0, ph, g.w, max(1, floor(self.bw / 2)), 1)
    self.title_drawn = true
    if self._has_save == nil then self._has_save = self:hasSave() end
    -- Start carries on with the saved game, or begins a new one
    self:button(g, pad, sy, g.w - 2 * pad, bh, "Start", function()
        if not (self._has_save and self:load()) then self:newGame() end
    end, { dark = true })
    self:buttonRow(g, by, bh, {
        { "New game", function() self:newGame() end },
        { "Quit", function() self:quit() end },
    })
end

function E:draw_message(g)
    local f, pad = self.f, self.pad
    local m = self.msg
    local hb = self:header(g, m.title)
    local y = hb + pad
    if m.scene then
        local sh = floor(self.u * 0.24)
        A.scene(g, m.scene, pad, y, g.w - 2 * pad, sh, self.anim_tick)
        self:markAnim(pad, y, g.w - 2 * pad, sh)
        y = y + sh + pad
    elseif m.sprite and type(m.sprite) == "table" and D.enemies[m.sprite.id] then
        local sh = floor(self.u * 0.22)
        self:drawFoe(g, m.sprite.id, D.enemies[m.sprite.id], m.sprite.backdrop, pad, y, g.w - 2 * pad, sh)
        y = y + sh + pad
    end
    local bh = floor(self.u * 0.075)
    local by = g.h - pad - bh
    g:textbox(m.text, pad * 2, y, g.w - pad * 4, f.n, { maxh = by - pad - y })
    local items = {}
    for _, b in ipairs(m.buttons or {}) do
        table.insert(items, { b[1], b[2], dark = (#items == 0 and not b.disabled), disabled = b.disabled })
    end
    if #items > 0 then self:buttonRow(g, by, bh, items) end
end

function E:draw_ending(g)
    local f, pad = self.f, self.pad
    g:rect(0, 0, g.w, g.h, 0)
    local bh = floor(self.u * 0.075)
    local by = g.h - pad - bh
    local sh = floor(self.u * 0.3)
    local y = max(pad, floor((by - sh - f.t * 2 - f.n * 3) / 2))
    A.scene(g, "escape", pad, y, g.w - 2 * pad, sh, self.anim_tick)
    self:markAnim(pad, y, g.w - 2 * pad, sh)
    y = y + sh + floor(f.t * 0.7)
    g:text("To be continued...", 0, y, f.t, { bold = true, w = g.w, align = "center", maxw = g.w - 2 * pad })
    g:text(D.TITLE, 0, y + floor(f.t * 1.5), f.n, { w = g.w, align = "center", color = 0.7 })
    self:buttonRow(g, by, bh, {
        { "Title screen", function() self:toTitle() end, dark = true },
        { "Quit", function() self:quit() end },
    })
end

function E:draw_gameover(g) self:draw_message(g) end

function E:statusLine(g, y)
    local s = self.s
    local txt = "Scrap " .. s.scrap .. "   Ammo " .. s.ammo .. "   Medkits " .. s.medkits
    if s.keys.keycard then txt = txt .. "   Keycard" end
    g:text(txt, 0, y, self.f.s, { w = g.w, align = "center" })
end

function E:partyRows(g, y, rowh)
    local f, pad = self.f, self.pad
    local s = self.s
    local namew = floor(g.w * 0.17)
    local barw = floor(g.w * 0.22)
    for i, r in ipairs(s.party) do
        local t = D.party[i]
        local ry = y + (i - 1) * rowh
        local ty = ry + floor((rowh - f.s) / 2)
        g:text(t.short, pad, ty, f.s, { bold = true, color = r.hp > 0 and 1 or 0.5 })
        g:text("L" .. r.level, pad + namew, ty, f.s, {})
        local bx = pad + namew + floor(g.w * 0.07)
        if r.hp > 0 then
            self:hpBar(g, bx, ry + floor(rowh * 0.22), barw, floor(rowh * 0.56), r.hp, r.maxhp)
        else
            g:text("DOWN", bx, ty, f.s, { bold = true, w = barw, align = "center" })
        end
        g:text(r.hp .. "/" .. r.maxhp, bx + barw + pad, ty, f.s, {})
        local wx = bx + barw + pad + floor(g.w * 0.13)
        g:text(self:weapon(r).name, wx, ty, f.s, { maxw = g.w - wx - pad, color = 0.75 })
    end
end

function E:draw_map(g)
    local f, pad = self.f, self.pad
    local s = self.s
    local here = self:cell(s.x, s.y)
    local city = self:inCity()
    local near = self:nearPlace(city and 4 or 6)
    local where = self.terrain[here].name
    local place_here = self.place_at[key(s.x, s.y)]
    if place_here then
        where = self:placeDef(place_here).label
    elseif near and (city or s.known[near]) and (not city or self.explored[key(self.m.places[near].x, self.m.places[near].y)]) then
        where = where .. " near " .. self:placeDef(near).label
    end
    if city then where = self.m.name .. ": " .. where end
    local hb = self:header(g, where, "Day " .. s.day)

    local bh = floor(self.u * 0.072)
    local by = g.h - pad - bh
    local logn = 2
    local logy = by - pad - logn * f.s
    local rowh = floor(f.s * 1.45)
    local party_y = logy - pad - rowh * 4
    local top = hb + pad
    local avail = party_y - pad - top
    local ts = min(floor((g.w - 2 * pad) / 11), floor(avail / 7))
    local cols = floor((g.w - 2 * pad) / ts)
    if cols % 2 == 0 then cols = cols - 1 end
    local rows = floor(avail / ts)
    if rows % 2 == 0 then rows = rows - 1 end
    local mw, mh = cols * ts, rows * ts
    local mx = floor((g.w - mw) / 2)
    local my = top + floor((avail - mh) / 2)
    local hc, hr = (cols - 1) / 2, (rows - 1) / 2

    local function isroad(x, y)
        local ch = self:cell(x, y)
        return ch == "#" or ch == "B" or ch == "=" or ch == "E" or self.place_at[key(x, y)] ~= nil
    end
    local draw_tile = city and A.city_tile or A.tile
    local labels = {}
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local gx, gy = s.x + c - hc, s.y + r - hr
            local px, py = mx + c * ts, my + r * ts
            local inb = gx >= 1 and gy >= 1 and gx <= self.W and gy <= self.H
            if inb and not self.explored[key(gx, gy)] then
                A.fog(g, px, py, ts, gx, gy)
            else
                local ch = self:cell(gx, gy)
                local conn
                if ch == "#" or ch == "B" or ch == "=" or ch == "E" then
                    conn = { n = isroad(gx, gy - 1), s = isroad(gx, gy + 1), w = isroad(gx - 1, gy), e = isroad(gx + 1, gy) }
                end
                draw_tile(g, ch, px, py, ts, gx, gy, conn)
                local id = inb and self.place_at[key(gx, gy)]
                if id then
                    if city then
                        A.spot_icon(g, px, py, ts, s.flags["visited_" .. id])
                    else
                        A.place_icon(g, px, py, ts, s.flags["visited_" .. id])
                    end
                    table.insert(labels, { self:placeDef(id).label, px + ts / 2, py + ts })
                elseif city and ch == "E" then
                    table.insert(labels, { "Exit", px + ts / 2, py + ts })
                end
            end
        end
    end
    local alive = {}
    for i, r in ipairs(s.party) do alive[i] = r.hp > 0 end
    A.team_icon(g, mx + hc * ts, my + hr * ts, ts, alive)
    for _, l in ipairs(labels) do
        local tw = g:textWidth(l[1], f.s, true)
        local lx = clamp(l[2] - tw / 2, mx + 2, mx + mw - tw - 6)
        local ly = min(l[3] - floor(f.s * 0.2), my + mh - f.s - 4)
        g:rect(lx - 3, ly - 1, tw + 6, f.s + 2, 0)
        g:border(lx - 3, ly - 1, tw + 6, f.s + 2, 1, 1)
        g:text(l[1], lx, ly, f.s, { bold = true })
    end
    g:border(mx - self.bw, my - self.bw, mw + 2 * self.bw, mh + 2 * self.bw, self.bw, 1)
    self:addHit(mx, my, mw, mh, function(x, y)
        local c = floor((x - mx) / ts)
        local r = floor((y - my) / ts)
        self:walkTo(s.x + c - hc, s.y + r - hr)
    end, "map")

    self:partyRows(g, party_y, rowh)
    self:addHit(0, party_y, g.w, rowh * 4, function() self:go("party") end, "partyrows")

    local n = #self.log
    for i = 1, logn do
        local line = self.log[n - logn + i]
        if line then
            g:text(line, pad, logy + (i - 1) * f.s, f.s, { maxw = g.w - 2 * pad, color = i == logn and 1 or 0.6 })
        end
    end

    local mid
    if place_here then
        mid = { "Enter", function() self:enterPlace(place_here) end, dark = true }
    elseif city then
        mid = { "Leave city", function() self:leaveCity() end }
    else
        mid = { "Camp", function() self:rest() end }
    end
    self:buttonRow(g, by, bh, {
        { "Team", function() self:go("party") end },
        { city and "City map" or "Florida", function() self:go("overview") end },
        mid,
        { "Save", function() self:save() end },
        { "Quit", function() self:quit() end },
    })
end

function E:draw_overview(g)
    local f, pad = self.f, self.pad
    local s = self.s
    local city = self:inCity()
    local hb = self:header(g, "Map of " .. self.m.name, "Day " .. s.day)
    local bh = floor(self.u * 0.072)
    local by = g.h - pad - bh
    local legend_y = by - pad - f.s * 2
    local ox, oy, ts = self:drawFlorida(g, pad, hb + pad, g.w - 2 * pad, legend_y - hb - 2 * pad, "explore")
    g:border(ox - 1, oy - 1, ts * self.W + 2, ts * self.H + 2, 1, 1)
    for id, p in pairs(self.m.places) do
        local known = s.known[id]
        if city then known = self.explored[key(p.x, p.y)] end
        if known then
            local cx = ox + (p.x - 0.5) * ts
            local cy = oy + (p.y - 0.5) * ts
            local r = max(3, ts * (city and 0.45 or 0.8))
            g:rect(cx - r, cy - r, 2 * r, 2 * r, 1)
            g:rect(cx - r / 2, cy - r / 2, r, r, s.flags["visited_" .. id] and 1 or 0)
            local label = self:placeDef(id).label
            local tw = g:textWidth(label, f.s, true)
            local lx = cx + r + 3
            if lx + tw > ox + ts * self.W then lx = cx - r - 3 - tw end
            g:rect(lx - 2, cy - f.s / 2, tw + 4, f.s, 0)
            g:text(label, lx, cy - f.s / 2, f.s, { bold = true })
        end
    end
    local px = ox + (s.x - 0.5) * ts
    local py = oy + (s.y - 0.5) * ts
    local pr = city and 0.6 or 1.4
    g:circle(px, py, max(5, ts * pr), 0)
    g:circle(px, py, max(4, ts * pr * 0.8), 1)
    g:circle(px, py, max(2, ts * pr * 0.35), 0)
    g:text(city and "Dark: unexplored. Squares: landmarks you have seen. Ring: your team."
        or "Light: unexplored. Squares: known places (filled = visited). Ring: your team.",
        pad, legend_y, f.s, { maxw = g.w - 2 * pad, color = 0.7 })
    local explored = 0
    for _ in pairs(self.explored) do explored = explored + 1 end
    g:text(string.format("Explored %d tiles  ·  Steps %d", explored, s.steps), pad, legend_y + f.s, f.s, { color = 0.7 })
    self:button(g, pad, by, g.w - 2 * pad, bh, city and "Back to the streets" or "Back to the road",
        function() self:go("map") end, { dark = true })
end

function E:draw_party(g)
    local f, pad = self.f, self.pad
    local s = self.s
    local hb = self:header(g, "The Rangers", "Day " .. s.day)
    local bh = floor(self.u * 0.072)
    local by = g.h - pad - bh
    local status_y = by - pad - f.s
    local avail = status_y - pad - hb - pad
    local ph = floor(avail / 4)
    for i, r in ipairs(s.party) do
        local t = D.party[i]
        local y = hb + pad + (i - 1) * ph
        local card_h = ph - pad / 2
        g:border(pad, y, g.w - 2 * pad, card_h, self.bw, 1)
        -- silhouette portrait on the left (sharp, screen resolution)
        local inset = self.bw + 2
        local sh = floor(card_h - 2 * inset)
        local sw = floor(sh * 100 / 140)
        local sx, sy = pad + inset, y + inset
        g:pixels(TM.portrait(i, sw, sh), sx, sy, 1)
        if r.hp <= 0 then
            g:rect(sx, sy + sh - f.s - 6, sw, f.s + 6, 1)
            g:text("DOWN", sx, sy + sh - f.s - 3, f.s, { bold = true, color = 0, w = sw, align = "center" })
        end
        -- details on the right
        local x = sx + sw + pad
        local cw = g.w - x - 2 * pad
        local ly = y + pad / 2
        local lvl = "Level " .. r.level
        local lw = g:textWidth(lvl, f.s, true)
        g:text(t.name, x, ly, f.n, { bold = true, maxw = cw - lw - pad })
        g:text(lvl, g.w - pad * 2 - lw, ly + floor((f.n - f.s) / 2), f.s, { bold = true })
        ly = ly + f.n + 1
        g:text(t.role, x, ly, f.s, { color = 0.6, maxw = cw })
        ly = ly + f.s + 3
        local w, a = self:weapon(r), self:armor(r)
        local hpbw = floor(cw * 0.32)
        if r.hp > 0 then
            self:hpBar(g, x, ly + 2, hpbw, f.s - 4, r.hp, r.maxhp)
        else
            g:text("DOWN", x, ly, f.s, { bold = true })
        end
        g:text(r.hp .. "/" .. r.maxhp .. " HP   Skill " .. r.skill .. "%   XP " .. r.xp .. "/" .. self:xpNext(r.level),
            x + hpbw + pad / 2, ly, f.s, { maxw = cw - hpbw - pad / 2 })
        ly = ly + f.s + 2
        local wtxt = w.name .. " (" .. dice_str(w.dmg) .. ((w.shots or 1) > 1 and (" x" .. w.shots) or "") ..
            (w.melee and ", melee" or (", " .. w.range .. " ft")) .. ")"
        g:text(wtxt, x, ly, f.s, { maxw = cw })
        ly = ly + f.s + 2
        g:text(a.name .. " (AC " .. a.ac .. ")", x, ly, f.s, { maxw = cw })
        ly = ly + f.s + 3
        local room = y + card_h - inset - ly
        if room >= f.s then
            g:textbox(t.bio, x, ly, cw, f.s, { maxh = room })
        end
    end
    self:statusLine(g, status_y)
    self:buttonRow(g, by, bh, {
        { "Use medkit", function() self:useMedkit() end, disabled = s.medkits <= 0 },
        { self.prefs.animate and "Animation: on" or "Animation: off", function() self:setAnimate(not self.prefs.animate) end },
        { "Back", function() self:go("map") end, dark = true },
    })
end

function E:draw_place(g)
    local f, pad = self.f, self.pad
    local s = self.s
    local id = self.place
    local p = self:placeDef(id)
    local hb = self:header(g, p.name, self:inCity() and self.m.name or p.label)
    local y = hb + pad
    local sh = floor(self.u * 0.25)
    A.scene(g, self:placeScene(id), pad, y, g.w - 2 * pad, sh, self.anim_tick)
    self:markAnim(pad, y, g.w - 2 * pad, sh)
    y = y + sh + pad
    local desc = self:placeDesc(id)
    local bh = floor(self.u * 0.072)
    local acts = self:placeActions(id)
    local status_y = g.h - pad - 2 * f.s - 4
    local list_h = (#acts + 1) * (bh + pad)
    local msg_h = self.place_msg and (f.s + pad) or 0
    local text_h = status_y - list_h - msg_h - y - pad
    local used = g:textbox(desc, pad * 2, y, g.w - pad * 4, f.n, { maxh = text_h })
    y = y + min(used, text_h) + pad
    if self.place_msg then
        g:text(self.place_msg, pad * 2, y, f.s, { bold = true, maxw = g.w - 4 * pad })
        y = y + f.s + pad
    end
    local ay = status_y - list_h
    for _, a in ipairs(acts) do
        self:button(g, pad, ay, g.w - 2 * pad, bh, a[1], function() self.place_msg = nil self:doAction(a[2]) end)
        ay = ay + bh + pad
    end
    self:button(g, pad, ay, g.w - 2 * pad, bh, "Leave", function() self:leavePlace() end, { dark = true })
    self:partyHpLine(g, status_y)
    self:statusLine(g, g.h - pad - f.s)
end

function E:partyHpLine(g, y)
    local parts = {}
    for i, r in ipairs(self.s.party) do
        table.insert(parts, D.party[i].short .. " " .. r.hp .. "/" .. r.maxhp)
    end
    g:text(table.concat(parts, "   "), 0, y, self.f.s, { w = g.w, align = "center", maxw = g.w - 2 * self.pad })
end

function E:draw_shop(g)
    local f, pad = self.f, self.pad
    local s = self.s
    local shop = D.shops[self.shop]
    local hb = self:header(g, shop.name, "Scrap " .. s.scrap)
    local y = hb + pad
    g:text("Tap an item to buy it. Gear goes to the ranger who needs it most.", pad, y, f.s,
        { maxw = g.w - 2 * pad, color = 0.7 })
    y = y + f.s + pad
    local rowh = floor(self.u * 0.085)
    for _, code in ipairs(shop.items) do
        local name, price, info = self:shopItem(code)
        local afford = s.scrap >= price
        self:button(g, pad, y, g.w - 2 * pad, rowh, "", function() self:buy(code) end, { id = "buy:" .. code })
        g:text(name, pad * 2, y + floor(rowh * 0.12), f.n, { bold = true, color = afford and 1 or 0.5, maxw = g.w * 0.6 })
        g:text(info, pad * 2, y + floor(rowh * 0.12) + f.n + 2, f.s, { color = 0.65, maxw = g.w * 0.62 })
        local ptxt = price .. " scrap"
        local pw = g:textWidth(ptxt, f.n, true)
        g:text(ptxt, g.w - pad * 2 - pw, y + floor((rowh - f.n) / 2), f.n, { bold = true, color = afford and 1 or 0.5 })
        y = y + rowh + pad
    end
    if self.shop_msg then
        g:textbox(self.shop_msg, pad * 2, y, g.w - 4 * pad, f.n, { maxh = f.n * 3 })
    end
    local bh = floor(self.u * 0.072)
    local by = g.h - pad - bh
    self:partyHpLine(g, by - pad - f.s * 2 - 2)
    self:statusLine(g, by - pad - f.s)
    self:button(g, pad, by, g.w - 2 * pad, bh, "Done", function() self:go("place") end, { dark = true })
end

function E:draw_combat(g)
    local f, pad = self.f, self.pad
    local s, c = self.s, self.combat
    local hb = self:header(g, c.title, "Round " .. c.round)
    local y = hb + pad
    -- picture window with enemy groups
    local ph = floor(self.u * 0.33)
    local n = #c.groups
    local gw = floor((g.w - pad * (n + 1)) / max(1, n))
    for i, grp in ipairs(c.groups) do
        local x = pad + (i - 1) * (gw + pad)
        g:rect(x, y, gw, ph, 0.04)
        g:border(x, y, gw, ph, self.bw, 1)
        local sprite_h = ph - f.s * 2 - pad * 2
        self:drawFoe(g, grp.id, grp.e, c.backdrop, x + pad, y + pad, gw - 2 * pad, sprite_h, i)
        local alive = self:groupAlive(grp)
        local hp = 0
        for _, v in ipairs(grp.hp) do hp = hp + v end
        g:text(alive .. " " .. self:groupName(grp), x + 4, y + ph - f.s * 2 - pad / 2, f.s,
            { bold = true, w = gw - 8, align = "center", maxw = gw - 8 })
        local bx = x + pad
        local bw = gw - 2 * pad
        local barw = floor(bw * 0.55)
        g:text(grp.dist .. " ft", bx, y + ph - f.s - pad / 2, f.s, {})
        self:hpBar(g, bx + bw - barw, y + ph - f.s - pad / 2 + 2, barw, f.s - 4, hp, grp.maxhp)
    end
    y = y + ph + pad
    -- party orders
    local rowh = floor(self.u * 0.06)
    for i, r in ipairs(s.party) do
        local t = D.party[i]
        local ry = y + (i - 1) * (rowh + pad / 2)
        local down = r.hp <= 0
        g:rect(pad, ry, g.w - 2 * pad, rowh, down and 0.1 or 0)
        g:border(pad, ry, g.w - 2 * pad, rowh, self.bw, down and 0.45 or 1)
        local ty = ry + floor((rowh - f.s) / 2)
        g:text(t.short, pad * 2, ty, f.s, { bold = true, color = down and 0.5 or 1 })
        local hx = pad * 2 + floor(g.w * 0.13)
        local barw = floor(g.w * 0.16)
        if down then
            g:text("DOWN", hx, ty, f.s, { bold = true, color = 0.5 })
        else
            self:hpBar(g, hx, ry + floor(rowh * 0.3), barw, floor(rowh * 0.4), r.hp, r.maxhp)
            g:text(tostring(r.hp), hx + barw + 4, ty, f.s, {})
        end
        if not down then
            local ox = hx + barw + floor(g.w * 0.07)
            g:text(self:orderLabel(i), ox, ty, f.s, { bold = true, maxw = g.w - ox - pad * 2 })
            self:addHit(pad, ry, g.w - 2 * pad, rowh, function() self:cycleOrder(i) end, "order" .. i)
        end
    end
    y = y + 4 * (rowh + pad / 2) + pad / 2
    -- log
    local bh = floor(self.u * 0.072)
    local by = g.h - pad - bh
    local status_y = by - pad - f.s
    local lines = floor((status_y - pad - y) / f.s)
    local log = c.log
    local first = max(1, #log - lines + 1)
    for i = first, #log do
        g:text(log[i], pad, y + (i - first) * f.s, f.s, { maxw = g.w - 2 * pad })
    end
    g:rect(pad, status_y - pad / 2, g.w - 2 * pad, 1, 0.5)
    g:text("Ammo " .. s.ammo .. "   Medkits " .. s.medkits, 0, status_y, f.s, { w = g.w, align = "center" })
    self:buttonRow(g, by, bh, {
        { "FIGHT", function() self:fightRound() end, dark = true },
        { "Auto orders", function() self:autoOrders() end },
        { "Flee", function() self:flee() end },
    })
end

return E
