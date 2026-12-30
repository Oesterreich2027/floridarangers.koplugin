-- Florida Rangers: sharp silhouette portraits of the four rangers.
-- Shapes are vector-like (polygons, ellipses, thick lines) rendered at twice
-- the screen size and averaged down, so edges are smooth, not pixelated.
-- The designs are original wasteland archetypes for this game's characters.

local PX = require("frgame_px")

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local T = {}
local cache = {}

local INK = 1.0

-- drawing helpers in a virtual 100 x 140 space, mapped onto the canvas
local function painter(cv, k, ox, oy)
    local S = {}
    function S.E(cx, cy, rx, ry, lv) cv:ellipse(ox + cx * k, oy + cy * k, rx * k, ry * k, lv or INK) end
    function S.P(pts, lv)
        local q = {}
        for i = 1, #pts, 2 do
            q[i] = ox + pts[i] * k
            q[i + 1] = oy + pts[i + 1] * k
        end
        cv:poly(q, lv or INK)
    end
    function S.L(x0, y0, x1, y1, th, lv)
        local dx, dy = x1 - x0, y1 - y0
        local len = sqrt(dx * dx + dy * dy)
        if len == 0 then return end
        local nx, ny = -dy / len * th / 2, dx / len * th / 2
        S.P({ x0 + nx, y0 + ny, x1 + nx, y1 + ny, x1 - nx, y1 - ny, x0 - nx, y0 - ny }, lv)
        S.E(x0, y0, th / 2, th / 2, lv)
        S.E(x1, y1, th / 2, th / 2, lv)
    end
    function S.R(x, y, w, h, lv) cv:rect(ox + x * k, oy + y * k, w * k, h * k, lv or INK) end
    return S
end

-- desert sunset behind every figure
local function backdrop(cv, S, extra)
    local h = cv.h
    for y = 0, h - 1 do
        local t = y / h
        local lv
        if t < 0.72 then
            lv = 0.42 - 0.40 * (t / 0.72)
        else
            lv = 0.02
        end
        cv:span(0, cv.w, y, lv)
    end
    -- low sun and its halo
    S.E(50, 100, 36, 36, 0.08)
    S.E(50, 100, 25, 25, 0.0)
    if extra then extra(S) end
    -- dunes and ground
    S.P({ -10, 112, 20, 104, 45, 110, 70, 102, 110, 108, 110, 150, -10, 150 }, 0.62)
    S.P({ -10, 124, 30, 118, 60, 124, 110, 116, 110, 150, -10, 150 }, 0.8)
    S.R(-10, 130, 130, 20, 0.88)
end

-- tapered limb from (x0,y0) width w0 to (x1,y1) width w1, rounded ends
local function limb(S, x0, y0, w0, x1, y1, w1, lv)
    local dx, dy = x1 - x0, y1 - y0
    local len = sqrt(dx * dx + dy * dy)
    if len == 0 then return end
    local nx, ny = -dy / len, dx / len
    S.P({ x0 + nx * w0 / 2, y0 + ny * w0 / 2, x1 + nx * w1 / 2, y1 + ny * w1 / 2,
          x1 - nx * w1 / 2, y1 - ny * w1 / 2, x0 - nx * w0 / 2, y0 - ny * w0 / 2 }, lv)
    S.E(x0, y0, w0 / 2, w0 / 2, lv)
    S.E(x1, y1, w1 / 2, w1 / 2, lv)
end

local function boot(S, x, y, dir)
    -- toe points in `dir` (-1 left, 1 right)
    S.P({ x - 4, y - 4, x + 4, y - 4, x + 4 + (dir > 0 and 5 or 0), y + 2, x + 4 + (dir > 0 and 5 or 0), y + 5,
          x - 4 - (dir < 0 and 5 or 0), y + 5, x - 4 - (dir < 0 and 5 or 0), y + 2 })
end

