-- Florida Rangers: detailed, animated foe portraits (64x48 pixel art).
-- Every foe has 4 frames. Each portrait is a backdrop (where the fight
-- happens) plus the creature, inked with a black outline like 80s art.

local PX = require("frgame_px")
local pat = PX.pat

local floor, max, min, sin, cos, pi = math.floor, math.max, math.min, math.sin, math.cos, math.pi

local F = {}
F.W, F.H = 64, 48

local W, V, L, M, G, D, K = 0, 0.12, 0.28, 0.45, 0.6, 0.78, 1
local SKIN = 0.3

local function wob(f, a) return ({ 0, a, 0, -a })[f + 1] end
local function bob(f) return ({ 0, -1, 0, 1 })[f + 1] end

------------------------------------------------------------------------
-- Backdrops
------------------------------------------------------------------------
local function sky(cv, horizon)
    for y = 0, horizon - 1 do
        local lv
        if y < 5 then lv = pat(0.22, 0.12, "check")
        elseif y < 12 then lv = pat(0.12, 0.05, "check")
        elseif y < 18 then lv = pat(0.05, 0.0, "dots")
        else lv = 0.03 end
        cv:span(0, cv.w, y, lv)
    end
end

local function hills(cv, y0, lv, seed)
    for x = 0, cv.w - 1 do
        local h = floor(2 + 2 * sin((x + seed) * 0.21) + 1.5 * sin((x + seed * 3) * 0.07))
        for y = y0 - h, y0 - 1 do cv:pset(x, y, lv) end
    end
end

local function ruins_skyline(cv, y0, tick)
    local x = 0
    local i = 0
    while x < cv.w do
        i = i + 1
        local bw = 5 + (i * 7) % 6
        local bh = 6 + (i * 13) % 12
        cv:rect(x, y0 - bh, bw, bh, i % 2 == 0 and 0.62 or 0.72)
        if i % 3 == 0 then cv:rect(x + bw - 2, y0 - bh, 2, 3, 0.05) end
        for wy = y0 - bh + 2, y0 - 3, 3 do
            for wx = x + 1, x + bw - 2, 2 do
                if (wx * 7 + wy * 3 + i) % 5 == 0 then cv:pset(wx, wy, 0.2) end
            end
        end
        x = x + bw + 1
    end
end

local function water(cv, y0, tick, lv)
    cv:rect(0, y0, cv.w, cv.h - y0, lv or pat(0.5, 0.42, "hline"))
    for r = 0, 3 do
        local y = y0 + 2 + r * 4
        local off = (tick * (r % 2 == 0 and 2 or -2) + r * 9) % 16
        for x = -16, cv.w, 16 do
            cv:rect(x + off, y, 5, 1, 0.2)
        end
    end
end

function F.backdrop(cv, kind, tick)
    tick = tick or 0
    if kind == "interior" then
        cv:rect(0, 0, cv.w, 30, pat(0.42, 0.52, "brick"))
        cv:rect(0, 4, cv.w, 2, 0.7)
        for x = 4, cv.w, 14 do cv:rect(x, 8, 8, 12, 0.25) cv:rect(x + 1, 9, 6, 10, pat(0.12, 0.2, "check")) end
        cv:rect(0, 30, cv.w, 18, pat(0.3, 0.45, "check"))
        cv:rect(0, 30, cv.w, 1, 0.8)
        return
    end
    local horizon = 28
    sky(cv, horizon)
    -- a cloud (static: the sky does not animate)
    local cx = 14
    cv:ellipse(cx, 7, 7, 2.5, 0.0)
    cv:ellipse(cx + 5, 5, 4, 2.5, 0.0)
    if kind == "swamp" then
        hills(cv, horizon, 0.55, 3)
        for i, x in ipairs({ 6, 22, 45, 58 }) do
            local h = 14 + (i * 5) % 7
            cv:poly({ x - 3, horizon, x - 1, horizon - h, x + 1, horizon - h, x + 3, horizon }, 0.8)
            cv:ellipse(x - 3, horizon - h, 5, 2, 0.72)
            cv:ellipse(x + 3, horizon - h - 2, 5, 2, 0.68)
            cv:ellipse(x, horizon - h + 3, 6, 2, 0.7)
            for k = -3, 3, 3 do cv:rect(x + k, horizon - h + 4, 1, 4 + (k % 2), 0.5) end
        end
        water(cv, horizon, tick, pat(0.42, 0.34, "hline"))
        for x = 2, cv.w, 7 do
            cv:rect(x, 36 + (x * 3) % 7, 1, 5, 0.75)
            cv:rect(x + 2, 38 + (x * 5) % 5, 1, 4, 0.7)
        end
    elseif kind == "beach" then
        water(cv, horizon, tick, pat(0.5, 0.42, "hline"))
        cv:rect(0, 35, cv.w, 13, pat(0.08, 0.22, "sparse"))
        local off = tick % 4
        cv:rect(0, 34, cv.w, 1, 0.0)
        cv:rect(off * 3, 35, cv.w, 1, 0.15)
    elseif kind == "water" then
        cv:rect(0, 14, cv.w, cv.h - 14, pat(0.55, 0.47, "hline"))
        cv:rect(0, 14, cv.w, 1, 0.25)
        water(cv, 15, tick, pat(0.55, 0.47, "hline"))
    elseif kind == "ruins" or kind == "street" or kind == "rubble" then
        ruins_skyline(cv, horizon, tick)
        cv:rect(0, horizon, cv.w, cv.h - horizon, pat(0.42, 0.52, "noise"))
        cv:rect(0, horizon + 9, cv.w, 1, 0.6)
        for x = 0, cv.w, 12 do cv:rect(x + (horizon % 5), horizon + 13, 5, 1, 0.15) end
        for i = 0, 4 do cv:rect(4 + i * 13, 31 + (i * 5) % 4, 3, 2, 0.75) end
    elseif kind == "forest" or kind == "park" then
        for x = -2, cv.w, 6 do
            local h = 9 + (x * 7) % 7
            for r = 0, h do
                local w = r * 0.45
                cv:span(floor(x - w), floor(x + w) + 1, horizon - h + r, 0.66)
            end
        end
        cv:rect(0, horizon, cv.w, cv.h - horizon, pat(0.22, 0.38, "noise"))
    elseif kind == "prairie" then
        hills(cv, horizon, 0.45, 7)
        cv:rect(0, horizon, cv.w, cv.h - horizon, pat(0.18, 0.3, "fur"))
        for x = 1, cv.w, 3 do
            local sway = ((x + tick) % 4 == 0) and 1 or 0
            cv:rect(x + sway, 30 + (x * 7) % 14, 1, 2, 0.55)
        end
    elseif kind == "road" then
        hills(cv, horizon, 0.5, 1)
        cv:rect(0, horizon, cv.w, cv.h - horizon, pat(0.15, 0.28, "noise"))
        cv:poly({ 26, horizon, 38, horizon, 64, 48, 0, 48 }, pat(0.55, 0.62, "noise"))
        for k = 0, 3 do
            local y = horizon + 2 + k * 5
            cv:rect(31 + k * 0.5, y, 2, 2 + k, 0.08)
        end
    else -- scrub
        hills(cv, horizon, 0.5, 5)
        for x = 4, cv.w, 9 do cv:ellipse(x, horizon - 1, 3, 2, 0.58) end
        cv:rect(0, horizon, cv.w, cv.h - horizon, pat(0.12, 0.26, "noise"))
    end
