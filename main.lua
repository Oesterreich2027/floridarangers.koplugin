--[[--
Florida Rangers: a small team RPG set in a ruined Florida, in the style of
1980s computer role-playing games. Explore a tile map of the state, visit
settlements and fight turn-based battles.

@module koplugin.FloridaRangers
--]]--

local Blitbuffer = require("ffi/blitbuffer")
local DataStorage = require("datastorage")
local Device = require("device")
local Dispatcher = require("dispatcher")
local Font = require("ui/font")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local LuaSettings = require("luasettings")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")
local Screen = Device.screen

local Engine = require("frgame_engine")
local ffi = require("ffi")

local floor = math.floor

-- the button font ships inside the plugin folder; KOReader opens font files
-- by absolute path or by a path starting with "./"
local PLUGIN_DIR = (debug.getinfo(1, "S").source or ""):match("^@(.*)[/\\]main%.lua$") or "."
if not PLUGIN_DIR:match("^/") and not PLUGIN_DIR:match("^%./") then
    PLUGIN_DIR = "./" .. PLUGIN_DIR
end
-- display: weathered button captions; title: tall condensed poster lettering
local FONTS = {
    display = PLUGIN_DIR .. "/fonts/RubikDistressed-Regular.ttf",
    title = PLUGIN_DIR .. "/fonts/Anton-Regular.ttf",
}

-- face of a font file whose line height fits px (few lookups, also for
-- very large sizes)
local function fitFace(path, px)
    local ref = 24
    local f = Font:getFace(path, ref)
    if not f then return nil end
    local size = math.max(1, floor(ref * px / f.ftsize:getHeightAndAscender()))
    for _ = 1, 10 do
        local face = Font:getFace(path, size)
        if not face then return nil end
        if size <= 1 or math.ceil(face.ftsize:getHeightAndAscender()) <= px then return face end
        size = size - 1
    end
    return Font:getFace(path, size)
end

-- animation: one frame per ANIM_DELAY seconds, only the picture area is
-- refreshed; it pauses after ANIM_IDLE frames without a tap to save battery
local ANIM_DELAY = 1.0
local ANIM_IDLE = 15

------------------------------------------------------------------------
-- Drawing adapter: maps the engine's simple calls onto a KOReader blitbuffer
------------------------------------------------------------------------
local Gfx = {}
Gfx.__index = Gfx

function Gfx.new(w, h)
    return setmetatable({ w = w, h = h, faces = {}, colors = {}, pixbufs = {} }, Gfx)
end

-- show a low-res pixel canvas (levels 0..1) scaled up into chunky pixels
function Gfx:pixels(cv, x, y, scale)
    scale = math.max(1, floor(scale))
    local w, h = cv.w * scale, cv.h * scale
    local key = w .. "x" .. h
    local pb = self.pixbufs[key]
    if not pb then
        pb = Blitbuffer.new(w, h, Blitbuffer.TYPE_BB8)
        self.pixbufs[key] = pb
    end
    local p = ffi.cast("uint8_t*", pb.data)
    local stride = tonumber(pb.stride)
    local d, cw = cv.d, cv.w
    for cy = 0, cv.h - 1 do
        local row = cy * cw
        local base = cy * scale * stride
        for cx = 0, cw - 1 do
            local v = d[row + cx + 1]
            if not v then v = 0 end
            if v < 0 then v = 0 elseif v > 1 then v = 1 end
            local byte = 255 - floor(v * 15 + 0.5) * 17
            local o = base + cx * scale
            for sy = 0, scale - 1 do
                local oo = o + sy * stride
                for sx = 0, scale - 1 do p[oo + sx] = byte end
            end
        end
    end
    self.bb:blitFrom(pb, self.ox + floor(x), self.oy + floor(y), 0, 0, w, h)
end

function Gfx:freePixbufs()
    for _, pb in pairs(self.pixbufs) do pb:free() end
    self.pixbufs = {}
end

function Gfx:setTarget(bb, ox, oy)
    self.bb, self.ox, self.oy = bb, ox, oy
end

-- level: 0 = white .. 1 = black
function Gfx:color(level)
    level = level or 1
    if level < 0 then level = 0 elseif level > 1 then level = 1 end
    local k = floor(level * 255 + 0.5)
    local c = self.colors[k]
    if not c then
        c = Blitbuffer.gray(k / 255)
        self.colors[k] = c
    end
    return c
end

-- r: optional corner radius
function Gfx:rect(x, y, w, h, level, r)
    local x0, y0 = floor(x), floor(y)
    local x1, y1 = floor(x + w), floor(y + h)
    if x1 <= x0 or y1 <= y0 then return end
    r = r and floor(r) or 0
    if r > 0 and self.bb.paintRoundedRect then
        self.bb:paintRoundedRect(self.ox + x0, self.oy + y0, x1 - x0, y1 - y0, self:color(level), r)
    else
        self.bb:paintRect(self.ox + x0, self.oy + y0, x1 - x0, y1 - y0, self:color(level))
    end
end

