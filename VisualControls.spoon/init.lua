--- === VisualControls ===
---
--- macOS Control Center visual controls for Temperature, Color, and Brightness.
---
--- Download: https://github.com/CameronEgb/VisualControls.spoon

local obj = {}
obj.__index = obj

-- Metadata
obj.name = "VisualControls"
obj.version = "1.0.0"
obj.author = "Cameron Egbert"
obj.homepage = "https://github.com/CameronEgb/VisualControls.spoon"
obj.license = "MIT"

-- Configuration (macOS Control Center 2-Tier Double-Background Card Aesthetic)
obj.panelWidth = 356   -- Outer background width
obj.outerPadding = 11  -- Outer backdrop margin
obj.innerPadding = 11  -- Hugging card padding
obj.padding = obj.outerPadding + obj.innerPadding -- Total offset 22px for track start
obj.sliderH = 20  -- 20px track height
obj.thumbS = 20   -- 20px thumb diameter (flush with track)
obj.labelHeight = 18
obj.labelGap = 7  -- 7px gap between label and track
obj.textSize = 12 -- 12pt font size
obj.gapBetween = 16
obj.outerRadius = 22
obj.cardRadius = 14

function obj:getTrackY(i)
    return self.padding + self.labelHeight + self.labelGap + (i - 1) * (self.sliderH + self.labelHeight + self.labelGap + self.gapBetween)
end

function obj:getPanelHeight()
    return self:getTrackY(3) + self.sliderH + self.padding
end