end

------------------------------------------------------------------------
-- Creatures (drawn on a transparent canvas, ground line at y = 46)
------------------------------------------------------------------------
local C = {}

-- draw through a scale/offset transform (to frame a creature larger or smaller)
local function scaled(cv, s, ox, oy)
    local p = {}
    function p.rect(_, x, y, w, h, lv) cv:rect(ox + x * s, oy + y * s, w * s, h * s, lv) end
    function p.ellipse(_, cx, cy, rx, ry, lv) cv:ellipse(ox + cx * s, oy + cy * s, rx * s, ry * s, lv) end
    function p.circle(_, cx, cy, r, lv) cv:circle(ox + cx * s, oy + cy * s, r * s, lv) end
    function p.poly(_, pts, lv)
        local q = {}
        for i = 1, #pts, 2 do q[i] = ox + pts[i] * s q[i + 1] = oy + pts[i + 1] * s end
        cv:poly(q, lv)
    end
    function p.line(_, x0, y0, x1, y1, lv, th) cv:line(ox + x0 * s, oy + y0 * s, ox + x1 * s, oy + y1 * s, lv, max(1, (th or 1) * s)) end
    function p.pset(_, x, y, lv) cv:rect(ox + x * s, oy + y * s, max(1, s), max(1, s), lv) end
    return p
end
F.scaled = scaled

function C.rat(cv, f, v, ox)
    ox = ox or 0
    local step = f % 2
    local ty = 28 + wob(f, 3)
    cv:line(ox + 44, 38, ox + 52, 35, D, 2)
    cv:line(ox + 52, 35, ox + 61, ty, D, 1)
    cv:ellipse(ox + 33, 37, 14, 7, pat(G, D, "fur"))
    cv:ellipse(ox + 31, 33, 9, 2.5, pat(M, G, "fur"))
    cv:rect(ox + 22 + step * 2, 41, 3, 5, D)
    cv:rect(ox + 40 - step * 2, 41, 3, 5, D)
    cv:rect(ox + 20, 45, 5, 1, K)
    cv:rect(ox + 38, 45, 5, 1, K)
    cv:ellipse(ox + 18, 36, 8, 6, pat(G, D, "fur"))
    cv:poly({ ox + 12, 33, ox + 3, 38, ox + 12, 41 }, G)
    cv:circle(ox + 3, 38, 1, K)
    cv:circle(ox + 20, 29, 4, D)
    cv:circle(ox + 20, 29, 2, M)
    cv:circle(ox + 14, 34, 1.5, K)
    cv:pset(ox + 13, 33, W)
    if f == 1 or f == 3 then cv:rect(ox + 6, 40, 2, 2, W) end
    cv:line(ox + 7, 37, ox + 1, 34, M)
    cv:line(ox + 7, 39, ox + 1, 40, M)
end

function C.dog(cv, f)
    local step = f % 2
    local tail = wob(f, 3)
    cv:line(46, 28, 54, 20 + tail, D, 2)
    cv:ellipse(35, 31, 13, 6, pat(G, D, "fur"))
    for i = 0, 2 do cv:line(30 + i * 4, 27, 30 + i * 4, 35, 0.85) end
    cv:rect(25 + step * 2, 35, 3, 10, D)
    cv:rect(30 - step * 2, 35, 3, 10, G)
    cv:rect(41 + step * 2, 35, 3, 10, D)
    cv:rect(45 - step * 2, 35, 3, 10, G)
    cv:ellipse(18, 25, 7, 6, pat(G, D, "fur"))
    cv:poly({ 13, 23, 3, 26, 4, 30, 13, 30 }, G)
    cv:poly({ 16, 20, 18, 12, 22, 20 }, D)
    cv:poly({ 20, 20, 24, 13, 25, 21 }, D)
    cv:circle(3, 26, 1.3, K)
    cv:circle(15, 23, 1.4, K)
    cv:pset(14, 22, W)
    if f == 1 or f == 2 then
        cv:poly({ 4, 30, 13, 30, 12, 34, 5, 33 }, K)
        cv:rect(6, 30, 1, 2, W)
        cv:rect(10, 30, 1, 2, W)
        cv:rect(7, 33, 4, 1, 0.35)
    end
end

function C.bison(cv, f)
    local b = bob(f)
    cv:rect(46, 30, 2, 10, D)
    cv:ellipse(36, 30, 16, 10, pat(0.72, 0.85, "fur"))
    cv:poly({ 16, 26 + b, 24, 14, 34, 16, 34, 30, 16, 36 }, pat(0.85, 0.95, "fur"))
    cv:rect(24, 36, 4, 10, 0.85)
    cv:rect(30, 36, 4, 10, 0.75)
    cv:rect(42, 36, 4, 10, 0.85)
    cv:rect(47, 36, 4, 10, 0.75)
    cv:ellipse(14, 31 + b, 7, 7, pat(0.85, 0.95, "fur"))
    cv:poly({ 9, 36 + b, 18, 36 + b, 15, 42 + b, 11, 42 + b }, 0.9)
    cv:line(16, 25 + b, 20, 22 + b, W, 2)
    cv:line(9, 25 + b, 6, 21 + b, W, 2)
    cv:circle(11, 30 + b, 1.2, W)
    cv:pset(11, 30 + b, K)
    if f == 1 or f == 2 then
        cv:circle(3, 35 + b, 2, 0.05)
        cv:circle(1, 32 + b, 1.5, 0.05)
    end
end

function C.gator(cv, f, v)
    local big = v and v.big
    local jaw = (f == 1 or f == 2) and 4 or 1
    local tail = wob(f, 2)
    cv:poly({ 40, 30, 63, 33 + tail, 63, 35 + tail, 40, 38 }, pat(0.62, 0.78, "scales"))
    cv:ellipse(32, 34, 15, 5, pat(0.62, 0.78, "scales"))
    for x = 22, 46, 4 do cv:poly({ x, 29, x + 2, 26, x + 4, 29 }, 0.8) end
    cv:poly({ 18, 31, 2, 32, 2, 34, 18, 35 }, pat(0.62, 0.78, "scales"))
    cv:poly({ 18, 35, 2, 35 + jaw, 2, 37 + jaw, 18, 38 }, 0.55)
    for x = 4, 16, 3 do
        cv:pset(x, 34, W)
        if jaw > 2 then cv:pset(x + 1, 35 + jaw - 1, W) end
    end
    if jaw > 2 then cv:poly({ 3, 34, 17, 35, 3, 35 + jaw }, 0.85) end
    cv:circle(16, 29, 2, 0.7)
    cv:circle(16, 29, 1, W)
    cv:pset(16, 29, K)
    cv:rect(22, 37, 3, 6, 0.75)
    cv:rect(19, 42, 6, 2, 0.75)
    cv:rect(38, 37, 3, 6, 0.75)
    cv:rect(39, 42, 6, 2, 0.75)
    if big then
        cv:circle(16, 29, 2.5, W)
        cv:circle(16, 29, 1, K)
    end
