-- luacheck: globals windower
_addon.name = 'Readies'
_addon.version = '1.0'
_addon.author = 'Jay Simons'
_addon.commands = { 'readies', 'rd' }

local texts = require('texts')
local config = require('config')

-- ============================================================================
-- DEFAULT SETTINGS
-- ============================================================================
local defaults = {
    position = {
        x = 960,
        y = 400,
    },
    font = {
        name = 'consolas',
        size = 24,
    },
    display = {
        duration = 3.0,
        enter_ms = 250,
        exit_ms = 200,
        width = 400,
    },
    color = {
        r = 255,
        g = 80,
        b = 80,
    },
    background = {
        alpha = 160,
        visible = true,
    },
    debug = false,
}

local settings = config.load(defaults)

-- Flat config for easy runtime access
local cfg = {
    x           = settings.position.x,
    y           = settings.position.y,
    font_name   = settings.font.name,
    font_size   = settings.font.size,
    duration    = settings.display.duration,
    enter_ms    = settings.display.enter_ms,
    exit_ms     = settings.display.exit_ms,
    width       = settings.display.width,
    color       = { settings.color.r, settings.color.g, settings.color.b },
    bg_alpha    = settings.background.alpha,
    bg_visible  = settings.background.visible,
    debug       = settings.debug,
}

-- ============================================================================
-- SAVE / RELOAD
-- ============================================================================
local function save_settings()
    settings.position.x           = cfg.x
    settings.position.y           = cfg.y
    settings.font.name            = cfg.font_name
    settings.font.size            = cfg.font_size
    settings.display.duration     = cfg.duration
    settings.display.enter_ms     = cfg.enter_ms
    settings.display.exit_ms      = cfg.exit_ms
    settings.display.width        = cfg.width
    settings.color.r              = cfg.color[1]
    settings.color.g              = cfg.color[2]
    settings.color.b              = cfg.color[3]
    settings.background.alpha     = cfg.bg_alpha
    settings.background.visible   = cfg.bg_visible
    settings.debug                = cfg.debug
    settings:save()
end

local function reload_settings()
    local s = config.load(defaults)
    cfg.x           = s.position.x
    cfg.y           = s.position.y
    cfg.font_name   = s.font.name
    cfg.font_size   = s.font.size
    cfg.duration    = s.display.duration
    cfg.enter_ms    = s.display.enter_ms
    cfg.exit_ms     = s.display.exit_ms
    cfg.width       = s.display.width
    cfg.color       = { s.color.r, s.color.g, s.color.b }
    cfg.bg_alpha    = s.background.alpha
    cfg.bg_visible  = s.background.visible
    cfg.debug       = s.debug
end

-- ============================================================================
-- HELPERS
-- ============================================================================
local function now() return os.clock() end

local function ease_out_cubic(t)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    return 1 - (1 - t) ^ 3
end

local function ease_in_cubic(t)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    return t ^ 3
end

local function screen_size()
    local s = windower.get_windower_settings()
    return s.ui_x_res, s.ui_y_res
end

local function echo(msg)
    windower.add_to_chat(207, '[Readies] ' .. tostring(msg))
end

local function debug_log(msg)
    if cfg.debug then
        windower.add_to_chat(207, '[Readies][DBG] ' .. tostring(msg))
    end
end

-- ============================================================================
-- TEXT POOL
-- ============================================================================
local function make_text()
    local ts = {
        bg = {
            alpha   = cfg.bg_alpha,
            red     = 20,
            green   = 20,
            blue    = 20,
            visible = cfg.bg_visible,
        },
        flags   = { right = false, bottom = false, bold = true, draggable = false, italic = false },
        padding = 6,
        text    = {
            size   = cfg.font_size,
            font   = cfg.font_name,
            alpha  = 255,
            red    = cfg.color[1],
            green  = cfg.color[2],
            blue   = cfg.color[3],
            stroke = { width = 2, alpha = 200, red = 0, green = 0, blue = 0 },
        },
    }
    local t = texts.new('', ts)
    t:show()
    return t
end

local pool = {}
local function get_text()
    local t = table.remove(pool)
    if not t then
        t = make_text()
    else
        t:show()
    end
    return t
end

local function recycle_text(t)
    t:text('')
    t:hide()
    table.insert(pool, t)
end

-- ============================================================================
-- TOAST SYSTEM
-- ============================================================================
local toasts = {}
local MAX_TOASTS = 3