function Gfx:border(x, y, w, h, bw, level, r)
    local x0, y0 = floor(x), floor(y)
    local ww, hh = floor(x + w) - x0, floor(y + h) - y0
    if ww <= 0 or hh <= 0 then return end
    r = r and floor(r) or 0
    if r > 0 then
        self.bb:paintBorder(self.ox + x0, self.oy + y0, ww, hh, math.max(1, floor(bw)), self:color(level), r, true)
    else
        self.bb:paintBorder(self.ox + x0, self.oy + y0, ww, hh, math.max(1, floor(bw)), self:color(level))
    end
end

function Gfx:circle(cx, cy, r, level)
    r = floor(r)
    if r < 1 then return end
    self.bb:paintCircle(self.ox + floor(cx), self.oy + floor(cy), r, self:color(level))
end

-- font: nil for KOReader's UI font, or a key of FONTS
function Gfx:face(px, font)
    px = floor(px)
    local path = font and FONTS[font]
    local key = (path and font or "c") .. px
    local f = self.faces[key]
    if not f then
        self.font_failed = self.font_failed or {}
        if path and not self.font_failed[font] then
            local ok, face = pcall(fitFace, path, px)
            if ok and face then
                f = face
            else
                logger.warn("Florida Rangers: font not available, using the UI font:", path)
                self.font_failed[font] = true
            end
        end
        if not f then
            local size = TextWidget:getFontSizeToFitHeight("cfont", px, 0)
            f = Font:getFace("cfont", size)
        end
        self.faces[key] = f
    end
    return f
end

function Gfx:text(str, x, y, px, opts)
    opts = opts or {}
    local tw = TextWidget:new{
        text = str,
        face = self:face(px, opts.font),
        bold = opts.bold,
        fgcolor = self:color(opts.color or 1),
        padding = 0,
        max_width = opts.maxw and math.max(1, floor(opts.maxw)) or nil,
    }
    local sz = tw:getSize()
    local dx = 0
    if opts.w then
        if opts.align == "center" then
            dx = floor((opts.w - sz.w) / 2)
        elseif opts.align == "right" then
            dx = opts.w - sz.w
        end
    end
    tw:paintTo(self.bb, self.ox + floor(x + dx), self.oy + floor(y))
    tw:free()
    return sz.w, sz.h
end

-- coverage mask (0..1) of a line of text, for the title lettering
function Gfx:textMask(str, px, font)
    local tw = TextWidget:new{
        text = str,
        face = self:face(px, font),
        fgcolor = Blitbuffer.COLOR_BLACK,
        padding = 0,
    }
    local sz = tw:getSize()
    local w, h = math.max(1, floor(sz.w)), math.max(1, floor(sz.h))
    local bb = Blitbuffer.new(w, h, Blitbuffer.TYPE_BB8)
    bb:fill(Blitbuffer.COLOR_WHITE)
    tw:paintTo(bb, 0, 0)
    tw:free()
    local p = ffi.cast("uint8_t*", bb.data)
    local stride = tonumber(bb.stride)
    local d = {}
    for y = 0, h - 1 do
        local row, o = y * stride, y * w + 1
        for x = 0, w - 1 do d[o + x] = (255 - p[row + x]) / 255 end
    end
    bb:free()
    return { w = w, h = h, d = d }
end

function Gfx:textWidth(str, px, bold, font)
    local tw = TextWidget:new{ text = str, face = self:face(px, font), bold = bold, padding = 0 }
    local w = tw:getSize().w
    tw:free()
    return w
end

-- wrapped text on a white background; returns the height used
function Gfx:textbox(str, x, y, w, px, opts)
    opts = opts or {}
    local maxh = opts.maxh and floor(opts.maxh)
    if maxh and maxh < px then return 0 end
    local tb = TextBoxWidget:new{
        text = str,
        face = self:face(px),
        width = floor(w),
        height = maxh,
        height_overflow_show_ellipsis = maxh and true or nil,
        fgcolor = self:color(opts.color or 1),
        alignment = opts.align or "left",
    }
    local h = tb:getSize().h
    tb:paintTo(self.bb, self.ox + floor(x), self.oy + floor(y))
    tb:free()
    return h
end

------------------------------------------------------------------------
-- Save game storage
------------------------------------------------------------------------
local function savePath()
    return DataStorage:getSettingsDir() .. "/floridarangers.lua"
end

local Storage = {
    load = function()
        local s = LuaSettings:open(savePath())
        return s:readSetting("save")
    end,
    save = function(tbl)
        local s = LuaSettings:open(savePath())
        s:saveSetting("save", tbl)
        s:flush()
    end,
    loadPrefs = function()
        local s = LuaSettings:open(savePath())
        return s:readSetting("prefs")
    end,
    savePrefs = function(tbl)
        local s = LuaSettings:open(savePath())
        s:saveSetting("prefs", tbl)
        s:flush()
    end,
}

------------------------------------------------------------------------
-- Full-screen game widget
------------------------------------------------------------------------
local GameWidget = InputContainer:extend{
    name = "floridarangers_game",
    covers_fullscreen = true,
}