end

function C.iguana(cv, f)
    local dew = (f == 1 or f == 2) and 3 or 0
    local tail = wob(f, 2)
    cv:line(40, 36, 50, 40, 0.6, 3)
    cv:line(50, 40, 58, 38 + tail, 0.6, 2)
    cv:line(58, 38 + tail, 62, 32 + tail, 0.6, 1)
    for t = 0, 3 do cv:rect(44 + t * 4, 37 + t, 2, 3, 0.85) end
    cv:ellipse(30, 34, 13, 6, pat(0.5, 0.65, "scales"))
    for x = 18, 40, 3 do cv:poly({ x, 29, x + 1, 24 - (x % 2), x + 2, 29 }, 0.78) end
    cv:ellipse(14, 29, 7, 5, pat(0.5, 0.65, "scales"))
    cv:poly({ 9, 31, 4, 31, 5, 28, 10, 27 }, 0.55)
    cv:poly({ 11, 33, 18, 33, 15, 37 + dew, 12, 36 + dew }, 0.3)
    cv:circle(12, 28, 1.6, W)
    cv:circle(12, 28, 0.8, K)
    cv:circle(17, 30, 1.5, 0.2)
    cv:rect(20, 38, 3, 6, 0.6)
    cv:rect(18, 43, 6, 2, 0.75)
    cv:rect(36, 38, 3, 6, 0.6)
    cv:rect(36, 43, 6, 2, 0.75)
end

