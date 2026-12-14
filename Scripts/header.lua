-- ============================================================================
-- PersonalWorkspace — Header & Workspace Command Controller
-- Handles dynamic greeting, quick search routing, focus mode, and grid layout
-- ============================================================================

local function trim(s)
    if not s then return '' end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

local function urlEncode(str)
    if not str then return '' end
    str = str:gsub('\n', '\r\n')
    str = str:gsub('([^%w%-_%.~])', function(c)
        return string.format('%%%02X', string.byte(c))
    end)
    return str
end

local S = 1
local function sc(v) return string.format('%.1f', v * S) end
local function initScale()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
end

function Initialize()
    initScale()
    UpdateGreeting()
    UpdateFocusVisual()
    UpdateThemeVisual()
end

function Update()
    UpdateGreeting()
    return 0
end

function UpdateGreeting()
    local hour = tonumber(os.date('%H')) or 12
    local name = trim(SKIN:GetVariable('UserName') or '')
    local suffix = (name ~= '') and (', ' .. name .. '.') or '.'

    local greeting = 'Good evening' .. suffix
    local message = 'Wrap up cleanly today.'

    if hour >= 5 and hour < 12 then
        greeting = 'Good morning' .. suffix
        message = 'Focus on one key priority.'
    elseif hour >= 12 and hour < 17 then
        greeting = 'Good afternoon' .. suffix
        message = 'Keep momentum steady.'
    elseif hour >= 17 and hour < 22 then
        greeting = 'Good evening' .. suffix
        message = 'Finish today strong and clear.'
    else
        greeting = 'Quiet focus' .. suffix
        message = 'Deep work hours.'
    end

    local dateStr = os.date('%A, %B %d, %Y')
    dateStr = dateStr:gsub(' 0(%d),', ' %1,')

    SKIN:Bang('!SetOption', 'MeterGreeting', 'Text', greeting)
    SKIN:Bang('!SetOption', 'MeterDateSub', 'Text', dateStr .. '  \183  ' .. message)
end