function GameWidget:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self.covers_fullscreen = true
    self.gfx = Gfx.new(self.dimen.w, self.dimen.h)
    self.engine = Engine.new{
        storage = Storage,
        on_quit = function() self:onClose() end,
    }
    self.refreshes = 0
    self.anim_idle = 0
    self.anim_count = 0
    self.anim_scheduled = false
    self.anim_cb = function() self:animStep() end
    if Device:isTouchDevice() then
        self.ges_events = {
            Tap = { GestureRange:new{ ges = "tap", range = self.dimen } },
            Swipe = { GestureRange:new{ ges = "swipe", range = self.dimen } },
        }
    end
    if Device:hasKeys() then
        self.key_events.GameBack = { { Device.input.group.Back } }
        self.key_events.GameUp = { { "Up" } }
        self.key_events.GameDown = { { "Down" } }
        self.key_events.GameLeft = { { "Left" } }
        self.key_events.GameRight = { { "Right" } }
    end
end

function GameWidget:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    bb:paintRect(x, y, self.dimen.w, self.dimen.h, Blitbuffer.COLOR_WHITE)
    self.gfx:setTarget(bb, x, y)
    local ok, err = pcall(self.engine.draw, self.engine, self.gfx)
    if not ok then
        logger.err("FloridaRangers: draw failed:", err)
        self.engine:fail(err)
        pcall(self.engine.draw, self.engine, self.gfx)
    end
end

function GameWidget:refresh()
    if self.closed then return end
    self.refreshes = self.refreshes + 1
    local mode = "ui"
    if self.engine:takeFullRefresh() or self.refreshes % 10 == 0 then
        mode = "full"
    end
    UIManager:setDirty(self, function() return mode, self.dimen end)
    -- any user action restarts the animation clock
    self.anim_idle = 0
    self:scheduleAnim()
end

function GameWidget:scheduleAnim()
    if self.closed or self.anim_scheduled then return end
    if self.anim_idle >= ANIM_IDLE then return end
    if not self.engine.prefs.animate then return end
    self.anim_scheduled = true
    UIManager:scheduleIn(ANIM_DELAY, self.anim_cb)
end

function GameWidget:animStep()
    self.anim_scheduled = false
    if self.closed then return end
    local r = self.engine:animRegion()
    if not r then return end
    self.engine:animTick()
    self.anim_idle = self.anim_idle + 1
    self.anim_count = self.anim_count + 1
    -- a light flash now and then clears e-ink ghosting from the moving picture
    local mode = (self.anim_count % 30 == 0) and "flashui" or "ui"
    local region = Geom:new{ x = self.dimen.x + r.x, y = self.dimen.y + r.y, w = r.w, h = r.h }
    UIManager:setDirty(self, function() return mode, region end)
    self:scheduleAnim()
end

function GameWidget:onCloseWidget()
    self.closed = true
    UIManager:unschedule(self.anim_cb)
    if self.gfx then self.gfx:freePixbufs() end
end

function GameWidget:run(fn, ...)
    local ok, err = pcall(fn, self.engine, ...)
    if not ok then
        logger.err("FloridaRangers:", err)
        self.engine:fail(err)
    end
    self:refresh()
    return true
end

function GameWidget:onTap(_, ges)
    return self:run(self.engine.tap, ges.pos.x - self.dimen.x, ges.pos.y - self.dimen.y)
end

local swipe_dirs = { north = "up", south = "down", west = "left", east = "right" }

function GameWidget:onSwipe(_, ges)
    local dir = swipe_dirs[ges.direction]
    if dir then return self:run(self.engine.key, dir) end
    return true
end

function GameWidget:onGameUp() return self:run(self.engine.key, "up") end
function GameWidget:onGameDown() return self:run(self.engine.key, "down") end
function GameWidget:onGameLeft() return self:run(self.engine.key, "left") end
function GameWidget:onGameRight() return self:run(self.engine.key, "right") end

-- Back key: step back one screen; on the map or title it leaves the game
function GameWidget:onGameBack() return self:run(self.engine.key, "back") end

function GameWidget:onClose()
    if self.closed then return true end
    self.closed = true
    UIManager:unschedule(self.anim_cb)
    if self.engine:canSave() then pcall(self.engine.save, self.engine, true) end
    UIManager:close(self, "full")
    return true
end

------------------------------------------------------------------------
-- Plugin entry point
------------------------------------------------------------------------
local FloridaRangers = WidgetContainer:extend{
    name = "floridarangers",
    is_doc_only = false,
}

function FloridaRangers:onDispatcherRegisterActions()
    Dispatcher:registerAction("floridarangers_play", {
        category = "none", event = "FloridaRangersPlay", title = _("Play Florida Rangers"), general = true,
    })
end

function FloridaRangers:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function FloridaRangers:addToMainMenu(menu_items)
    menu_items.floridarangers = {
        text = _("Florida Rangers (game)"),
        sorting_hint = "tools",
        callback = function() self:play() end,
    }
end

function FloridaRangers:play()
    UIManager:show(GameWidget:new{})
end

function FloridaRangers:onFloridaRangersPlay()
    self:play()
    return true
end

return FloridaRangers