function C.snake(cv, f)
    local lift = bob(f)
    local pts = {}
    for i = 0, 28 do
        local t = i / 28
        local x = 54 - t * 40
        local y = 42 - 6 * sin(t * pi * 2.2) - t * 8
        pts[#pts + 1] = { x, y }
    end
    for i, p in ipairs(pts) do
        local r = 4 - (i / #pts) * 1.2
        cv:circle(p[1], p[2], r, (i % 4 < 2) and pat(0.55, 0.7, "scales") or 0.82)
    end
    local hx, hy = 12, 20 + lift
    cv:line(14, 34, hx + 2, hy + 4, 0.65, 4)
    cv:ellipse(hx, hy, 6, 4, pat(0.55, 0.7, "scales"))
    cv:circle(hx - 2, hy - 1, 1.2, W)
    cv:pset(hx - 2, hy - 1, K)
    if f == 1 or f == 3 then
        cv:line(hx - 6, hy + 1, hx - 10, hy + 1, K)
        cv:pset(hx - 11, hy, K)
        cv:pset(hx - 11, hy + 2, K)
    end
end

function C.gar(cv, f)
    local b = bob(f)
    local tf = wob(f, 3)
    cv:poly({ 52, 26 + b, 63, 18 + b + tf, 63, 34 + b + tf }, 0.7)
    cv:ellipse(34, 26 + b, 20, 6, pat(0.55, 0.7, "scales"))
    cv:ellipse(36, 23 + b, 16, 2, 0.4)
    cv:poly({ 15, 23 + b, 0, 25 + b, 0, 27 + b, 15, 29 + b }, 0.7)
    for x = 2, 14, 3 do cv:pset(x, 25 + b, W) cv:pset(x + 1, 27 + b, W) end
    cv:poly({ 30, 20 + b, 36, 14 + b, 40, 20 + b }, 0.75)
    cv:poly({ 30, 31 + b, 34, 37 + b, 38, 31 + b }, 0.75)
    cv:circle(17, 24 + b, 1.8, W)
    cv:circle(17, 24 + b, 0.8, K)
    if f == 2 then cv:circle(8, 18, 1.5, 0.1) cv:circle(5, 14, 1, 0.1) end
end

function C.flamingo(cv, f)
    local nb = bob(f)
    local leg = (f >= 2) and 1 or 0
    cv:rect(36, 30, 1, 16, K)
    if leg == 1 then
        cv:line(40, 30, 44, 36, K)
        cv:line(44, 36, 40, 38, K)
    else
        cv:rect(40, 30, 1, 16, K)
    end
    cv:ellipse(38, 25, 10, 6, pat(0.42, 0.55, "fur"))
    cv:poly({ 46, 22, 56, 20, 54, 26 }, 0.5)
    cv:line(30, 24, 26, 14, 0.42, 3)
    cv:line(26, 14, 28, 6 + nb, 0.42, 3)
    cv:ellipse(26, 5 + nb, 3.5, 3, 0.42)
    cv:poly({ 23, 4 + nb, 17, 7 + nb, 18, 11 + nb, 22, 7 + nb }, 0.25)
    cv:poly({ 17, 7 + nb, 18, 11 + nb, 16, 11 + nb }, K)
    cv:pset(26, 4 + nb, K)
end

function C.pelican(cv, f)
    local pouch = (f == 1 or f == 2) and 3 or 0
    local wing = (f == 2) and -4 or 0
    cv:rect(30, 38, 2, 8, 0.6)
    cv:rect(36, 38, 2, 8, 0.6)
    cv:ellipse(34, 30, 11, 9, pat(0.18, 0.3, "fur"))
    cv:poly({ 38, 26 + wing, 58, 22 + wing * 2, 50, 34, 40, 34 }, pat(0.45, 0.62, "fur"))
    cv:line(28, 24, 24, 14, 0.2, 3)
    cv:ellipse(24, 11, 4, 3.5, 0.15)
    cv:poly({ 21, 10, 3, 12, 3, 14, 21, 14 }, 0.45)
    cv:poly({ 20, 14, 4, 14, 8, 17 + pouch, 18, 18 + pouch }, 0.3)
    cv:pset(23, 10, K)
end

function C.swan(cv, f)
    local wing = (f == 1 or f == 2) and 1 or 0
    local nb = bob(f)
    cv:ellipse(36, 34, 15, 7, 0.06)
    if wing == 1 then
        cv:poly({ 28, 30, 36, 14, 50, 20, 48, 32 }, pat(0.06, 0.15, "fur"))
    else
        cv:poly({ 30, 31, 46, 26, 52, 32, 40, 36 }, pat(0.06, 0.15, "fur"))
    end
    cv:line(24, 32, 20, 22, 0.06, 4)
    cv:line(20, 22, 22, 12 + nb, 0.06, 4)
    cv:ellipse(21, 10 + nb, 4, 3, 0.06)
    cv:poly({ 18, 9 + nb, 11, 12 + nb, 18, 13 + nb }, 0.4)
    cv:rect(18, 9 + nb, 2, 3, K)
    cv:pset(21, 9 + nb, K)
    if f == 1 or f == 2 then cv:line(11, 11 + nb, 7, 9 + nb, K) end
    for x = 18, 54, 6 do cv:rect(x + f, 42, 4, 1, 0.3) end
end

function C.chicken(cv, f, v, ox)
    ox = ox or 0
    local peck = (f == 2) and 1 or 0
    cv:rect(ox + 29, 38, 1, 7, 0.55)
    cv:rect(ox + 34, 38, 1, 7, 0.55)
    cv:ellipse(ox + 32, 32, 9, 7, pat(0.35, 0.5, "fur"))
    cv:poly({ ox + 39, 30, ox + 47, 20, ox + 46, 32 }, pat(0.75, 0.9, "fur"))
    local hx, hy = ox + 24 - peck * 2, 24 + peck * 6
    cv:circle(hx, hy, 4, 0.35)
    cv:poly({ hx - 2, hy - 4, hx, hy - 7, hx + 2, hy - 5, hx + 3, hy - 7, hx + 3, hy - 3 }, 0.85)
    cv:poly({ hx - 4, hy - 1, hx - 8, hy + 1, hx - 4, hy + 1 }, 0.5)
    cv:rect(hx - 3, hy + 2, 2, 3, 0.85)
    cv:pset(hx - 1, hy - 1, K)
end

function C.bat(cv, f, v, ox, oy)
    ox, oy = ox or 0, oy or 0
    local up = ({ -6, -2, 4, -2 })[f + 1]
    cv:poly({ ox + 16, oy + 14, ox + 2, oy + 10 + up, ox + 5, oy + 16 + up / 2, ox + 9, oy + 15, ox + 12, oy + 18 }, 0.75)
    cv:poly({ ox + 18, oy + 14, ox + 32, oy + 10 + up, ox + 29, oy + 16 + up / 2, ox + 25, oy + 15, ox + 22, oy + 18 }, 0.75)
    cv:line(ox + 16, oy + 14, ox + 3, oy + 11 + up, K)
    cv:line(ox + 18, oy + 14, ox + 31, oy + 11 + up, K)
    cv:ellipse(ox + 17, oy + 15, 3, 4, 0.9)
    cv:poly({ ox + 15, oy + 11, ox + 15, oy + 8, ox + 17, oy + 11 }, 0.9)
    cv:poly({ ox + 18, oy + 11, ox + 19, oy + 8, ox + 20, oy + 11 }, 0.9)
    cv:pset(ox + 16, oy + 13, W)
    cv:pset(ox + 18, oy + 13, W)
end

function C.mosquito(cv, f)
    local up = (f % 2 == 0) and -3 or 1
    -- wings (blur alternates up/down)
    cv:ellipse(15, 9 + up, 5, 2, pat(0.05, 0.25, "check"))
    cv:ellipse(22, 9 + up, 5, 2, pat(0.05, 0.25, "check"))
    -- legs
    for i = 0, 2 do
        cv:line(15 + i * 2, 17, 12 + i * 2 - 4, 24, 0.75)
        cv:line(17 + i * 2, 17, 20 + i * 3, 24, 0.75)
    end
    -- thorax, abdomen, head, proboscis
    cv:ellipse(17, 14, 3.5, 3, 0.82)
    cv:ellipse(25, 15, 6, 2.5, pat(0.6, 0.9, "vline"))
    cv:circle(12, 13, 2.5, 0.85)
    cv:circle(11, 12, 1, 0.3)
    cv:line(10, 15, 4, 21, K)
end

function C.crawler(cv, f)
    local m = (f % 2 == 0) and 0 or 2
    for i = 0, 3 do
        local lx = 24 + i * 6
        local d = ((i + f) % 2 == 0) and 2 or -2
        cv:line(lx, 34, lx - 5 + d, 44, 0.8)
        cv:line(lx - 5 + d, 44, lx - 7 + d, 46, 0.8)
        cv:line(lx + 2, 34, lx + 7 - d, 44, 0.8)
    end
    for i = 0, 3 do
        cv:ellipse(30 + i * 6, 31, 6, 6 - i * 0.6, pat(0.62, 0.8, "hline"))
        cv:line(26 + i * 6, 26, 26 + i * 6, 36, 0.9)
    end
    cv:ellipse(18, 32, 7, 6, 0.72)
    cv:line(13, 34, 6 - m, 38, K, 2)
    cv:line(13, 30, 6 - m, 26, K, 2)
    cv:line(16, 27, 10, 18 + bob(f), 0.8)
    cv:line(19, 27, 18, 17 - bob(f), 0.8)
    cv:circle(14, 30, 1.3, W)
    cv:circle(18, 29, 1.3, W)
end

function C.drone(cv, f, v)
    local b = bob(f)
    local light = (f % 2 == 0) and W or 0.7
    cv:line(18, 16 + b, 46, 16 + b, 0.8, 2)
    for _, x in ipairs({ 14, 50 }) do
        cv:rect(x - 1, 14 + b, 3, 4, K)
        if f % 2 == 0 then
            cv:rect(x - 8, 12 + b, 17, 1, 0.55)
        else
            cv:rect(x - 5, 12 + b, 4, 1, 0.55)
            cv:rect(x + 2, 12 + b, 4, 1, 0.55)
        end
    end
    cv:ellipse(32, 24 + b, 13, 8, pat(0.55, 0.65, "hline"))
    cv:rect(20, 22 + b, 24, 2, 0.8)
    cv:circle(32, 25 + b, 5, K)
    cv:circle(32, 25 + b, 3, (f == 1 or f == 2) and 0.2 or 0.45)
    cv:circle(31, 24 + b, 1, W)
    cv:line(32, 16 + b, 32, 10 + b, K)
    cv:circle(32, 9 + b, 1.2, light)
    cv:rect(30, 32 + b, 4, 3, K)
    if f == 3 then
        cv:poly({ 32, 35 + b, 28, 42 + b, 32, 39 + b, 36, 42 + b }, W)
    end
end

function C.robot(cv, f)
    local jaw = (f == 1 or f == 2) and 2 or 0
    local arm = wob(f, 2)
    cv:rect(25, 32, 5, 13, 0.7)
    cv:rect(34, 32, 5, 13, 0.7)
    cv:rect(27, 36, 2, 6, pat(0.3, 0.5, "hline"))
    cv:rect(24, 44, 7, 2, K)
    cv:rect(33, 44, 7, 2, K)
    cv:rect(22, 17, 20, 16, pat(0.62, 0.72, "fur"))
    cv:rect(28, 22, 8, 8, pat(0.3, 0.5, "hline"))
    cv:circle(32, 26, 2, 0.15)
    cv:line(22, 19, 14, 28 + arm, 0.65, 4)
    cv:line(42, 19, 50, 12 - arm, 0.65, 4)
    cv:rect(47, 7 - arm, 6, 5, 0.85)
    cv:rect(13, 28 + arm, 4, 4, 0.85)
    cv:ellipse(32, 9, 10, 8, pat(0.62, 0.72, "fur"))
    cv:circle(23, 2, 3.5, 0.65)
    cv:circle(41, 2, 3.5, 0.65)
    cv:circle(28, 7, 3, W)
    cv:circle(36, 7, 3, W)
    local eye = (f == 3) and 0.9 or 0.0
    cv:circle(28, 7, 1.3, eye == 0 and K or 0.3)
    cv:circle(36, 7, 1.3, eye == 0 and K or 0.3)
    cv:rect(27, 13, 10, 2 + jaw, K)
    for x = 28, 36, 2 do cv:pset(x, 13, W) end
end

-- animatronic in the style of the 1928 "Steamboat Willie" cartoon: rubber-hose
-- limbs, solid black eyes, small boat hat, two-button shorts, no gloves.
function C.steamboat(cv, f)
    local b = (f == 1 or f == 2) and 1 or 0
    local tap = (f % 2 == 0) and 0 or 2
    -- thin tail
    cv:line(38, 36, 47, 40, K) cv:line(47, 40, 52, 36 - b, K) cv:line(52, 36 - b, 55, 38, K)
    -- ship's wheel, turning
    local wx, wy = 11, 33
    cv:circle(wx, wy, 8.5, 0.55)
    cv:circle(wx, wy, 6, 0.12)
    for k = 0, 3 do
        local a = k * pi / 4 + f * pi / 16
        cv:line(wx - 10.5 * cos(a), wy - 10.5 * sin(a), wx + 10.5 * cos(a), wy + 10.5 * sin(a), 0.7)
    end
    cv:circle(wx, wy, 2, K)
    cv:rect(9, 43, 5, 5, 0.6)
    -- legs with steel joints, big shoes
    cv:rect(28, 38, 2, 6, K) cv:rect(35, 38, 2, 6, K)
    cv:rect(27, 40, 4, 1, 0.5) cv:rect(34, 40, 4, 1, 0.5)
    cv:ellipse(26, 45, 5.5, 2.5, 0.3)
    cv:ellipse(39, 45 - tap / 2, 5.5, 2.5, 0.3)
    -- body and shorts
    cv:ellipse(32.5, 29, 6, 6, K)
    cv:poly({ 26, 31, 39, 31, 40, 39, 33, 38, 25, 39 }, 0.18)
    cv:circle(30, 34, 1.2, K) cv:circle(35, 34, 1.2, K)
    -- open chest hatch with a spring
    cv:rect(30, 25, 5, 4, 0.35) cv:line(30, 28, 34, 25, W)
    -- arms: one on the wheel, one swinging a wrench-sized fist
    cv:line(27, 26, 20, 30, K, 2) cv:circle(18, 30, 2.3, K)
    local ay = ({ 24, 18, 26, 20 })[f + 1]
    cv:line(38, 26, 46, 28, K, 2) cv:line(46, 28, 51, ay, K, 2)
    cv:circle(46, 28, 1.6, 0.5)
    cv:circle(52, ay - 1, 3, K)
    for k = -1, 1 do cv:line(52, ay - 1, 52 + k * 3, ay - 6, K) end
    -- ears, one with a riveted patch
    cv:circle(21, 8 + b, 6.5, K) cv:circle(43, 7 + b, 6.5, K)
    cv:rect(42, 4 + b, 4, 4, 0.5) cv:pset(42, 4 + b, W) cv:pset(45, 7 + b, W)
    -- head: black skull, white face, long snout
    cv:circle(32, 14 + b, 9, K)
    cv:ellipse(29, 14 + b, 4.3, 5.5, W) cv:ellipse(35, 14 + b, 4.3, 5.5, W)
    cv:ellipse(32, 18.5 + b, 8.5, 4.5, W)
    -- tall solid black eyes (blink on the last frame)
    if f == 3 then
        cv:rect(28, 13 + b, 3, 1, K) cv:rect(34, 13 + b, 3, 1, K)
    else
        cv:ellipse(29.5, 12 + b, 1.4, 3, K) cv:ellipse(35.5, 12 + b, 1.4, 3, K)
    end
    cv:ellipse(32.5, 16 + b, 2.4, 1.4, K)
    -- grin with a hinged steel jaw
    cv:line(25, 17 + b, 28, 20 + b, K) cv:line(28, 20 + b, 36, 20 + b, K) cv:line(36, 20 + b, 39, 17 + b, K)
    if b == 1 then
        cv:rect(28, 19 + b, 9, 3, K)
        for x = 29, 35, 2 do cv:pset(x, 20 + b, W) end
    end
    cv:pset(24, 20 + b, 0.5) cv:pset(41, 20 + b, 0.5)
    -- little boat hat
    cv:rect(28, 1 + b, 9, 4, 0.25)
    cv:rect(27, 4 + b, 11, 2, 0.55)
    -- whistled notes
    if f % 2 == 0 then
        cv:line(58, 6, 58, 12, K) cv:circle(57, 12, 1.5, K) cv:line(58, 6, 61, 7, K)
    end
end

-- giant factory robot: white shell, black joints, blank visor, jamming antenna.
-- Drawn larger than the frame so it towers over the team.
function C.mecha(cv, f)
    local arm = wob(f, 1)
    local charge = f == 2
    -- jamming antenna on its back
    cv:line(19, 14, 13, 2, K)
    for k = 0, 2 do cv:line(11 + k, 3 + k * 3, 17 + k, 2 + k * 3, K) end
    cv:circle(13, 2, 1.5, f % 2 == 0 and W or 0.6)
    -- legs
    for _, x in ipairs({ 22, 34 }) do
        cv:rect(x, 34, 8, 14, 0.08)
        cv:rect(x + 5, 34, 3, 14, 0.3)
        cv:rect(x - 1, 39, 10, 3, K)
    end
    cv:rect(24, 31, 16, 4, K)
    -- torso: broad shoulders, narrow waist, a T on the chest
    cv:poly({ 17, 13, 47, 13, 42, 32, 22, 32 }, 0.05)
    cv:poly({ 39, 13, 47, 13, 42, 32, 36, 32 }, 0.28)
    cv:line(19, 21, 45, 21, 0.55)
    cv:rect(28, 16, 8, 2, K)
    cv:rect(31, 17, 2, 7, K)
    for y = 26, 30, 2 do cv:rect(27, y, 10, 1, 0.6) end
    -- left arm hangs with an open claw
    cv:circle(15, 16, 5, 0.12)
    cv:rect(11, 20, 6, 9, 0.8)
    cv:rect(9, 28 + arm, 9, 9, 0.08)
    for k = 0, 2 do cv:rect(9 + k * 3, 37 + arm, 2, 4, K) end
    -- right arm aims a cannon at the viewer's right
    cv:circle(49, 16, 5, 0.12)
    cv:line(50, 19, 52, 25 + arm, 0.8, 5)
    cv:rect(46, 23 + arm, 13, 7, 0.1)
    cv:rect(46, 28 + arm, 13, 2, 0.4)
    cv:rect(58, 24 + arm, 3, 5, K)
    if charge then cv:poly({ 61, 26 + arm, 64, 21, 63, 26 + arm, 64, 32, 61, 28 + arm }, W) end
    -- head: smooth white helmet with a blank black visor
    cv:rect(29, 10, 6, 4, K)
    cv:ellipse(32, 6, 7, 6.5, 0.05)
    cv:ellipse(32, 6, 5, 5, K)
    local scan = ({ -3, -1, 1, 3 })[f + 1]
    cv:rect(31 + scan, 5, 2, 2, W)
end

-- people ---------------------------------------------------------------
local PEOPLE = {
    scavs      = { hat = "bandana", weapon = "pipe", shirt = 0.45, pants = 0.65 },
    human      = { hat = "bandana", weapon = "pipe", shirt = 0.45, pants = 0.65 },
    looters    = { mascot = true, weapon = "bat", shirt = 0.2, pants = 0.55 },
    raiders    = { hat = "mohawk", goggles = true, weapon = "pistol", shirt = 0.7, pants = 0.6 },
    gunrunners = { hat = "cap", weapon = "rifle", bandolier = true, shirt = 0.55, pants = 0.75 },
    chief      = { hat = "mohawk", weapon = "rifle", pads = true, shirt = 0.8, pants = 0.65 },
    smugglers  = { hat = "cap", shades = true, weapon = "pistol", shirt = pat(0.15, 0.6, "dots"), pants = 0.5 },
    pirates    = { hat = "tricorn", beard = true, weapon = "cutlass", shirt = pat(0.1, 0.75, "hline"), pants = 0.7 },
    pirateking = { hat = "bigtricorn", beard = true, patch = true, coat = true, weapon = "pistol", shirt = 0.15, pants = 0.75 },
    captain    = { hat = "captain", coat = true, weapon = "pistol", shirt = 0.06, pants = 0.06, coatlv = 0.1 },
    guards     = { shades = true, suit = true, weapon = "pistol", shirt = 0.85, pants = 0.85 },
    drumpf     = { hat = "swoop", suit = true, longtie = true, weapon = "golfclub", shirt = 0.78, pants = 0.78 },
    cultists   = { hood = true, weapon = "staff", shirt = 0.72, pants = 0.72 },
    zombies    = { zombie = true, shirt = pat(0.3, 0.5, "noise"), pants = 0.55 },
    cannibals  = { cannibal = true, weapon = "cleaver", hat = "wild", shirt = pat(0.55, 0.7, "noise"), pants = 0.62 },
}
F.people = PEOPLE

function C.person(cv, f, v)
    v = v or PEOPLE.human
    local b = bob(f)
    local sway = v.zombie and wob(f, 1) or 0
    local crouch = v.cannibal and 3 or 0
    local skin = v.zombie and pat(0.42, 0.55, "noise") or SKIN
    -- legs
    local lstep = v.zombie and wob(f, 1) or 0
    cv:rect(26 + lstep, 31 + crouch, 5, 13 - crouch, v.pants)
    cv:rect(33, 31 + crouch, 5, 13 - crouch, v.pants)
    cv:rect(25 + lstep, 43, 7, 3, K)
    cv:rect(33, 43, 7, 3, K)
    -- robe / coat
    local top = 17 + crouch + b
    if v.hood then
        cv:poly({ 24 + sway, top, 40 + sway, top, 44, 45, 20, 45 }, pat(0.72, 0.82, "vline"))
        cv:line(32 + sway, top + 2, 32, 44, 0.9)
    else
        cv:poly({ 24 + sway, top, 40 + sway, top, 38, 32 + crouch, 26, 32 + crouch }, v.shirt)
        if v.coat then
            cv:poly({ 22 + sway, top, 27 + sway, top, 27, 41, 21, 41 }, v.coatlv or 0.85)
            cv:poly({ 37 + sway, top, 42 + sway, top, 43, 41, 37, 41 }, v.coatlv or 0.85)
            for y = top + 3, 30, 4 do cv:pset(28 + sway, y, 0.4) cv:pset(36 + sway, y, 0.4) end
        end
        if v.suit then
            -- white shirt front and a tie (a very long one, if need be)
            cv:poly({ 29 + sway, top, 35 + sway, top, 32 + sway, top + 9 }, W)
        end
        cv:rect(26, 31 + crouch, 12, 2, K)
        cv:rect(31, 31 + crouch, 2, 2, 0.3)
        if v.suit then
            cv:rect(31 + sway, top, 2, v.longtie and 18 or 8, v.longtie and 0.4 or K)
            if v.longtie then cv:poly({ 30 + sway, top + 16, 34 + sway, top + 16, 32 + sway, top + 21 }, 0.4) end
        end
        if v.bandolier then
            cv:line(24 + sway, top, 38, 31, 0.85, 2)
            for t = 0, 4 do cv:pset(26 + t * 3 + sway, top + 2 + t * 3, W) end
        end
        if v.zombie then
            cv:poly({ 30 + sway, 24 + b, 34 + sway, 25 + b, 31 + sway, 29 + b }, 0.85)
            cv:rect(26 + sway, 29 + b, 4, 2, 0.25)
        end
    end
    if v.pads then
        cv:ellipse(23 + sway, top + 1, 4, 3, 0.8)
        cv:ellipse(41 + sway, top + 1, 4, 3, 0.8)
        cv:poly({ 21 + sway, top - 1, 22 + sway, top - 5, 24 + sway, top - 1 }, W)
        cv:poly({ 40 + sway, top - 1, 42 + sway, top - 5, 43 + sway, top - 1 }, W)
    end
    -- arms and weapon
    local sx, sy = 25 + sway, top + 2
    local rx, ry = 39 + sway, top + 2
    local w = v.weapon
    if v.zombie then
        local a = wob(f, 2)
        cv:line(sx, sy, sx + 22, sy + 2 + a, skin, 3)
        cv:line(rx, ry, rx + 16, ry + 1 - a, skin, 3)
        for k = 0, 2 do
            cv:pset(sx + 23, sy + 1 + a + k, 0.6)
            cv:pset(rx + 17, ry + k - a, 0.6)
        end
    else
        cv:line(sx, sy, sx - 3, sy + 12, v.coat and (v.coatlv or 0.85) or v.shirt, 3)
        cv:circle(sx - 3, sy + 13, 1.5, skin)
        if w == "pistol" then
            local aim = ({ 0, -1, 0, 1 })[f + 1]
            cv:line(rx, ry, rx + 10, ry + 3 + aim, v.coat and (v.coatlv or 0.85) or v.shirt, 3)
            cv:circle(rx + 11, ry + 3 + aim, 1.5, skin)
            cv:rect(rx + 11, ry + 1 + aim, 6, 2, K)
            cv:rect(rx + 11, ry + 3 + aim, 2, 3, K)
            if f == 2 then
                cv:poly({ rx + 18, ry + 2 + aim, rx + 24, ry - 1 + aim, rx + 21, ry + 2 + aim, rx + 25, ry + 4 + aim, rx + 19, ry + 3 + aim }, W)
            end
        elseif w == "rifle" then
            local k = (f == 2) and -1 or 0
            cv:line(sx, sy + 2, 44 + sway, top + 6 + k, v.shirt, 3)
            cv:line(rx, ry, 46 + sway, top + 5 + k, v.shirt, 3)
            cv:line(18 + sway, top + 12, 58 + sway, top + 2 + k, K, 2)
            cv:rect(18 + sway, top + 10, 5, 4, 0.75)
            if f == 2 then
                cv:poly({ 59 + sway, top + 1, 63, top - 3, 61 + sway, top + 2, 63, top + 4 }, W)
            end
        elseif w == "cutlass" then
            local ang = ({ -1.2, -0.6, 0.3, -0.6 })[f + 1]
            local hx, hy = rx + 6, ry - 6 + (f == 2 and 10 or 0)
            cv:line(rx, ry, hx, hy, v.shirt, 3)
            cv:circle(hx, hy, 1.5, skin)
            cv:line(hx, hy, hx + 12 * cos(ang), hy + 12 * sin(ang), 0.15, 2)
            cv:rect(hx - 2, hy - 1, 4, 2, 0.85)
        elseif w == "cleaver" then
            local up = (f == 2) and 8 or (f == 1 and -2 or 0)
            local hx, hy = rx + 4, ry - 10 + up
            cv:line(rx, ry, hx, hy, v.shirt, 3)
            cv:circle(hx, hy, 1.5, skin)
            cv:rect(hx - 1, hy - 8, 2, 7, 0.8)
            cv:rect(hx + 1, hy - 9, 6, 5, 0.25)
        elseif w == "staff" then
            local glow = (f % 2 == 0) and W or 0.35
            cv:line(rx, ry, 45 + sway, top + 6, 0.72, 3)
            cv:line(46 + sway, top - 10, 46 + sway, 46, 0.8, 2)
            cv:circle(46 + sway, top - 12, 3, glow)
            if f % 2 == 0 then
                cv:line(46 + sway, top - 17, 46 + sway, top - 19, 0.2)
                cv:line(41 + sway, top - 12, 39 + sway, top - 12, 0.2)
                cv:line(51 + sway, top - 12, 53 + sway, top - 12, 0.2)
            end
        elseif w == "golfclub" then
            local hx, hy = rx + 5, ry + 1
            cv:line(rx, ry, hx, hy, v.shirt, 3)
            cv:circle(hx, hy, 1.5, skin)
            if f == 2 then
                cv:line(hx, hy, hx + 13, hy + 9, 0.3, 1.5)
                cv:rect(hx + 12, hy + 8, 5, 3, 0.15)
                cv:circle(hx + 18, hy + 3, 1.3, W)
            else
                cv:line(hx, hy, hx + 7, hy - 15, 0.3, 1.5)
                cv:rect(hx + 6, hy - 17, 5, 3, 0.15)
            end
        elseif w == "bat" then
            local sw = (f == 2) and 1 or 0
            cv:line(rx, ry, rx + 5, ry - 3 + sw * 6, v.shirt, 3)
            cv:circle(rx + 5, ry - 3 + sw * 6, 1.5, skin)
            if sw == 1 then cv:line(rx + 5, ry + 3, rx + 18, ry + 1, 0.5, 3)
            else cv:line(rx + 5, ry - 3, rx + 9, ry - 16, 0.5, 3) end
        else -- pipe
            local up = (f == 2) and -6 or 0
            cv:line(rx, ry, rx + 4, ry + 10 + up, v.shirt, 3)
            cv:circle(rx + 4, ry + 11 + up, 1.5, skin)
            cv:line(rx + 4, ry + 11 + up, rx + 12, ry + up - 2, 0.55, 2)
        end
    end
    -- head
    local hx, hy = 32 + sway + (v.zombie and wob(f, 1) or 0), 9 + crouch + b
    cv:rect(30 + sway, hy + 4, 4, 4, skin)
    if v.mascot then
        local look = ({ -1, 0, 1, 0 })[f + 1]
        cv:ellipse(hx, hy - 1, 10, 9, 0.08)
        cv:circle(hx - 9, hy - 9, 3.5, 0.08)
        cv:circle(hx + 9, hy - 9, 3.5, 0.08)
        cv:circle(hx - 4, hy - 3, 3.5, W)
        cv:circle(hx + 4, hy - 3, 3.5, W)
        cv:circle(hx - 4 + look, hy - 3, 1.5, K)
        cv:circle(hx + 4 + look, hy - 3, 1.5, K)
        cv:poly({ hx - 5, hy + 3, hx + 5, hy + 3, hx, hy + 7 }, 0.8)
        cv:rect(hx - 4, hy + 3, 8, 1, W)
        return
    end
    cv:ellipse(hx, hy, 4.5, 5.5, skin)
    if v.zombie then
        cv:circle(hx - 2, hy - 1, 1.3, W)
        cv:circle(hx + 2, hy - 1, 1.3, W)
        cv:pset(hx - 2, hy - 1, K)
        cv:pset(hx + 2, hy, K)
        cv:rect(hx - 2, hy + 2, 4, 2 + ((f == 1 or f == 2) and 1 or 0), K)
        cv:pset(hx - 1, hy + 2, W)
        cv:rect(hx - 4, hy - 6, 3, 2, 0.75)
        cv:rect(hx + 1, hy - 6, 3, 1, 0.75)
    else
        cv:pset(hx - 2, hy - 1, K)
        cv:pset(hx + 2, hy - 1, K)
        if f == 3 and not v.shades then
            cv:rect(hx - 3, hy - 1, 2, 1, skin)
            cv:rect(hx + 1, hy - 1, 2, 1, skin)
            cv:rect(hx - 3, hy - 1, 2, 1, 0.6)
            cv:rect(hx + 1, hy - 1, 2, 1, 0.6)
        end
        if v.cannibal then
            cv:rect(hx - 2, hy + 2, 5, 2, K)
            cv:pset(hx - 1, hy + 2, W) cv:pset(hx + 1, hy + 2, W) cv:pset(hx, hy + 3, W)
        else
            cv:rect(hx - 1, hy + 2, 3, 1, 0.75)
        end
    end
    if v.shades then cv:rect(hx - 4, hy - 2, 9, 2, K) cv:pset(hx - 3, hy - 2, 0.4) end
    if v.goggles then
        cv:circle(hx - 2, hy - 1, 1.8, 0.45) cv:circle(hx + 2, hy - 1, 1.8, 0.45)
        cv:pset(hx - 2, hy - 1, W) cv:pset(hx + 2, hy - 1, W)
    end
    if v.patch then cv:rect(hx + 1, hy - 2, 3, 2, K) cv:line(hx - 4, hy - 4, hx + 4, hy - 1, K) end
    if v.beard then cv:poly({ hx - 4, hy + 1, hx + 4, hy + 1, hx + 2, hy + 7, hx - 2, hy + 7 }, 0.75) cv:rect(hx - 1, hy + 2, 3, 1, 0.3) end
    local hat = v.hat
    if hat == "bandana" then
        cv:poly({ hx - 5, hy - 3, hx + 5, hy - 3, hx + 4, hy - 6, hx - 4, hy - 6 }, 0.55)
        cv:rect(hx - 5, hy + 1, 10, 3, 0.55)
    elseif hat == "mohawk" then
        for k = -1, 1 do cv:poly({ hx + k * 2 - 1, hy - 5, hx + k * 2, hy - 11 + math.abs(k) * 2, hx + k * 2 + 1, hy - 5 }, K) end
    elseif hat == "cap" then
        cv:ellipse(hx, hy - 4, 5, 2.5, 0.65)
        cv:rect(hx - 8, hy - 3, 6, 1, 0.8)
    elseif hat == "swoop" then
        cv:ellipse(hx, hy - 5, 6, 2.8, 0.14)
        cv:poly({ hx - 6, hy - 6, hx - 5, hy - 9, hx + 4, hy - 9, hx + 9, hy - 5, hx + 4, hy - 4 }, 0.14)
        cv:line(hx - 4, hy - 7, hx + 6, hy - 6, 0.4)
        cv:rect(hx - 6, hy - 5, 2, 4, 0.2)
    elseif hat == "tricorn" or hat == "bigtricorn" then
        local s = hat == "bigtricorn" and 2 or 0
        cv:poly({ hx - 8 - s, hy - 4, hx + 8 + s, hy - 4, hx + 4, hy - 9 - s, hx - 4, hy - 9 - s }, 0.9)
        cv:rect(hx - 2, hy - 7 - s, 4, 2, W)
        if s > 0 then cv:line(hx + 4, hy - 10, hx + 12, hy - 15 + wob(f, 1), 0.05, 2) end
    elseif hat == "captain" then
        cv:rect(hx - 5, hy - 8, 10, 4, 0.06)
        cv:rect(hx - 6, hy - 4, 12, 1, K)
        cv:rect(hx - 1, hy - 7, 2, 2, 0.5)
    elseif hat == "wild" then
        for k = -3, 3 do cv:line(hx + k, hy - 4, hx + k * 2, hy - 9 - (k % 2) * 2, 0.85) end
    end
    if v.hood then
        cv:poly({ hx - 6, hy + 4, hx - 5, hy - 5, hx, hy - 9, hx + 5, hy - 5, hx + 6, hy + 4 }, 0.8)
        cv:ellipse(hx, hy + 1, 3.5, 4, K)
        if f ~= 3 then cv:pset(hx - 1, hy, W) cv:pset(hx + 2, hy, W) end
    end
end

-- which drawer + options each foe uses
local SPRITE_DRAW = {
    rat = function(cv, f) C.rat(cv, f) end,
    dog = C.dog, bison = C.bison, gator = C.gator, iguana = C.iguana, snake = C.snake,
    gar = C.gar, flamingo = C.flamingo, pelican = C.pelican, swan = C.swan,
    crawler = C.crawler, drone = C.drone, robot = C.robot, mecha = C.mecha, steamboat = C.steamboat,
    chicken = function(cv, f)
        C.chicken(scaled(cv, 0.7, -6, 13), (f + 2) % 4)
        C.chicken(scaled(cv, 1.2, 2, -9), f)
    end,
    bat = function(cv, f)
        C.bat(cv, f, nil, 2, 6)
        C.bat(cv, (f + 1) % 4, nil, 28, 2)
        C.bat(cv, (f + 2) % 4, nil, 16, 20)
    end,
    mosquito = function(cv, f)
        C.mosquito(scaled(cv, 0.9, 34, 0), (f + 1) % 4)
        C.mosquito(scaled(cv, 1.4, 0, 6), f)
    end,
}

function F.drawCreature(cv, enemy_id, sprite, f)
    if PEOPLE[enemy_id] then
        C.person(scaled(cv, 1.32, -13, -2), f, PEOPLE[enemy_id])
    elseif sprite == "human" or sprite == "gunman" or sprite == "pirate" or sprite == "cultist"
        or sprite == "zombie" or sprite == "cannibal" then
        local map = { human = "human", gunman = "raiders", pirate = "pirates", cultist = "cultists",
                      zombie = "zombies", cannibal = "cannibals" }
        C.person(scaled(cv, 1.32, -13, -2), f, PEOPLE[map[sprite]])
    elseif enemy_id == "mother" then
        C.gator(scaled(cv, 1.35, -10, -16), f, { big = true })
    elseif enemy_id == "rats" then
        C.rat(cv, f)
    else
        local fn = SPRITE_DRAW[sprite]
        if fn then fn(cv, f) else C.person(scaled(cv, 1.32, -13, -2), f, PEOPLE.human) end
    end
end

-- full portrait (backdrop + inked creature), cached
local cache, cache_n = {}, 0
function F.portrait(enemy_id, sprite, backdrop, f, tick, cw)
    cw = math.max(F.W, cw or F.W)
    local key = enemy_id .. "|" .. backdrop .. "|" .. f .. "|" .. (tick or 0) % 64 .. "|" .. cw
    local cv = cache[key]
    if cv then return cv end
    if cache_n > 80 then cache, cache_n = {}, 0 end
    cv = PX.new(cw, F.H, 0)
    F.backdrop(cv, backdrop, tick or 0)
    local ox = floor((cw - F.W) / 2)
    local cr = PX.new(F.W, F.H, false)
    F.drawCreature(cr, enemy_id, sprite, f)
    -- shadow under the creature
    local minx, maxx, maxy = F.W, -1, -1
    for y = 0, F.H - 1 do
        for x = 0, F.W - 1 do
            if cr.d[y * F.W + x + 1] ~= false then
                if x < minx then minx = x end
                if x > maxx then maxx = x end
                if y > maxy then maxy = y end
            end
        end
    end
    if maxx >= 0 and maxy > 36 and maxy < F.H - 2 and backdrop ~= "water" then
        cv:ellipse(ox + (minx + maxx) / 2, min(F.H - 2, maxy + 1), (maxx - minx) / 2 + 2, 2, pat(0.62, 0.78, "check"))
    end
    -- ink outline
    local d, w, h = cr.d, F.W, F.H
    cr:outline(function(x, y)
        return x >= 0 and y >= 0 and x < w and y < h and d[y * w + x + 1] ~= false
    end, K)
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local v = d[y * w + x + 1]
            if v ~= false then cv.d[y * cw + x + ox + 1] = v end
        end
    end
    cache[key] = cv
    cache_n = cache_n + 1
    return cv
end

return F