-- Rosa Vega, the leader: long windblown coat, peaked cap, scarf, pistol
local function vega(S)
    -- legs and boots
    limb(S, 45, 86, 9, 43, 124, 6)
    limb(S, 55, 86, 9, 58, 124, 6)
    boot(S, 43, 127, -1)
    boot(S, 58, 127, 1)
    -- long coat, hem flaring to the right in the wind
    S.P({ 44, 33, 56, 33, 65, 38, 67, 50, 66, 64, 70, 84, 80, 100, 88, 110, 76, 106, 68, 102,
          60, 98, 52, 96, 44, 98, 36, 103, 29, 106, 32, 88, 34, 64, 33, 50, 35, 38 })
    -- coat collar
    S.P({ 42, 30, 47, 36, 50, 34, 53, 36, 58, 30, 56, 40, 44, 40 })
    -- right arm hanging with the pistol
    limb(S, 37, 41, 9, 33, 63, 7)
    limb(S, 33, 63, 7, 31, 79, 6)
    S.E(31, 81, 3.2, 3.8)
    S.P({ 28, 80, 34, 80, 35, 84, 31, 96, 27.5, 95, 29.5, 85 })
    -- left arm, hand on the hip
    limb(S, 63, 41, 9, 71, 57, 7)
    limb(S, 71, 57, 7, 62, 68, 6)
    -- neck, head, hair, cap
    S.P({ 46, 28, 54, 28, 55, 35, 45, 35 })
    S.E(50, 23, 6.5, 8)
    S.P({ 55, 22, 60, 26, 58, 30, 54, 27 })
    S.E(50, 16, 7.5, 4.5)
    S.P({ 42, 17, 58, 16, 58, 19, 42, 20 })
    S.P({ 43, 18, 34, 20, 35, 22, 44, 21 })
    -- scarf streaming to the right
    S.P({ 46, 32, 56, 31, 70, 25, 87, 22, 77, 29, 90, 33, 71, 36, 56, 37 })
end

-- Deacon Pike, the mechanic: broad build, giant wrench on the shoulder,
-- goggles pushed up, tool belt, machete
local function pike(S)
    -- wide stance legs and boots
    limb(S, 42, 86, 12, 33, 123, 8)
    limb(S, 58, 86, 12, 67, 123, 8)
    boot(S, 32, 127, -1)
    boot(S, 68, 127, 1)
    -- heavy torso: sloped shoulders, barrel chest
    S.P({ 42, 32, 58, 32, 72, 39, 75, 50, 71, 64, 67, 88, 33, 88, 29, 64, 25, 50, 28, 39 })
    -- tool belt with tools sticking out
    S.R(31, 82, 38, 6)
    S.P({ 35, 85, 32, 98, 35, 98, 38, 87 })
    S.P({ 61, 85, 66, 97, 68.5, 96, 64.5, 85 })
    S.P({ 48, 86, 47, 95, 51, 95, 52, 86 })
    -- left arm down holding a machete
    limb(S, 29, 44, 12, 23, 66, 9)
    limb(S, 23, 66, 9, 22, 82, 7)
    S.E(22, 84, 4, 4.5)
    S.P({ 20, 86, 24.5, 87, 21, 117, 17, 120, 16.5, 114 })
    -- right arm raised, gripping the wrench on the shoulder
    limb(S, 71, 44, 12, 79, 58, 9)
    limb(S, 79, 58, 9, 71, 37, 7)
    -- the giant wrench across the shoulders
    limb(S, 76, 38, 6, 30, 12, 6)
    S.P({ 33, 15, 26, 4, 22, 2, 18, 7, 25, 12, 20, 17, 24, 21, 31, 18 })
    -- thick neck and head
    S.P({ 43, 26, 57, 26, 59, 35, 41, 35 })
    S.E(50, 22, 8.5, 9.5)
    -- goggles pushed up on the forehead
    S.E(45, 16.5, 3.6, 3)
    S.E(55, 16.5, 3.6, 3)
    S.P({ 40, 15.5, 60, 15.5, 60, 18, 40, 18 })
    -- beard
    S.P({ 42, 24, 58, 24, 56, 35, 50, 38, 44, 35 })
end