function UpdateFocusVisual()
    local focus = tonumber(SKIN:GetVariable('FocusMode') or '0') or 0
    if focus == 1 then
        SKIN:Bang('!SetOption', 'MeterFocusPill', 'Shape', 'Rectangle 0,0,' .. sc(78) .. ',' .. sc(30) .. ',' .. sc(9) .. ',' .. sc(9) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterFocusLabel', 'FontColor', '#Accent#')
        SKIN:Bang('!SetOption', 'MeterFocusLabel', 'Text', 'Focus: ON')
    else
        SKIN:Bang('!SetOption', 'MeterFocusPill', 'Shape', 'Rectangle 0,0,' .. sc(78) .. ',' .. sc(30) .. ',' .. sc(9) .. ',' .. sc(9) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', 'MeterFocusLabel', 'FontColor', '#TextSecondary#')
        SKIN:Bang('!SetOption', 'MeterFocusLabel', 'Text', 'Focus')
    end
end

function UpdateThemeVisual()
    local theme = SKIN:GetVariable('Theme') or 'Dark'
    if theme == 'Light' then
        SKIN:Bang('!SetOption', 'MeterThemeLabel', 'Text', 'Light')
    else
        SKIN:Bang('!SetOption', 'MeterThemeLabel', 'Text', 'Dark')
    end
end

function ToggleFocusMode()
    local focus = tonumber(SKIN:GetVariable('FocusMode') or '0') or 0
    local settingsFile = SKIN:GetVariable('SettingsFile')
    local distractionWidgets = {
        { 'PersonalWorkspace\\Widgets\\Weather', 'Weather.ini' },
        { 'PersonalWorkspace\\Widgets\\SystemMonitor', 'SystemMonitor.ini' },
        { 'PersonalWorkspace\\Widgets\\Activity', 'Activity.ini' },
        { 'PersonalWorkspace\\Widgets\\Calendar', 'Calendar.ini' },
        { 'PersonalWorkspace\\Widgets\\Developer', 'Developer.ini' },
        { 'PersonalWorkspace\\Widgets\\Notes', 'Notes.ini' },
    }
    local coreWidgets = {
        { 'PersonalWorkspace\\Widgets\\Clock', 'Clock.ini' },
        { 'PersonalWorkspace\\Widgets\\Tasks', 'Tasks.ini' },
        { 'PersonalWorkspace\\Widgets\\Pomodoro', 'Pomodoro.ini' },
    }

    if focus == 0 then
        SKIN:Bang('!WriteKeyValue', 'Variables', 'FocusMode', '1', settingsFile)
        SKIN:Bang('!SetVariable', 'FocusMode', '1')
        for _, w in ipairs(distractionWidgets) do
            SKIN:Bang('!DeactivateConfig', w[1])
        end
        for _, w in ipairs(coreWidgets) do
            SKIN:Bang('!ActivateConfig', w[1], w[2])
        end
    else
        SKIN:Bang('!WriteKeyValue', 'Variables', 'FocusMode', '0', settingsFile)
        SKIN:Bang('!SetVariable', 'FocusMode', '0')
        for _, w in ipairs(distractionWidgets) do
            SKIN:Bang('!ActivateConfig', w[1], w[2])
        end
    end

    UpdateFocusVisual()
    SKIN:Bang('!UpdateMeterGroup', 'FocusCtrl')
    SKIN:Bang('!Redraw')
end

function ToggleTheme()
    local theme = SKIN:GetVariable('Theme') or 'Dark'
    local nextTheme = (theme == 'Dark') and 'Light' or 'Dark'
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Theme', nextTheme, settingsFile)
    SKIN:Bang('!RefreshApp')
end

function CycleGlassPreset()
    local order = { 'Clear', 'Frost', 'Smoke', 'Solid' }
    local presets = {
        Clear = { glass = 76,  surface = 56,  hover = 98,  border = 82, strong = 126, sheen = 44, mid = 12 },
        Frost = { glass = 135, surface = 102, hover = 150, border = 62, strong = 105, sheen = 34, mid = 8  },
        Smoke = { glass = 184, surface = 148, hover = 194, border = 42, strong = 78,  sheen = 22, mid = 5  },
        Solid = { glass = 226, surface = 210, hover = 236, border = 26, strong = 52,  sheen = 14, mid = 2  },
    }
    local cur = SKIN:GetVariable('GlassPreset') or 'Frost'
    local nextIdx = 1
    for i, name in ipairs(order) do
        if name == cur then
            nextIdx = (i % #order) + 1
            break
        end
    end
    local nextName = order[nextIdx]
    local p = presets[nextName]
    local sf = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'GlassPreset', nextName, sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'GlassAlpha', tostring(p.glass), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'SurfaceAlpha', tostring(p.surface), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'SurfaceHoverAlpha', tostring(p.hover), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'GlassBorderAlpha', tostring(p.border), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'BorderStrongAlpha', tostring(p.strong), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'GlassSheenAlpha', tostring(p.sheen), sf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'GlassSheenMidAlpha', tostring(p.mid), sf)
    SKIN:Bang('!RefreshApp')
end

function LoadAndArrangeAll()
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'FocusMode', '0', settingsFile)
    SKIN:Bang('!SetVariable', 'FocusMode', '0')

    local widgets = {
        { 'PersonalWorkspace\\Widgets\\Clock', 'Clock.ini', SKIN:GetVariable('PosClockX'), SKIN:GetVariable('PosClockY') },
        { 'PersonalWorkspace\\Widgets\\Weather', 'Weather.ini', SKIN:GetVariable('PosWeatherX'), SKIN:GetVariable('PosWeatherY') },
        { 'PersonalWorkspace\\Widgets\\SystemMonitor', 'SystemMonitor.ini', SKIN:GetVariable('PosSysMonX'), SKIN:GetVariable('PosSysMonY') },
        { 'PersonalWorkspace\\Widgets\\Activity', 'Activity.ini', SKIN:GetVariable('PosActivityX'), SKIN:GetVariable('PosActivityY') },
        { 'PersonalWorkspace\\Widgets\\Pomodoro', 'Pomodoro.ini', SKIN:GetVariable('PosPomodoroX'), SKIN:GetVariable('PosPomodoroY') },
        { 'PersonalWorkspace\\Widgets\\Tasks', 'Tasks.ini', SKIN:GetVariable('PosTasksX'), SKIN:GetVariable('PosTasksY') },
        { 'PersonalWorkspace\\Widgets\\Developer', 'Developer.ini', SKIN:GetVariable('PosDevX'), SKIN:GetVariable('PosDevY') },
        { 'PersonalWorkspace\\Widgets\\Calendar', 'Calendar.ini', SKIN:GetVariable('PosCalendarX'), SKIN:GetVariable('PosCalendarY') },
        { 'PersonalWorkspace\\Widgets\\Notes', 'Notes.ini', SKIN:GetVariable('PosNotesX'), SKIN:GetVariable('PosNotesY') },
    }

    SKIN:Bang('!Move', SKIN:GetVariable('PosHeaderX'), SKIN:GetVariable('PosHeaderY'))
    for _, w in ipairs(widgets) do
        SKIN:Bang('!ActivateConfig', w[1], w[2])
        SKIN:Bang('!Move', w[3], w[4], w[1])
    end

    UpdateFocusVisual()
    SKIN:Bang('!UpdateMeterGroup', 'FocusCtrl')
    SKIN:Bang('!Redraw')
end

function HandleSearch(rawQuery)
    local q = trim(rawQuery)
    if q == '' then return end

    local lower = q:lower()
    if lower:match('^https?://') then
        SKIN:Bang('"' .. q .. '"')
        return
    end
    if q:match('^[A-Za-z]:\\') then
        SKIN:Bang('"' .. q .. '"')
        return
    end

    local ghQuery = q:match('^[Gg][Hh]%s+(.+)$')
    if ghQuery then
        local base = SKIN:GetVariable('GitHubSearchUrl') or 'https://github.com/search?q='
        SKIN:Bang('"' .. base .. urlEncode(ghQuery) .. '"')
        return
    end

    local ytQuery = q:match('^[Yy][Tt]%s+(.+)$')
    if ytQuery then
        SKIN:Bang('"https://www.youtube.com/results?search_query=' .. urlEncode(ytQuery) .. '"')
        return
    end

    local gQuery = q:match('^[Gg]%s+(.+)$') or q
    local base = SKIN:GetVariable('SearchEngineUrl') or 'https://www.google.com/search?q='
    SKIN:Bang('"' .. base .. urlEncode(gQuery) .. '"')
end
