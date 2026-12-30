-- Florida Rangers: the title poster.
-- The four rangers stand side by side in front of a ruined skyline, palm
-- trees and a gator swamp under a low sun, with the game's name above them
-- in tall, weathered metal letters. Shapes are drawn at twice the screen
-- size and averaged down (like the Team portraits); the lettering comes from
-- a real font, rendered by the gfx layer as a coverage mask, then outlined,
-- shaded like worn metal and scuffed.

local PX = require("frgame_px")
local T = require("frgame_team")

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local sqrt, sin, cos, pi, abs = math.sqrt, math.sin, math.cos, math.pi, math.abs

local TI = {}
local cache = {}

------------------------------------------------------------------------
-- small helpers
------------------------------------------------------------------------
-- deterministic random numbers, so the poster is the same every time
local function rng(seed)
    local st = seed
    return function(a, b)
        st = (st * 1103515245 + 12345) % 2147483648
        local r = st / 2147483648
        if a then return a + (b - a) * r end
        return r
    end
end

local function hash(x, y)
    local v = sin(x * 12.9898 + y * 78.233) * 43758.5453
    return v - floor(v)
end

-- smooth value noise, cell = feature size in pixels
local function vnoise(x, y, cell, seed)
    local gx, gy = x / cell, y / cell
    local x0, y0 = floor(gx), floor(gy)
    local fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    local a, b = hash(x0 + seed, y0), hash(x0 + 1 + seed, y0)
    local c, d = hash(x0 + seed, y0 + 1), hash(x0 + 1 + seed, y0 + 1)
    local top = a + (b - a) * fx
    return top + (c + (d - c) * fx - top) * fy
end

-- painter seen through a point mapping (used for mirrored, scaled gators)
local function mapped(S, fx, fy, sc)
    local M = {}
    function M.P(pts, lv)
        local q = {}
        for i = 1, #pts, 2 do q[i], q[i + 1] = fx(pts[i]), fy(pts[i + 1]) end
        S.P(q, lv)
    end
    function M.E(cx, cy, rx, ry, lv) S.E(fx(cx), fy(cy), rx * sc, ry * sc, lv) end
    function M.R(x, y, w, h, lv) M.P({ x, y, x + w, y, x + w, y + h, x, y + h }, lv) end
    return M
end

------------------------------------------------------------------------
-- scenery (poster units: the poster is 100 units wide)
------------------------------------------------------------------------
local function sky(cv, S, k, yh)
    local hy = yh * k
    for y = 0, cv.h - 1 do
        local t = min(1, y / hy)
        cv:span(0, cv.w, y, 0.74 - 0.52 * t ^ 0.85)
    end
    -- low sun with two halos, sitting on the skyline behind the team
    local sy = yh - 6
    S.E(50, sy, 33, 33, 0.3)
    S.E(50, sy, 27, 27, 0.15)
    S.E(50, sy, 21, 21, 0.04)
    S.E(50, sy, 16.5, 16.5, 0.0)
    -- long smoky cloud streaks, one crossing the sun
    S.P({ -5, sy - 10.5, 30, sy - 12, 62, sy - 11.2, 104, sy - 12.5, 104, sy - 11, 70, sy - 9.8, 35, sy - 10.2, -5, sy - 9.4 }, 0.5)
    S.P({ 8, sy - 3.8, 40, sy - 4.6, 75, sy - 4, 98, sy - 5, 92, sy - 3.4, 60, sy - 3, 25, sy - 3.1 }, 0.36)
    S.P({ -5, sy - 22, 20, sy - 23.5, 48, sy - 22.6, 46, sy - 21.6, 18, sy - 21.2 }, 0.62)
    S.P({ 60, sy - 25, 85, sy - 26.6, 104, sy - 25.4, 104, sy - 24.2, 82, sy - 24.4 }, 0.62)
    -- circling vultures
    for _, b in ipairs({ { 22, sy - 16, 1.4 }, { 30, sy - 19, 1.0 }, { 76, sy - 17, 1.2 } }) do
        local x, y, s = b[1], b[2], b[3]
        S.P({ x - 3 * s, y - 0.6 * s, x - 1.4 * s, y - 1.5 * s, x, y, x + 1.4 * s, y - 1.5 * s, x + 3 * s, y - 0.6 * s,
              x + 1.5 * s, y - 0.7 * s, x, y + 0.6 * s, x - 1.5 * s, y - 0.7 * s }, 0.85)
    end