-- Juniper Hale, the medic: slim, ponytail in the wind, respirator at the
-- neck, satchel on the hip, medkit with a cross
local function hale(S)
    -- legs and boots
    limb(S, 46, 84, 8, 44, 124, 5)
    limb(S, 54, 84, 8, 58, 124, 5)
    boot(S, 44, 127, -1)
    boot(S, 58, 127, 1)
    -- jacket: shoulders, waist, hips
    S.P({ 45, 33, 55, 33, 61, 37, 62, 48, 58, 64, 61, 86, 39, 86, 42, 64, 38, 48, 39, 37 })
    -- satchel on the hip and its strap
    S.P({ 60, 70, 73, 69, 75, 86, 61, 87 })
    limb(S, 44, 36, 2, 64, 70, 2)
    -- left arm holding the medkit out
    limb(S, 40, 40, 7, 31, 58, 5.5)
    limb(S, 31, 58, 5.5, 27, 70, 4.5)
    S.R(15, 69, 19, 15)
    S.R(21, 66, 7, 4)
    -- right arm resting on the satchel
    limb(S, 60, 40, 7, 65, 56, 5.5)
    limb(S, 65, 56, 5.5, 66, 68, 4.5)
    -- neck, respirator, head, ponytail
    S.P({ 47, 27, 53, 27, 54, 34, 46, 34 })
    S.E(50, 34, 6.5, 3.5)
    S.E(44.5, 35, 2.5, 2.5)
    S.E(55.5, 35, 2.5, 2.5)
    S.E(50, 21, 6.5, 8)
    S.P({ 51, 13, 58, 13, 70, 17, 86, 25, 72, 24, 60, 21 })
    -- white cross on the medkit (cut out of the silhouette)
    S.R(22.8, 71.5, 3.4, 11, 0.02)
    S.R(19, 75.3, 11, 3.4, 0.02)
end

-- draw through a rotation: (ax, ay) in the shape's own coordinates lands on
-- (px, py), turned by `ang` radians (clockwise on screen)
local function rotated(S, ax, ay, px, py, ang)
    local c, sn = math.cos(ang), math.sin(ang)
    local function tf(x, y)
        local dx, dy = x - ax, y - ay
        return px + dx * c - dy * sn, py + dx * sn + dy * c
    end
    local R = {}
    function R.P(pts, lv)
        local q = {}
        for i = 1, #pts, 2 do q[i], q[i + 1] = tf(pts[i], pts[i + 1]) end
        S.P(q, lv)
    end
    function R.R(x, y, w, h, lv) R.P({ x, y, x + w, y, x + w, y + h, x, y + h }, lv) end
    function R.E(cx, cy, rx, ry, lv)
        if rx == ry then
            local x, y = tf(cx, cy)
            S.E(x, y, rx, ry, lv)
            return
        end
        local q = {}
        for i = 0, 15 do
            local an = i * math.pi / 8
            q[2 * i + 1], q[2 * i + 2] = tf(cx + rx * math.cos(an), cy + ry * math.sin(an))
        end
        S.P(q, lv)
    end
    return R
end

-- shifted copy of a painter, for rim-light outlines
local function shifted(S, dx, dy)
    local R = {}
    function R.P(pts, lv)
        local q = {}
        for i = 1, #pts, 2 do q[i], q[i + 1] = pts[i] + dx, pts[i + 1] + dy end
        S.P(q, lv)
    end
    function R.R(x, y, w, h, lv) S.R(x + dx, y + dy, w, h, lv) end
    function R.E(cx, cy, rx, ry, lv) S.E(cx + dx, cy + dy, rx, ry, lv) end
    return R
end

-- Bell's scoped rifle, muzzle pointing left (grip at 58,55)
local function rifle(S, lv)
    S.P({ 72, 45.5, 74, 56.5, 63, 55.5, 57, 52.5, 57, 48.5, 63, 47.5 }, lv)      -- butt stock
    S.P({ 56, 51, 60, 51, 58.5, 59, 54.5, 58.5 }, lv)                            -- pistol grip
    S.R(40, 47, 18, 5.5, lv)                                                     -- receiver
    S.P({ 44, 52, 49.5, 52, 48.5, 60, 42.5, 59 }, lv)                            -- magazine
    S.P({ 22, 47.8, 40, 47.5, 40, 52, 22, 51.4 }, lv)                            -- handguard
    limb(S, 22, 49.6, 2.6, 6, 49.6, 2.2, lv)                                     -- barrel
    S.R(3, 48.2, 4.5, 2.8, lv)                                                   -- muzzle brake
    S.P({ 12.5, 48.6, 13.5, 45.4, 14.5, 48.6 }, lv)                              -- front sight
    -- scope on two mounts
    S.R(37, 44.5, 2.5, 3, lv)
    S.R(50, 44.5, 2.5, 3, lv)
    S.R(34, 41.6, 21, 3.4, lv)
    S.P({ 29.5, 40.4, 34.5, 41.6, 34.5, 45, 29.5, 46.2 }, lv)
    S.P({ 55, 41.6, 58.5, 40.8, 58.5, 45.8, 55, 45 }, lv)
    -- sling hanging under the rifle
    limb(S, 62, 56, 1.3, 50, 63, 1.3, lv)
    limb(S, 50, 63, 1.3, 36, 61, 1.3, lv)
    limb(S, 36, 61, 1.3, 26, 52, 1.3, lv)