local function push_toast(label)
    local w, _ = screen_size()
    local t = get_text()
    t:size(cfg.font_size)
    t:font(cfg.font_name)
    t:text(label)
    t:color(cfg.color[1], cfg.color[2], cfg.color[3])
    t:bold(true)
    t:bg_alpha(cfg.bg_alpha)
    t:bg_visible(cfg.bg_visible)
    t:alpha(0)

    -- Start off-screen to the right, slide to cfg.x
    local start_x = cfg.x + cfg.width + 20

    local item = {
        t       = t,
        label   = label,
        state   = 'enter',
        start   = now(),
        ttl     = cfg.duration,
        target_x = cfg.x,
        x       = start_x,
        y       = cfg.y,
        alpha   = 0,
    }

    table.insert(toasts, 1, item)

    -- Trim excess
    while #toasts > MAX_TOASTS do
        local rm = table.remove(toasts)
        recycle_text(rm.t)
    end

    debug_log('Toast pushed: ' .. label)
end

-- ============================================================================
-- LAYOUT  (stack toasts vertically from cfg.y downward)
-- ============================================================================
local function layout()
    local y = cfg.y
    for _, e in ipairs(toasts) do
        e.target_y = y
        local line_h = math.floor(cfg.font_size * 1.5 + 12)
        y = y + line_h
    end
end

-- ============================================================================
-- ANIMATION UPDATE
-- ============================================================================
local function clamp_to_screen(x, y)
    local w, h = screen_size()
    if x < 4 then x = 4 end
    if x > w - 4 then x = w - 4 end
    if y < 4 then y = 4 end
    if y > h - 4 then y = h - 4 end
    return x, y
end

local function update()
    local tnow = now()

    for i = #toasts, 1, -1 do
        local e = toasts[i]

        if e.state == 'enter' then
            local dt = (tnow - e.start) * 1000.0
            local k = ease_out_cubic(dt / cfg.enter_ms)
            -- Slide in from right
            e.x = e.target_x + (cfg.width + 20) * (1 - k)
            e.alpha = math.floor(255 * k)
            e.t:alpha(e.alpha)
            if e.target_y then e.y = e.target_y end
            if dt >= cfg.enter_ms then
                e.state = 'show'
                e.start = tnow
                e.x = e.target_x
                e.t:alpha(255)
            end

        elseif e.state == 'show' then
            if (tnow - e.start) >= e.ttl then
                e.state = 'exit'
                e.start = tnow
            end

        elseif e.state == 'exit' then
            local dt = (tnow - e.start) * 1000.0
            local k = ease_in_cubic(dt / cfg.exit_ms)
            -- Slide out to the right
            e.x = e.target_x + (cfg.width + 20) * k
            e.alpha = math.floor(255 * (1 - k))
            e.t:alpha(e.alpha)
            if dt >= cfg.exit_ms or e.alpha <= 0 then
                recycle_text(e.t)
                table.remove(toasts, i)
            end
        end
    end

    -- Smooth vertical positioning & apply positions
    for _, e in ipairs(toasts) do
        if e.target_y and e.y then
            local dy = e.target_y - e.y
            e.y = e.y + dy * 0.35
        end
        local px, py = clamp_to_screen(math.floor(e.x), math.floor(e.y))
        e.t:pos(px, py)
    end
end

-- ============================================================================
-- BATTLE TARGET COMPARISON
-- ============================================================================