end

-- ruined high-rises along the horizon, a broken overpass and a radio mast
local function skyline(S, yh)
    local r = rng(1988)
    local x = -2
    while x < 102 do
        local w = r(3.5, 8.5)
        local h = r(4, 19)
        local mid = x + w / 2
        if mid > 38 and mid < 62 then h = h * 0.55 end   -- keep the sun clear
        local top = yh - h
        local pts = { x, yh + 1, x, top + r(0, 2) }
        for i = 1, 3 do
            pts[#pts + 1] = x + w * i / 4
            pts[#pts + 1] = top + r(-1.2, 2.6)
        end
        pts[#pts + 1] = x + w
        pts[#pts + 1] = top + r(0, 3)
        pts[#pts + 1] = x + w
        pts[#pts + 1] = yh + 1
        S.P(pts, 0.44)
        -- empty windows show the sky through the shells
        for wy = top + 2.8, yh - 2, 2.5 do
            for wx = x + 0.9, x + w - 1.7, 1.8 do
                if r() < 0.5 then S.R(wx, wy, 0.85, 1.25, 0.3) end
            end
        end
        x = x + w + r(0.3, 2.2)
    end
    -- broken highway overpass on the left
    S.P({ -2, yh - 6.5, 21, yh - 6.5, 22.5, yh - 5.2, 20.5, yh - 4.6, 23, yh - 3.4, -2, yh - 4.4 }, 0.5)
    for _, px in ipairs({ 3, 12 }) do S.R(px, yh - 4.6, 1.6, 5.6, 0.5) end
    -- leaning radio mast on the right
    local bx, by = 83, yh - 14
    T.limb(S, bx, by, 0.7, bx + 3.5, by - 13, 0.35, 0.5)
    T.limb(S, bx + 0.6, by - 2.4, 0.3, bx + 4.6, by - 3.6, 0.3, 0.5)
    T.limb(S, bx + 1.4, by - 6, 0.3, bx + 5.2, by - 7.2, 0.3, 0.5)
    T.limb(S, bx + 0.9, by - 0.5, 0.25, bx - 5, by + 6, 0.25, 0.5)
end

-- a palm frond: a curving rib with leaflets hanging from both sides
local function frond(S, cx, cy, ang, L, droop, lv)
    local px, py = cx, cy
    local N = 9
    for i = 1, N do
        local t = i / N
        local x = cx + cos(ang) * L * t
        local y = cy + sin(ang) * L * t + droop * L * t * t
        T.limb(S, px, py, 0.7 * (1 - t * 0.6), x, y, 0.7 * (1 - t * 0.7), lv)
        -- leaflets
        local tx, ty = x - px, y - py
        local tl = sqrt(tx * tx + ty * ty)
        local nx, ny = -ty / tl, tx / tl
        local ll = L * 0.32 * (1 - 0.55 * t)
        for _, sd in ipairs({ 1, -1 }) do
            local dx, dy = nx * sd * 0.75, ny * sd * 0.75 + 0.85
            local dl = sqrt(dx * dx + dy * dy)
            T.limb(S, x, y, 0.75, x + dx / dl * ll, y + dy / dl * ll, 0.15, lv)
        end
        px, py = x, y
    end
end

local function palm(S, x, y, h, lean, lv)
    -- curved, ringed trunk
    local N = 12
    local lx, ly = x, y
    for i = 1, N do
        local t = i / N
        local tx = x + lean * t * t
        local ty = y - h * t
        T.limb(S, lx, ly, 2.2 - 1.0 * t, tx, ty, 2.2 - 1.0 * t, lv)
        lx, ly = tx, ty
    end
    -- coconuts and fronds
    S.E(lx - 0.8, ly + 1.2, 1, 1, lv)
    S.E(lx + 0.9, ly + 1.4, 1, 1, lv)
    for _, f in ipairs({ { -170, 0.30 }, { -145, 0.22 }, { -115, 0.12 }, { -80, 0.10 }, { -50, 0.2 },
                         { -20, 0.30 }, { 10, 0.45 }, { 160, 0.45 } }) do
        frond(S, lx, ly, f[1] * pi / 180, h * 0.42, f[2], lv)
    end
end

local function swamp(S, yh, feet)
    local r = rng(7)
    -- open water with sky reflections
    for _, w in ipairs({ { 18, yh + 2.2, 15, 1.3 }, { 58, yh + 3.4, 22, 1.5 }, { 92, yh + 2.0, 12, 1.1 } }) do
        S.E(w[1], w[2], w[3], w[4], 0.24)
        S.P({ w[1] - w[3] * 0.6, w[2] - 0.2, w[1] + w[3] * 0.5, w[2] - 0.3, w[1] + w[3] * 0.5, w[2], w[1] - w[3] * 0.6, w[2] + 0.1 }, 0.12)
    end
    -- gators lurking in the water: eyes and snout above the surface
    for _, g in ipairs({ { 52, yh + 3.2, 1 }, { 14, yh + 2.1, -1 } }) do
        local x, y, d = g[1], g[2], g[3]
        S.E(x, y - 0.5, 0.9, 0.7, 0.66)
        S.E(x + 1.7 * d, y - 0.4, 0.8, 0.6, 0.66)
        S.P({ x + 2.2 * d, y - 0.2, x + 7.5 * d, y, x + 7.8 * d, y + 0.5, x + 2 * d, y + 0.5 }, 0.66)
        S.E(x + 6.8 * d, y - 0.1, 0.6, 0.45, 0.66)
        S.P({ x - 3, y + 0.9, x + 3 * d + 6, y + 0.9, x + 3 * d + 6, y + 1.2, x - 3, y + 1.2 }, 0.36)
    end
    -- sawgrass tufts along the banks
    for i = 1, 26 do
        local x = r(-2, 102)
        local y = yh + r(0.8, (feet - yh) * 0.7)
        for j = -2, 2 do
            local hgt = r(1.6, 3.2)
            S.P({ x + j * 0.35 - 0.2, y, x + j * 0.35 + 0.2, y, x + j * 0.9, y - hgt }, 0.64)
        end
    end
end

-- an alligator in profile, snout at (gx, gy), dir = 1 faces right,
-- sc = size (100 local units long), open = jaws open
local GATOR_TOP = { 24.5, 8, 26, 9.6, 28, 10.2, 33, 10.6, 38, 8.6, 46, 7.2, 56, 7, 64, 8, 71, 9.6,
                    80, 12.4, 90, 15.2, 100, 18.2 }
local GATOR_BOTTOM = { 100, 18.8, 90, 17.6, 80, 17, 70, 17.6, 60, 18.4, 48, 18.6, 38, 17.8, 30, 17.1, 24, 16.7 }

local function gator(S, gx, gy, sc, dir, open, lv)
    local G = mapped(S, function(x) return gx - dir * x * sc end, function(y) return gy + (y - 21) * sc end, sc)
    lv = lv or 0.95
    -- body from the neck back
    local pts = {}
    for i = 1, #GATOR_TOP do pts[#pts + 1] = GATOR_TOP[i] end
    for i = 1, #GATOR_BOTTOM do pts[#pts + 1] = GATOR_BOTTOM[i] end
    G.P(pts, lv)
    -- scutes along the back and tail
    local function topy(x)
        for i = 1, #GATOR_TOP - 2, 2 do
            local x0, y0, x1, y1 = GATOR_TOP[i], GATOR_TOP[i + 1], GATOR_TOP[i + 2], GATOR_TOP[i + 3]
            if x >= x0 and x <= x1 then return y0 + (y1 - y0) * (x - x0) / (x1 - x0) end
        end
        return 18
    end
    for x = 36, 94, 3.2 do
        local y = topy(x)
        G.P({ x - 1.1, y + 0.4, x, y - 1.5, x + 1.1, y + 0.4 }, lv)
    end
    -- legs, splayed, with clawed feet
    local L = mapped(S, function(x) return gx - dir * x * sc end, function(y) return gy + (y - 21) * sc end, sc)
    T.limb(L, 41, 17, 2.4, 44, 20.4, 1.6, lv)
    T.limb(L, 62, 17.5, 2.8, 59, 20.6, 1.8, lv)
    T.limb(L, 35, 16, 3, 32, 20, 2.2, lv)
    G.P({ 28.5, 19.6, 34.5, 19.4, 35.5, 21, 27.5, 21.2, 28, 20.4 }, lv)
    T.limb(L, 69, 16.5, 3.6, 73, 20, 2.4, lv)
    G.P({ 70, 19.6, 76.5, 19.8, 77.5, 21.2, 69.5, 21.2 }, lv)
    if open then
        -- upper jaw raised and lower jaw, both toothed; the gap between
        -- them is left open so the ground shows through the mouth
        G.P({ 28, 10.2, 26, 9.6, 24.5, 8, 22.5, 8.2, 21, 9.4, 14, 8.4, 6, 6.6, 1.5, 5.4, 0, 6.2,
              0.6, 7.6, 6, 9, 14, 11, 22, 13.4, 28, 13.8 }, lv)
        G.P({ 29, 14.8, 22, 15.2, 12, 16.2, 3, 17.2, 0.5, 17.4, 0.8, 18.6, 4, 18.9, 14, 18.5, 24, 17.9, 30, 17.3 }, lv)
        for i = 0, 8 do
            local t = i / 8
            local ux, uy = 2 + 19 * t, 7.8 + 5.3 * t
            G.P({ ux - 0.7, uy - 0.2, ux + 0.7, uy + 0.2, ux + 0.1, uy + 1.5 }, 0.1)
            local bx, by = 2.5 + 20 * t, 17.2 - 1.7 * t
            G.P({ bx - 0.7, by + 0.1, bx + 0.7, by - 0.1, bx - 0.1, by - 1.4 }, 0.1)
        end
    else
        -- closed snout with a row of teeth showing along the jaw line
        G.P({ 26, 9.6, 24.5, 8, 22.5, 8.2, 21, 10, 18, 11.2, 12, 12.6, 6.5, 13, 5, 12.6, 3, 13.2, 0, 14.5,
              0, 15.2, 2, 15.8, 10, 16.4, 20, 16.6, 26, 16.8 }, lv)
        for x = 3, 21, 2.2 do
            G.P({ x - 0.6, 14.9, x + 0.6, 14.9, x, 16.1 }, 0.12)
        end
    end
    -- eye
    G.E(23.6, 9.6, 0.75, 0.75, 0.15)
    G.P({ 23.45, 9.0, 23.75, 9.0, 23.75, 10.2, 23.45, 10.2 }, 0.9)
end

------------------------------------------------------------------------
-- lettering
------------------------------------------------------------------------
-- crop a coverage mask to its ink
local function crop(m)
    local x0, y0, x1, y1 = m.w, m.h, -1, -1
    local d, w = m.d, m.w
    for y = 0, m.h - 1 do
        for x = 0, w - 1 do
            if d[y * w + x + 1] > 0.06 then
                if x < x0 then x0 = x end
                if x > x1 then x1 = x end
                if y < y0 then y0 = y end
                if y > y1 then y1 = y end
            end
        end
    end
    if x1 < 0 then return nil end
    local cw, ch = x1 - x0 + 1, y1 - y0 + 1
    local out = {}
    for y = 0, ch - 1 do
        local src = (y + y0) * w + x0 + 1
        for x = 0, cw - 1 do out[y * cw + x + 1] = d[src + x] end
    end
    return { w = cw, h = ch, d = out }
end

-- put several cropped masks side by side into one, `gap` pixels apart
local function join(list, gap)
    local w, h = 0, 0
    for i, m in ipairs(list) do
        w = w + m.w + (i > 1 and gap or 0)
        if m.h > h then h = m.h end
    end
    w = floor(w + 0.5)
    local d = {}
    for i = 1, w * h do d[i] = 0 end
    local x = 0
    for _, m in ipairs(list) do
        local ox, oy = floor(x + 0.5), h - m.h   -- align on the baseline
        for y = 0, m.h - 1 do
            for xx = 0, m.w - 1 do
                local v = m.d[y * m.w + xx + 1]
                local i = (oy + y) * w + ox + xx + 1
                if v > d[i] then d[i] = v end
            end
        end
        x = x + m.w + gap
    end
    return { w = w, h = h, d = d }
end

-- worn metal: bright top, dark horizon line, darker bottom
local function metal(t)
    if t < 0.05 then return 0.18 end
    if t < 0.09 then return 0.0 end                                -- bevel glint
    if t < 0.46 then return 0.03 + 0.30 * ((t - 0.09) / 0.37) end
    if t < 0.53 then return 0.74 end
    return 0.14 + 0.44 * ((t - 0.53) / 0.47)
end

-- stamp a mask onto canvas `cv` at (X, Y): soft shadow, black outline of
-- radius ro, then the fill ("metal" or "white"), scuffed when metal
local function stamp(cv, m, X, Y, style, ro, seed)
    local pad = ro * 3
    local W, H = m.w + 2 * pad, m.h + 2 * pad
    local A = {}
    for i = 1, W * H do A[i] = 0 end
    for y = 0, m.h - 1 do
        local src, dst = y * m.w + 1, (y + pad) * W + pad + 1
        for x = 0, m.w - 1 do A[dst + x] = m.d[src + x] end
    end
    -- dilate (separable max) for the outline
    local Hm, D = {}, {}
    for y = 0, H - 1 do
        local row = y * W
        for x = 0, W - 1 do
            local best = 0
            for dx = max(0, x - ro), min(W - 1, x + ro) do
                local v = A[row + dx + 1]
                if v > best then best = v end
            end
            Hm[row + x + 1] = best
        end
    end
    for y = 0, H - 1 do
        for x = 0, W - 1 do
            local best = 0
            for dy = max(0, y - ro), min(H - 1, y + ro) do
                local v = Hm[dy * W + x + 1]
                if v > best then best = v end
            end
            D[y * W + x + 1] = best
        end
    end
    -- scratches: short dark strokes across the letters
    local scratch = {}
    if style == "metal" then
        local r = rng(seed)
        for _ = 1, floor(m.w * m.h / 1600) do
            local sx, sy = r(0, m.w), r(0, m.h)
            local ang = r(-0.6, 0.6) + (r() < 0.5 and 0 or pi)
            local len = r(m.h * 0.08, m.h * 0.3)
            for s = 0, len do
                local px, py = floor(sx + cos(ang) * s), floor(sy + sin(ang) * s * 0.5)
                scratch[py * m.w + px] = true
            end
        end
    end
    local cell = max(3, m.h / 5)
    local sh = max(1, floor(ro * 0.9))
    local cw, ch, cd = cv.w, cv.h, cv.d
    for y = 0, H - 1 do
        local cy = Y - pad + y
        if cy >= 0 and cy < ch then
            for x = 0, W - 1 do
                local cx = X - pad + x
                if cx >= 0 and cx < cw then
                    local ci = cy * cw + cx + 1
                    local bg = cd[ci]
                    -- drop shadow down and to the right
                    local sxi, syi = x - sh, y - sh
                    if sxi >= 0 and syi >= 0 then
                        local s = D[syi * W + sxi + 1] * 0.6
                        bg = bg * (1 - s) + s
                    end
                    -- outline
                    local o = D[y * W + x + 1]
                    bg = bg * (1 - o) + o
                    -- fill
                    local mx, my = x - pad, y - pad
                    if mx >= 0 and my >= 0 and mx < m.w and my < m.h then
                        local a = m.d[my * m.w + mx + 1]
                        if a > 0 then
                            local lv
                            if style == "metal" then
                                lv = metal(my / max(1, m.h - 1))
                                local n = vnoise(mx, my, cell, seed)
                                local f = hash(mx + seed, my)
                                if n > 0.73 and f > 0.5 then
                                    lv = min(0.95, lv + 0.7 * (n - 0.73) / 0.27 + 0.12)     -- rust
                                elseif n < 0.2 and f > 0.9 then
                                    lv = 0                                               -- bright chip
                                end
                                if scratch[my * m.w + mx] then lv = min(0.92, lv + 0.4) end
                                lv = lv + (f - 0.5) * 0.08                               -- grain
                                if lv < 0 then lv = 0 elseif lv > 1 then lv = 1 end
                            else
                                lv = 0
                            end
                            bg = bg * (1 - a) + lv * a
                        end
                    end
                    cd[ci] = bg
                end
            end
        end
    end
end

------------------------------------------------------------------------
-- the poster
------------------------------------------------------------------------
-- left to right: ranger, units the feet are raised, centre x
-- (Hale's medkit reaches far to the left, so she stands a bit inwards)
local LINEUP = { { 3, 0, 17 }, { 1, 0.4, 39 }, { 2, 0, 61.5 }, { 4, 0.6, 84 } }

-- g: the gfx layer (for text masks); returns a W x H canvas, cached
function TI.poster(g, W, H, title, subtitle, tagline)
    W, H = floor(W), floor(H)
    local key = W .. "x" .. H .. title .. subtitle .. tagline
    if cache[key] then return cache[key] end
    local u = W / 100                       -- screen pixels per poster unit
    local Hu = H / u

    -- lettering first: its size decides the layout
    local top = 2.6
    local ref = g:textWidth(title, 100, false, "title")
    local px = max(12, floor(100 * W * 0.86 / max(1, ref)))
    local big = crop(g:textMask(title, px, "title"))
    if big and big.w > W * 0.9 then
        px = floor(px * W * 0.88 / big.w)
        big = crop(g:textMask(title, px, "title"))
    end
    if big and big.h > H * 0.2 then                -- short (landscape) screens
        px = floor(px * H * 0.2 / big.h)
        big = crop(g:textMask(title, px, "title"))
    end
    local capH = big and big.h or floor(H * 0.2)
    -- the second word smaller and spread out to the same width
    local small
    if big then
        local px2 = max(10, floor(px * 0.5))
        local letters = {}
        local sum = 0
        for ch in subtitle:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
            if ch ~= " " then
                local mm = crop(g:textMask(ch, px2, "title"))
                if mm then
                    letters[#letters + 1] = mm
                    sum = sum + mm.w
                end
            end
        end
        if #letters > 0 then
            -- spread towards the width of the big word, but keep it a word
            local gap = #letters > 1 and (big.w - sum) / (#letters - 1) or 0
            if gap > px2 * 0.22 then gap = px2 * 0.22 end
            if gap < px2 * 0.05 then gap = px2 * 0.05 end
            small = join(letters, gap)
        end
    end
    local tpx = max(10, floor(min(W * 0.034, capH * 0.2)))
    local tag = crop(g:textMask(tagline, tpx, "display"))
    if tag and tag.w > W * 0.86 then
        tag = crop(g:textMask(tagline, max(8, floor(tpx * W * 0.86 / tag.w)), "display"))
    end
    local ro = max(2, floor(capH * 0.035 + 0.5))
    local y_big = floor(top * u)
    local y_small = y_big + capH + floor(ro * 2.6)
    local y_tag = y_small + (small and small.h or 0) + floor(ro * 3)
    local title_bottom = (y_tag + (tag and tag.h or 0) + ro * 2) / u

    -- layout of the scene
    -- ranger scale s: a ranger is ~128 s units tall and the gators take
    -- ~34 s units below their feet
    local s = (Hu - title_bottom - 1) / (128 + 34)
    if s > 0.44 then s = 0.44 end
    if s < 0.1 then s = 0.1 end
    local feet = Hu - 34 * s                                -- where the rangers stand
    local yh = feet - 34 * s                                -- horizon

    local ss = 2
    local cv = PX.new(W * ss, H * ss, 0)
    local k = cv.w / 100
    local S = T.painter(cv, k, 0, 0)
    sky(cv, S, k, yh)
    skyline(S, yh)
    -- ground: swampy flats getting darker towards the viewer
    for y = floor(yh * k), cv.h - 1 do
        local t = (y / k - yh) / max(1, Hu - yh)
        cv:span(0, cv.w, y, 0.46 + 0.24 * t)
    end
    swamp(S, yh, feet)
    palm(S, 4, yh + 3, 44 * s / 0.4, 5, 0.6)
    palm(S, 21, yh + 1.5, 30 * s / 0.4, -3, 0.52)
    palm(S, 95, yh + 3, 40 * s / 0.4, -6, 0.6)
    palm(S, 80, yh + 1.2, 26 * s / 0.4, 3, 0.52)
    -- cracked mud in front
    local r = rng(42)
    for _ = 1, 14 do
        local x, y = r(-2, 102), r(feet - 1, Hu)
        local pts = { x, y }
        for _ = 1, 4 do
            x, y = x + r(1.5, 4), y + r(-0.8, 0.8)
            T.limb(S, pts[1], pts[2], 0.3, x, y, 0.2, 0.8)
            pts[1], pts[2] = x, y
        end
    end
    -- the team, with shadows at their feet
    for _, e in ipairs(LINEUP) do
        local cx = e[3]
        local fy = feet - e[2]
        S.E(cx, fy + 0.2, 11 * s / 0.4, 1.3, 0.8)
        T.figure(cv, e[1], k * s, (cx - 50 * s) * k, (fy - 132 * s) * k)
    end
    -- gators in front: one snapping at the left, one crawling in on the right
    gator(S, 41, Hu - 6.5 * s, 0.68 * s / 0.4, 1, true)
    gator(S, 59, Hu - 5.0 * s, 0.72 * s / 0.4, -1, false)

    -- average 2x2 blocks
    local out = PX.new(W, H, 0)
    local d, od, cww = cv.d, out.d, cv.w
    for y = 0, H - 1 do
        local r0, r1 = (2 * y) * cww + 1, (2 * y + 1) * cww + 1
        for x = 0, W - 1 do
            local x2 = 2 * x
            od[y * W + x + 1] = (d[r0 + x2] + d[r0 + x2 + 1] + d[r1 + x2] + d[r1 + x2 + 1]) / 4
        end
    end
    -- drop the big working canvas now: compiled traces may keep the drawing
    -- closures (and so the canvas table) alive for a while, but not its data
    cv.d = nil
    cv = nil

    -- the lettering on top
    if big then stamp(out, big, floor((W - big.w) / 2), y_big, "metal", ro, 11) end
    if small then stamp(out, small, floor((W - small.w) / 2), y_small, "metal", max(2, floor(ro * 0.7)), 23) end
    if tag then stamp(out, tag, floor((W - tag.w) / 2), y_tag, "white", 2, 5) end

    cache[key] = out
    return out
end

function TI.clear()
    cache = {}
end

return TI