end

-- cowboy hat for a head centred at (57 + dx, 40 + dy):
-- tall creased crown on a wide brim, sides rolled up
local function cowboy_hat(S, dx, dy)
    local function P(pts, lv)
        local q = {}
        for i = 1, #pts, 2 do q[i], q[i + 1] = pts[i] + dx, pts[i + 1] + dy end
        S.P(q, lv)
    end
    P({ 48.5, 36, 50, 28.5, 51.5, 25, 54, 23.8, 57, 25.6, 60, 23.8, 62.5, 25, 64, 28.5, 65.5, 36 })
    P({ 39.5, 31.8, 42.5, 34, 47.5, 35.2, 57, 35.6, 66.5, 35.2, 71.5, 34, 74.5, 31.8,
       75.8, 32.6, 75, 35.4, 70.5, 37.8, 57, 38.8, 43.5, 37.8, 39, 35.4, 38.2, 32.6 })
    S.R(48.9 + dx, 32.6 + dy, 16.2, 1.5, 0.35)
end

-- Marcus Bell, the scout: kneeling, aiming a scoped rifle, cowboy hat, poncho
local function bell(S)
    -- kneeling legs
    limb(S, 56, 92, 11, 38, 96, 8)
    limb(S, 38, 96, 8, 37, 124, 6)
    boot(S, 37, 127, -1)
    limb(S, 66, 92, 11, 68, 126, 8)
    -- rear shin rising from the knee to the ankle, boot on its toes, heel up
    limb(S, 68, 127, 7.5, 82, 121, 6)
    S.P({ 79, 118.5, 85.5, 115.8, 90.5, 116.8, 92, 122.6, 89.6, 123.2, 90.8, 130.2,
          90, 132, 84.5, 132.2, 82.5, 126.5, 79, 124 })
    -- poncho with a ragged hem
    S.P({ 52, 50, 66, 49, 74, 62, 82, 90, 77, 88, 74, 94, 68, 91, 62, 96, 56, 92, 50, 95, 45, 92, 47, 66 })
    -- rear arm: elbow down and back, hand on the pistol grip
    limb(S, 64, 53, 8, 68, 62, 6.5)
    limb(S, 68, 62, 6.5, 58, 57, 5.5)
    -- front arm: elbow low, hand under the handguard
    limb(S, 54, 55, 7.5, 42, 62, 6)
    limb(S, 42, 62, 6, 31, 53, 5)
    -- the rifle, shouldered and aimed left
    rifle(S)
    -- head leaning onto the stock, neck
    S.P({ 56, 42, 63, 44, 64, 52, 55, 51 })
    S.E(57, 40, 6.2, 7)
    cowboy_hat(S, 0, 0)
end