-- Keep only printable ASCII + space (safe for any Lua/LuaJIT version)
local function clean(s)
    if not s then return '' end
    local out = {}
    for i = 1, #s do
        local b = s:byte(i)
        if b >= 0x20 and b <= 0x7E then
            out[#out + 1] = s:sub(i, i)
        end
    end
    return table.concat(out)
end

local function trim(s)
    return s:match('^%s*(.-)%s*$') or s
end

-- Strip leading article "The " for comparison (case-insensitive)
local function strip_article(s)
    if not s then return '' end
    return s:lower():gsub('^the%s+', '')
end

local function get_battle_target_name()
    -- Try battle target first, then current target
    local bt = windower.ffxi.get_mob_by_target('bt')
    if not bt then
        bt = windower.ffxi.get_mob_by_target('t')
    end
    if bt and bt.name then
        return strip_article(trim(bt.name))
    end
    return nil
end

-- ============================================================================
-- CHAT MONITOR
-- ============================================================================
windower.register_event('incoming text', function(original, modified, original_mode, modified_mode, blocked)
    if not original or #original == 0 then return modified end

    -- Use string.find on the raw original to locate "readies" by position
    -- This works even if there are embedded control bytes around/within the text
    local lower_orig = original:lower()
    local rs, re = lower_orig:find('readies')
    if not rs then return modified end

    -- Everything before "readies" = mob name, everything after = ability
    local raw_before = original:sub(1, rs - 1)
    local raw_after  = original:sub(re + 1)

    -- Clean to printable ASCII, trim whitespace, strip trailing period and ".1"
    local mob_name = trim(clean(raw_before))
    local ability  = trim(clean(raw_after)):gsub('%.1$', ''):gsub('%.$', '')

    debug_log(('raw_before="%s" raw_after="%s"'):format(clean(raw_before), clean(raw_after)))
    debug_log(('mob="%s" ability="%s"'):format(mob_name, ability))

    if #mob_name == 0 or #ability == 0 then
        debug_log('Empty mob or ability, skipping')
        return modified
    end

    local norm_mob = strip_article(mob_name)
    local bt_name  = get_battle_target_name()

    debug_log(('Compare: mob="%s" bt="%s"'):format(norm_mob, tostring(bt_name)))

    if bt_name and norm_mob == bt_name then
        push_toast(ability)
    else
        debug_log('No match')
    end

    return modified
end)

-- ============================================================================
-- PRERENDER (drives animation)
-- ============================================================================
windower.register_event('prerender', function()
    layout()
    update()
end)

-- ============================================================================
-- COMMANDS
-- ============================================================================
windower.register_event('addon command', function(cmd, a, b)
    cmd = cmd and cmd:lower() or ''

    if cmd == 'test' then
        local label = a and (a .. (b and (' ' .. b) or '')) or 'Meteor'
        push_toast(label)
        echo('Test toast: ' .. label)

    elseif cmd == 'pos' and tonumber(a) and tonumber(b) then
        cfg.x = tonumber(a)
        cfg.y = tonumber(b)
        echo('Position set to x=' .. cfg.x .. ' y=' .. cfg.y)

    elseif cmd == 'size' and tonumber(a) then
        cfg.font_size = math.floor(tonumber(a))
        echo('Font size set to ' .. cfg.font_size)

    elseif cmd == 'font' and a then
        cfg.font_name = a
        echo('Font set to ' .. cfg.font_name)

    elseif cmd == 'duration' and tonumber(a) then
        cfg.duration = tonumber(a)
        echo('Duration set to ' .. cfg.duration .. 's')

    elseif cmd == 'color' and tonumber(a) and tonumber(b) then
        local c = b  -- third arg
        -- need to manually get the third arg
        cfg.color = { tonumber(a), tonumber(b), 255 }
        echo('Color set (use 3 values for r g b)')

    elseif cmd == 'clear' then
        for i = #toasts, 1, -1 do
            recycle_text(toasts[i].t)
            table.remove(toasts, i)
        end
        echo('Cleared all toasts')

    elseif cmd == 'save' then
        save_settings()
        echo('Settings saved')

    elseif cmd == 'reload' then
        reload_settings()
        echo('Settings reloaded from XML')

    elseif cmd == 'debug' then
        cfg.debug = not cfg.debug
        echo('Debug ' .. (cfg.debug and 'ON' or 'OFF'))

    elseif cmd == 'help' then
        echo('Commands:')
        echo('  //readies test [text]       - Show a test toast')
        echo('  //readies pos <x> <y>       - Set position')
        echo('  //readies size <px>          - Set font size')
        echo('  //readies font <name>        - Set font name')
        echo('  //readies duration <sec>     - Set display duration')
        echo('  //readies clear              - Clear all toasts')
        echo('  //readies save               - Save settings to XML')
        echo('  //readies reload             - Reload settings from XML')
        echo('  //readies debug              - Toggle debug output')

    else
        echo('Unknown command. Use //readies help')
    end
end)

-- ============================================================================
-- LIFECYCLE
-- ============================================================================
windower.register_event('load', 'login', function()
    echo('Loaded. Use //readies help for commands.')
end)

--[[
    Copyright (c) 2026, Jay Simons
    All rights reserved.

    Redistribution and use in source and binary forms, with or without
    modification, are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in the
      documentation and/or other materials provided with the distribution.
    * Neither the name of Readies nor the
      names of its contributors may be used to endorse or promote products
      derived from this software without specific prior written permission.

    THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
    ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
    WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
    DISCLAIMED. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
    DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
    (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
    LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
    ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
    (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
    SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
]]