obj.colors = {
    outerBG     = {white = 0.08, alpha = 0.95}, -- Darker back background (#141414)
    outerBorder = {white = 1, alpha = 0.18},    -- 1.25px border line
    cardBG      = {white = 0.16, alpha = 0.98}, -- Inner elevated card (#282828)
    cardBorder  = {white = 1, alpha = 0.14},    -- 1.25px inner card border line
    trackBG     = {red = 0.35, green = 0.35, blue = 0.37, alpha = 0.5}, -- Unfilled track gray (#5A5A5E)
    trackFill   = {white = 1, alpha = 1},
    thumb       = {white = 1, alpha = 1},
    labelColor  = {white = 1, alpha = 0.9}
}

-- Auto-detect Spoon path and bundled filter-control binary
local spoonScriptPath = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or ""
local bundledFilterPath = spoonScriptPath .. "bin/filter-control"

if hs.fs.attributes(bundledFilterPath) then
    obj.filterBin = bundledFilterPath
else
    obj.filterBin = os.getenv("HOME") .. "/.local/bin/filter-control"
end

if hs.fs.attributes("/opt/homebrew/bin/nightlight") then
    obj.nightlightPath = "/opt/homebrew/bin/nightlight"
elseif hs.fs.attributes("/usr/local/bin/nightlight") then
    obj.nightlightPath = "/usr/local/bin/nightlight"
else
    obj.nightlightPath = "nightlight"
end

-- State
obj.canvas = nil
obj.isShowing = false
obj.nsValue = 0 -- Default neutral (0 on right to 100 warmth on left)
obj.brightnessValue = 100 -- Default
obj.isDragging = false
obj.activeSlider = nil
obj.dragTap = nil
obj.clickWatcher = nil

local function run(cmd, callback)
    hs.task.new("/bin/bash", function(exitCode, stdOut, stdErr)
        if callback then callback(stdOut) end
    end, {"-c", cmd}):start()
end

local lastNSTime = 0
local function setNightShiftTemp(val, force)
    val = math.max(0, math.min(100, math.floor(val + 0.5)))
    obj.nsValue = val

    local now = hs.timer.absoluteTime()
    if not force and (now - lastNSTime) / 1e6 < 60 then
        return
    end
    lastNSTime = now

    if val <= 2 then
        run(obj.nightlightPath .. " off")
    else
        run(obj.nightlightPath .. " on && " .. obj.nightlightPath .. " temp " .. val)
    end
end

local lastFITime = 0
local function setFilterIntensity(val, force)
    val = math.max(0, math.min(1, val))
    _G.previousIntensity = val

    local now = hs.timer.absoluteTime()
    if not force and (now - lastFITime) / 1e6 < 40 then
        return
    end
    lastFITime = now

    run(obj.filterBin .. " " .. string.format("%.2f", val))
end

local function getSystemBrightness()
    local b = hs.brightness.get()
    if b and type(b) == "number" then return b end
    local main = hs.screen.mainScreen()
    if main then
        local sb = main:getBrightness()
        if sb and type(sb) == "number" then return sb * 100 end
    end
    return 50
end

local lastBrightnessSetTime = 0
local function setSystemBrightness(val, force)
    val = math.max(0, math.min(100, val))
    obj.brightnessValue = val

    local now = hs.timer.absoluteTime()
    if not force and (now - lastBrightnessSetTime) / 1e6 < 30 then
        return
    end
    lastBrightnessSetTime = now

    local intVal = math.floor(val + 0.5)
    pcall(function() hs.brightness.set(intVal) end)
    pcall(function()
        for _, s in ipairs(hs.screen.allScreens()) do
            if s.setBrightness then
                s:setBrightness(val / 100)
            end
        end
    end)
end

function obj:createLightbulbIcon()
    local c = hs.canvas.new({x = 0, y = 0, w = 18, h = 18})
    -- 1. Main lightbulb glass dome
    c[1] = {
        type = "circle",
        action = "fill",
        fillColor = {white = 1, alpha = 1},
        center = {x = 9, y = 6.5},
        radius = 5.2
    }
    -- 2. Tapered neck
    c[2] = {
        type = "rectangle",
        action = "fill",
        fillColor = {white = 1, alpha = 1},
        frame = {x = 6.5, y = 8.2, w = 5, h = 5.2},
        roundedRectRadii = {xRadius = 1.2, yRadius = 1.2}
    }
    -- 3. Screw base cap
    c[3] = {
        type = "rectangle",
        action = "fill",
        fillColor = {white = 1, alpha = 1},
        frame = {x = 7.25, y = 13.2, w = 3.5, h = 2.2},
        roundedRectRadii = {xRadius = 0.6, yRadius = 0.6}
    }
    -- 4. Bottom contact point
    c[4] = {
        type = "rectangle",
        action = "fill",
        fillColor = {white = 1, alpha = 1},
        frame = {x = 8, y = 15.4, w = 2, h = 1.2},
        roundedRectRadii = {xRadius = 0.5, yRadius = 0.5}
    }

    local img = c:imageFromCanvas()
    c:delete()
    if img then
        img:template(true)
    end
    return img
end

function obj:setupWindowSwitcher()
    self.switcherFilter = hs.window.filter.new()
    self.switcherFilter:setOverrideFilter({
        visible = true,
        activeApplication = true
    })
    
    local uiPrefs = {
        showThumbnails = true,
        thumbnailSize = 256,
        showSelectedThumbnail = false,
        backgroundColor = {0.05, 0.05, 0.05, 0.9},
        highlightColor = {0.2, 0.2, 0.2, 0.8},
        fontName = ".AppleSystemUIFont",
        textSize = 14,
        textColor = {1, 1, 1, 1}
    }
    
    self.switcher = hs.window.switcher.new(self.switcherFilter, uiPrefs)
    
    hs.hotkey.bind('alt', 'tab', function()
        self.switcher:next()
    end)
    
    hs.hotkey.bind({'alt', 'shift'}, 'tab', function()
        self.switcher:previous()
    end)
end

function obj:init()
    if self.menubar then
        pcall(function() self.menubar:delete() end)
        self.menubar = nil
    end
    if self.canvas then
        pcall(function() self.canvas:delete() end)
        self.canvas = nil
    end
    if self.dismissTimer then
        pcall(function() self.dismissTimer:stop() end)
        self.dismissTimer = nil
    end
    if self.clickWatcher then
        pcall(function() self.clickWatcher:stop() end)
        self.clickWatcher = nil
    end
    if self.dragTap then
        pcall(function() self.dragTap:stop() end)
        self.dragTap = nil
    end

    self.menubar = hs.menubar.new()
    local icon = self:createLightbulbIcon()
    if icon then
        self.menubar:setIcon(icon)
        self.menubar:setTitle(nil)
    else
        self.menubar:setTitle("💡")
    end
    self.menubar:setClickCallback(function() self:toggle() end)
    
    self.panelHeight = self:getPanelHeight()
    self.canvas = hs.canvas.new({x = 0, y = 0, w = self.panelWidth, h = self.panelHeight})
    self.canvas:level(hs.canvas.windowLevels.popUpMenu)
    self.canvas:behavior({hs.canvas.windowBehaviors.canJoinAllSpaces, hs.canvas.windowBehaviors.ignoresCycle})
    self.canvas:canvasMouseEvents(true, false, true, false)
    
    self.canvas:mouseCallback(function(canvas, event, id, x, y)
        if event == "mouseDown" then
            local tw = self.panelWidth - (self.padding * 2)
            local p = math.max(0, math.min(1, (x - self.padding) / tw))
            
            local y1 = self:getTrackY(1)
            local y2 = self:getTrackY(2)
            local y3 = self:getTrackY(3)

            if y >= y1 - 10 and y <= y1 + self.sliderH + 10 then
                -- Left (p=0) -> Warmest (100), Right (p=1) -> Neutral (0)
                setNightShiftTemp((1.0 - p) * 100, true)
                self:draw()
                self:startDrag("ns")
            elseif y >= y2 - 10 and y <= y2 + self.sliderH + 10 then
                -- Left (p=0) -> 1.0 Filter, Right (p=1) -> 0.0 Filter
                setFilterIntensity(1.0 - p, true)
                self:draw()
                self:startDrag("fi")
            elseif y >= y3 - 10 and y <= y3 + self.sliderH + 10 then
                -- Left (p=0) -> 0% Brightness, Right (p=1) -> 100% Brightness
                setSystemBrightness(p * 100, true)
                self:draw()
                self:startDrag("br")
            end
        end
    end)
    
    -- Initial sync
    self:syncWithSystem()
    self:draw()
    
    -- Setup Option+Tab window switcher
    self:setupWindowSwitcher()
    return self
end

function obj:syncWithSystem()
    run(self.nightlightPath .. " status", function(statusOut)
        if statusOut and statusOut:find("off") then
            self.nsValue = 0
            if self.isShowing then self:draw() end
        else
            run(self.nightlightPath .. " temp", function(out)
                local val = tonumber(out)
                if val then
                    self.nsValue = math.min(100, math.max(0, val))
                    if self.isShowing then self:draw() end
                end
            end)
        end
    end)
    self.brightnessValue = getSystemBrightness()
end

function obj:startDrag(slider)
    self.activeSlider = slider
    self.isDragging = true
    self.dragTap = hs.eventtap.new({hs.eventtap.event.types.leftMouseDragged, hs.eventtap.event.types.leftMouseUp}, function(event)
        if event:getType() == hs.eventtap.event.types.leftMouseUp then
            self:stopDrag()
            return false
        end
        local mousePos = hs.mouse.absolutePosition()
        local canvasFrame = self.canvas:frame()
        local localX = mousePos.x - canvasFrame.x
        local tw = self.panelWidth - (self.padding * 2)
        local p = math.max(0, math.min(1, (localX - self.padding) / tw))
        
        if self.activeSlider == "ns" then
            setNightShiftTemp((1.0 - p) * 100, false)
        elseif self.activeSlider == "fi" then
            setFilterIntensity(1.0 - p, false)
        elseif self.activeSlider == "br" then
            setSystemBrightness(p * 100, false)
        end
        self:draw()
        return false
    end)
    self.dragTap:start()
end

function obj:stopDrag()
    if self.activeSlider == "br" and self.brightnessValue then
        setSystemBrightness(self.brightnessValue, true)
    elseif self.activeSlider == "ns" and self.nsValue then
        setNightShiftTemp(self.nsValue, true)
    elseif self.activeSlider == "fi" and _G.previousIntensity then
        setFilterIntensity(_G.previousIntensity, true)
    end
    if self.dragTap then self.dragTap:stop() self.dragTap = nil end
    self.isDragging = false
    self.activeSlider = nil
end

function obj:draw()
    local tw = self.panelWidth - (self.padding * 2)
    
    -- Temperature: Left (p=0.0) = Warmest 100, Right (p=1.0) = Neutral 0 (nightlight off)
    local nsRatio = math.max(0, math.min(1, (tonumber(self.nsValue) or 0) / 100))
    local nsP = 1.0 - nsRatio

    -- Color: Left (p=0.0) = 1.0 Filter, Right (p=1.0) = 0.0 Filter
    local fiRatio = math.max(0, math.min(1, tonumber(_G.previousIntensity) or 0.0))
    local fiP = 1.0 - fiRatio

    -- Brightness: Left (p=0.0) = 0% Brightness, Right (p=1.0) = 100% Brightness
    local brRatio = math.max(0, math.min(1, (tonumber(self.brightnessValue) or 100) / 100))
    local brP = brRatio
    
    local trackR = self.sliderH / 2
    local thumbR = self.thumbS / 2
    local usableW = tw - self.thumbS
    
    local elements = {}

    -- Layer 1: Outer Popover Window Backdrop Panel
    elements[1] = {
        type = "rectangle",
        action = "fillAndStroke",
        fillColor = obj.colors.outerBG,
        strokeColor = obj.colors.outerBorder,
        strokeWidth = 1.25,
        roundedRectRadii = {xRadius = self.outerRadius, yRadius = self.outerRadius},
        shadow = {blurRadius = 16, color = {black = 0.5}, offset = {h = 4, w = 0}}
    }

    -- Layer 2: Inner Elevated Card Container (Double Background Card)
    elements[2] = {
        type = "rectangle",
        action = "fillAndStroke",
        fillColor = obj.colors.cardBG,
        strokeColor = obj.colors.cardBorder,
        strokeWidth = 1.25,
        frame = {
            x = self.outerPadding,
            y = self.outerPadding,
            w = self.panelWidth - (self.outerPadding * 2),
            h = self.panelHeight - (self.outerPadding * 2)
        },
        roundedRectRadii = {xRadius = self.cardRadius, yRadius = self.cardRadius},
        shadow = {blurRadius = 6, color = {black = 0.3}, offset = {h = 2, w = 0}}
    }
    
    local elemIdx = 3
    local function addSlider(labelText, iconType, p, i)
        local trackY = self:getTrackY(i)

        -- Plain Text Label above track
        elements[elemIdx] = {
            type = "text",
            text = labelText,
            frame = {x = self.padding + 2, y = trackY - self.labelHeight - self.labelGap, w = 200, h = self.labelHeight},
            textColor = obj.colors.labelColor,
            textSize = self.textSize,
            textFont = ".AppleSystemUIFontBold"
        }
        elemIdx = elemIdx + 1

        -- Track Unfilled BG (#5A5A5E style gray, 20px height)
        elements[elemIdx] = {
            type = "rectangle",
            action = "fill",
            fillColor = obj.colors.trackBG,
            frame = {x = self.padding, y = trackY, w = tw, h = self.sliderH},
            roundedRectRadii = {xRadius = trackR, yRadius = trackR}
        }
        elemIdx = elemIdx + 1

        -- Track Fill (White, 20px height - ends exactly at knob position p)
        local fillW = (p > 0) and math.max(self.sliderH, p * tw) or 0
        elements[elemIdx] = {
            type = "rectangle",
            action = "fill",
            fillColor = obj.colors.trackFill,
            frame = {x = self.padding, y = trackY, w = fillW, h = self.sliderH},
            roundedRectRadii = {xRadius = trackR, yRadius = trackR}
        }
        elemIdx = elemIdx + 1

        -- Inset Vector Icon inside track (left side)
        local iconColor = (p > 0.12) and {black = 0.45, alpha = 0.9} or {white = 0.55, alpha = 0.9}
        local iconX = self.padding + 13
        local iconY = trackY + (self.sliderH / 2)

        if iconType == "moon" then
            elements[elemIdx] = {
                type = "circle",
                action = "stroke",
                strokeColor = iconColor,
                strokeWidth = 1.5,
                center = {x = iconX - 1, y = iconY},
                radius = 4.0
            }
            elemIdx = elemIdx + 1
            local bgCutout = (p > 0.12) and obj.colors.trackFill or obj.colors.trackBG
            elements[elemIdx] = {
                type = "circle",
                action = "fill",
                fillColor = bgCutout,
                center = {x = iconX + 1.5, y = iconY - 1.2},
                radius = 3.3
            }
            elemIdx = elemIdx + 1
        elseif iconType == "eye" then
            elements[elemIdx] = {
                type = "oval",
                action = "stroke",
                strokeColor = iconColor,
                strokeWidth = 1.5,
                frame = {x = iconX - 5, y = iconY - 3.0, w = 10, h = 6.0}
            }
            elemIdx = elemIdx + 1
            elements[elemIdx] = {
                type = "circle",
                action = "fill",
                fillColor = iconColor,
                center = {x = iconX, y = iconY},
                radius = 1.5
            }
            elemIdx = elemIdx + 1
        elseif iconType == "sun" then
            elements[elemIdx] = {
                type = "circle",
                action = "stroke",
                strokeColor = iconColor,
                strokeWidth = 1.5,
                center = {x = iconX, y = iconY},
                radius = 2.6
            }
            elemIdx = elemIdx + 1
            local rays = {
                { {x = iconX, y = iconY - 3.8}, {x = iconX, y = iconY - 5.4} },
                { {x = iconX, y = iconY + 3.8}, {x = iconX, y = iconY + 5.4} },
                { {x = iconX - 3.8, y = iconY}, {x = iconX - 5.4, y = iconY} },
                { {x = iconX + 3.8, y = iconY}, {x = iconX + 5.4, y = iconY} }
            }
            for _, r in ipairs(rays) do
                elements[elemIdx] = {
                    type = "segments",
                    action = "stroke",
                    strokeColor = iconColor,
                    strokeWidth = 1.5,
                    coordinates = { r[1], r[2] }
                }
                elemIdx = elemIdx + 1
            end
        end

        -- Thumb (20px diameter, flush top/bottom with track)
        local thumbX = self.padding + (p * usableW)
        local thumbY = trackY
        elements[elemIdx] = {
            type = "rectangle",
            action = "fill",
            fillColor = obj.colors.thumb,
            frame = {x = thumbX, y = thumbY, w = self.thumbS, h = self.thumbS},
            roundedRectRadii = {xRadius = thumbR, yRadius = thumbR},
            shadow = {blurRadius = 2, color = {black = 0.15}, offset = {h = 1, w = 0}}
        }
        elemIdx = elemIdx + 1
    end

    addSlider("Temperature", "moon", nsP, 1)
    addSlider("Color", "eye", fiP, 2)
    addSlider("Brightness", "sun", brP, 3)

    for i, el in ipairs(elements) do self.canvas[i] = el end
end

function obj:show()
    local frame = self.menubar:frame()
    if frame then
        self.canvas:topLeft({ x = frame.x - (self.panelWidth / 2) + (frame.w / 2), y = frame.y + frame.h + 5 })
    end
    self:syncWithSystem()
    self.canvas:show()
    self.isShowing = true

    if self.clickWatcher then self.clickWatcher:stop() end
    self.clickWatcher = hs.eventtap.new({hs.eventtap.event.types.leftMouseDown}, function(event)
        if not self.isShowing or self.isDragging then return false end
        local m = hs.mouse.absolutePosition()
        local cf = self.canvas:frame()
        local mf = self.menubar and self.menubar:frame()
        
        local insideCanvas = (m.x >= cf.x and m.x <= cf.x + cf.w and m.y >= cf.y and m.y <= cf.y + cf.h)
        local insideMenubar = (mf and m.x >= mf.x - 10 and m.x <= mf.x + mf.w + 10 and m.y >= mf.y - 5 and m.y <= mf.y + mf.h + 10)
        
        if not insideCanvas and not insideMenubar then
            self:hide()
        end
        return false
    end)
    self.clickWatcher:start()
end

function obj:hide()
    self:stopDrag()
    if self.clickWatcher then
        self.clickWatcher:stop()
        self.clickWatcher = nil
    end
    if self.dismissTimer then
        self.dismissTimer:stop()
        self.dismissTimer = nil
    end
    self.canvas:hide()
    self.isShowing = false
end

function obj:toggle() if self.isShowing then self:hide() else self:show() end end

return obj