-- Marcus Bell standing, rifle held across the body, muzzle up to the left
local RIFLE_ANG = math.atan2(0.8, 0.6)
local function bell_stand(S)
    -- legs and boots
    limb(S, 45, 84, 10, 41, 124, 6.5)
    limb(S, 55, 84, 10, 60, 124, 6.5)
    boot(S, 41, 127, -1)
    boot(S, 60, 127, 1)
    -- poncho with a ragged hem
    S.P({ 44, 31, 56, 31, 64, 36, 68, 56, 71, 82, 66, 80, 62, 86, 56, 83, 50, 88,
          44, 83, 38, 86, 34, 80, 29, 82, 32, 56, 36, 36 })
    -- the rifle with a thin light rim so it reads against the poncho
    local G = rotated(S, 58, 55, 62, 74, RIFLE_ANG)
    for _, o in ipairs({ { -0.7, 0 }, { 0.7, 0 }, { 0, -0.7 }, { 0, 0.7 } }) do
        rifle(shifted(G, o[1], o[2]), 0.45)
    end
    rifle(G)
    -- right arm down to the grip at the hip, left arm across to the handguard
    limb(S, 62, 38, 7.5, 67, 58, 6.5)
    limb(S, 67, 58, 6.5, 62, 73, 5.5)
    limb(S, 38, 38, 7.5, 35, 55, 6.5)
    limb(S, 35, 55, 6.5, 46, 52, 5.5)
    -- neck, head, hat
    S.P({ 46, 26, 54, 26, 55, 33, 45, 33 })
    S.E(50, 22, 6.2, 7)
    cowboy_hat(S, -7, -18)
end

-- distant landmarks behind each ranger
local EXTRA = {
    function(S) -- lighthouse
        S.P({ 84, 104, 92, 104, 90, 76, 86, 76 }, 0.45)
        S.R(85, 72, 6, 4, 0.45)
        S.P({ 84, 72, 88, 66, 92, 72 }, 0.45)
    end,
    function(S) -- wrecked car
        S.P({ 4, 106, 30, 106, 28, 100, 22, 99, 18, 95, 10, 95, 6, 100 }, 0.45)
        S.E(10, 106, 3, 3, 0.45)
        S.E(24, 106, 3, 3, 0.45)
    end,
    function(S) -- ruined towers
        S.P({ 76, 106, 76, 80, 82, 78, 84, 84, 84, 106 }, 0.45)
        S.P({ 86, 106, 86, 88, 92, 86, 94, 106 }, 0.45)
    end,
    function(S) -- palm trees
        for _, x in ipairs({ 12, 88 }) do
            S.P({ x - 1, 106, x + 1.2, 106, x + 3.2, 80, x + 1.6, 80 }, 0.45)
            local tx, ty = x + 2.4, 80
            for _, f in ipairs({ { -11, 4 }, { -8, -3 }, { -2, -6 }, { 6, -4 }, { 11, 3 } }) do
                local ex, ey = tx + f[1], ty + f[2]
                local mx, my = tx + f[1] * 0.55, ty + f[2] - 2.5
                S.P({ tx, ty - 0.8, mx, my - 1.2, ex, ey, mx, my + 0.8, tx, ty + 0.8 }, 0.45)
            end
        end
    end,
}

local DRAW = { vega, pike, hale, bell }
local STAND = { vega, pike, hale, bell_stand }

-- helpers for other pictures (the title poster)
T.painter = painter
T.limb = limb

-- draw ranger i standing, its 100 x 140 box scaled by k with the top-left
-- of the box at (ox, oy) on the canvas
function T.figure(cv, i, k, ox, oy)
    STAND[i](painter(cv, k, ox, oy))
end

-- returns a w x h canvas with the anti-aliased silhouette of ranger i
function T.portrait(i, w, h)
    w, h = floor(w), floor(h)
    local key = i .. ":" .. w .. "x" .. h
    if cache[key] then return cache[key] end
    local ss = 2
    local cv = PX.new(w * ss, h * ss, 0)
    local k = min(cv.w / 100, cv.h / 140)
    local ox, oy = (cv.w - 100 * k) / 2, (cv.h - 140 * k)
    local S = painter(cv, k, ox, oy)
    backdrop(cv, S, EXTRA[i])
    DRAW[i](S, cv, k, ox, oy)
    -- average 2x2 blocks: smooth, sharp edges at screen resolution
    local out = PX.new(w, h, 0)
    local d, od, cw = cv.d, out.d, cv.w
    for y = 0, h - 1 do
        local r0, r1 = (2 * y) * cw + 1, (2 * y + 1) * cw + 1
        for x = 0, w - 1 do
            local x2 = 2 * x
            od[y * w + x + 1] = (d[r0 + x2] + d[r0 + x2 + 1] + d[r1 + x2] + d[r1 + x2 + 1]) / 4
        end
    end
    cv.d = nil          -- release the 2x canvas data (see frgame_title)
    cache[key] = out
    return out
end

return T
