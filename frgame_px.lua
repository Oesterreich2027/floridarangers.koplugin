-- Florida Rangers: a tiny low-resolution pixel canvas for retro pictures.
-- Shapes are rasterised into a grid of grey levels (0 = white .. 1 = black),
-- optionally with dither patterns, then shown scaled up as chunky pixels.
-- The canvas supports the same rect/border/circle calls as the screen gfx,
-- so the scene and sprite code can draw into either.

local floor, ceil, max, min, sqrt, abs = math.floor, math.ceil, math.max, math.min, math.sqrt, math.abs

local P = {}
P.__index = P

-- dither patterns: pat(a, b, kind) -> fill alternates level a and level b
local PAT = {
    check  = function(x, y) return (x + y) % 2 == 0 end,
    hline  = function(x, y) return y % 2 == 0 end,
    vline  = function(x, y) return x % 2 == 0 end,
    dots   = function(x, y) return x % 2 == 0 and y % 2 == 0 end,
    sparse = function(x, y) return (x * 3 + y * 5) % 7 == 0 end,
    diag   = function(x, y) return (x + y) % 3 == 0 end,
    scales = function(x, y) return (x + (floor(y / 2) % 2) * 2) % 4 == 0 or y % 2 == 0 and x % 4 == 1 end,
    brick  = function(x, y)
        local row = floor(y / 3)
        return y % 3 == 0 or (x + (row % 2) * 3) % 6 == 0
    end,
    noise  = function(x, y) return ((x * 73 + y * 151 + x * y * 7) % 11) < 2 end,
    fur    = function(x, y) return ((x * 5 + y * 3) % 7) < 2 end,
}

function P.pat(a, b, kind) return { a, b, kind or "check" } end

function P.new(w, h, fill)
    local d = {}
    if fill == nil then fill = 0 end
    for i = 1, w * h do d[i] = fill end
    return setmetatable({ w = w, h = h, d = d, frame = 0, tick = 0, __sw = w, canvas = true }, P)
end

local function value(lv, x, y)
    if type(lv) == "number" then return lv end
    local f = PAT[lv[3]] or PAT.check
    if f(x, y) then return lv[2] end
    return lv[1]
end

function P:pset(x, y, lv)
    x, y = floor(x), floor(y)
    if x < 0 or y < 0 or x >= self.w or y >= self.h then return end
    self.d[y * self.w + x + 1] = value(lv, x, y)
end

function P:get(x, y)
    if x < 0 or y < 0 or x >= self.w or y >= self.h then return 0 end
    return self.d[y * self.w + x + 1]
end

-- horizontal span [x0, x1) on row y
function P:span(x0, x1, y, lv)
    if y < 0 or y >= self.h then return end
    if x0 < 0 then x0 = 0 end
    if x1 > self.w then x1 = self.w end
    if x1 <= x0 then return end
    local d, base = self.d, y * self.w + 1
    if type(lv) == "number" then
        for x = x0, x1 - 1 do d[base + x] = lv end
    else
        local a, b, f = lv[1], lv[2], PAT[lv[3]] or PAT.check
        for x = x0, x1 - 1 do d[base + x] = f(x, y) and b or a end
    end
end

function P:rect(x, y, w, h, lv)
    if not w or not h or w <= 0 or h <= 0 then return end
    local x0, y0 = floor(x + 0.5), floor(y + 0.5)
    local x1, y1 = floor(x + w + 0.5), floor(y + h + 0.5)
    if x1 <= x0 then x1 = x0 + 1 end
    if y1 <= y0 then y1 = y0 + 1 end
    if y0 < 0 then y0 = 0 end
    if y1 > self.h then y1 = self.h end
    for yy = y0, y1 - 1 do self:span(x0, x1, yy, lv) end
end

function P:border(x, y, w, h, bw, lv)
    bw = max(1, floor((bw or 1) / 2))
    self:rect(x, y, w, bw, lv)
    self:rect(x, y + h - bw, w, bw, lv)
    self:rect(x, y, bw, h, lv)
    self:rect(x + w - bw, y, bw, h, lv)
end

function P:ellipse(cx, cy, rx, ry, lv)
    if rx <= 0 or ry <= 0 then return end
    for yy = floor(cy - ry), ceil(cy + ry) do
        local dy = (yy + 0.5 - cy) / ry
        if dy >= -1 and dy <= 1 then
            local dx = rx * sqrt(1 - dy * dy)
            self:span(floor(cx - dx + 0.5), floor(cx + dx + 0.5), yy, lv)
        end
    end
end

function P:circle(cx, cy, r, lv)
    if r < 0.5 then
        self:pset(cx, cy, lv)
        return
    end
    self:ellipse(cx, cy, r, r, lv)
end

-- filled polygon, points = { x1, y1, x2, y2, ... }
function P:poly(pts, lv)
    local n = #pts / 2
    if n < 3 then return end
    local ymin, ymax = math.huge, -math.huge
    for i = 1, n do
        local y = pts[2 * i]
        if y < ymin then ymin = y end
        if y > ymax then ymax = y end
    end
    for yy = max(0, floor(ymin)), min(self.h - 1, ceil(ymax)) do
        local sy = yy + 0.5
        local xs = {}
        local j = n
        for i = 1, n do
            local xi, yi = pts[2 * i - 1], pts[2 * i]
            local xj, yj = pts[2 * j - 1], pts[2 * j]
            if (yi > sy) ~= (yj > sy) then
                xs[#xs + 1] = xi + (sy - yi) * (xj - xi) / (yj - yi)
            end
            j = i
        end
        table.sort(xs)
        for k = 1, #xs - 1, 2 do
            self:span(floor(xs[k] + 0.5), floor(xs[k + 1] + 0.5), yy, lv)
        end
    end
end

-- thick line
function P:line(x0, y0, x1, y1, lv, th)
    th = th or 1
    local dx, dy = x1 - x0, y1 - y0
    local n = max(1, ceil(max(abs(dx), abs(dy))))
    local r = (th - 1) / 2
    for i = 0, n do
        local x, y = x0 + dx * i / n, y0 + dy * i / n
        if th <= 1 then
            self:pset(x, y, lv)
        else
            self:rect(x - r, y - r, th, th, lv)
        end
    end
end

-- outline: darken every filled pixel that borders `bg` (used to ink sprites)
function P:outline(mask_fn, lv)
    local w, h, d = self.w, self.h, self.d
    local marks = {}
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            if mask_fn(x, y) then
                if not mask_fn(x - 1, y) or not mask_fn(x + 1, y) or not mask_fn(x, y - 1) or not mask_fn(x, y + 1) then
                    marks[#marks + 1] = y * w + x + 1
                end
            end
        end
    end
    for _, i in ipairs(marks) do d[i] = lv end
end

-- copy another canvas onto this one (nil-free, full copy) at offset
function P:paste(src, ox, oy)
    for y = 0, src.h - 1 do
        local ty = y + oy
        if ty >= 0 and ty < self.h then
            for x = 0, src.w - 1 do
                local tx = x + ox
                if tx >= 0 and tx < self.w then
                    self.d[ty * self.w + tx + 1] = src.d[y * src.w + x + 1]
                end
            end
        end
    end
end

return P
