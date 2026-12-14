-- ============================================================================
-- PersonalWorkspace — Live Glassmorphism Studio (css.glass-style Controller)
-- Adjusts Opacity, Outline, Sheen, Presets, and Theme live across all widgets
-- ============================================================================

local PRESETS = {
    Clear = { glass = 76,  surface = 56,  hover = 98,  border = 82, strong = 126, sheen = 44, mid = 12 },
    Frost = { glass = 135, surface = 102, hover = 150, border = 62, strong = 105, sheen = 34, mid = 8  },
    Smoke = { glass = 184, surface = 148, hover = 194, border = 42, strong = 78,  sheen = 22, mid = 5  },
    Solid = { glass = 226, surface = 210, hover = 236, border = 26, strong = 52,  sheen = 14, mid = 2  },
}

local WIDGET_CONFIGS = {
    'PersonalWorkspace',
    'PersonalWorkspace\\Widgets\\Clock',
    'PersonalWorkspace\\Widgets\\Weather',
    'PersonalWorkspace\\Widgets\\SystemMonitor',
    'PersonalWorkspace\\Widgets\\Activity',
    'PersonalWorkspace\\Widgets\\Pomodoro',
    'PersonalWorkspace\\Widgets\\Tasks',
    'PersonalWorkspace\\Widgets\\Developer',
    'PersonalWorkspace\\Widgets\\Calendar',
    'PersonalWorkspace\\Widgets\\Notes',
}

local S = 1
local BAR_W = 236
local function sc(v) return string.format('%.1f', v * S) end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function alphaToPct(a)
    return math.floor(((a or 0) / 255) * 100 + 0.5)
end

local function pctToAlpha(p)
    return math.floor((clamp(p, 0, 100) / 100) * 255 + 0.5)
end

local function writeSetting(key, val)
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', key, tostring(val), settingsFile)
    SKIN:Bang('!SetVariable', key, tostring(val))
end

local function refreshAllWorkspaceWidgets()
    for _, cfg in ipairs(WIDGET_CONFIGS) do
        SKIN:Bang('!Refresh', cfg)
    end
    SKIN:Bang('!Refresh')
end

local function stylePresetPill(btn, lbl, isActive)
    if isActive then
        SKIN:Bang('!SetOption', btn, 'Shape',
            'Rectangle 0,0,' .. sc(70) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', lbl, 'FontColor', '#Accent#')
    else
        SKIN:Bang('!SetOption', btn, 'Shape',
            'Rectangle 0,0,' .. sc(70) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', lbl, 'FontColor', '#TextSecondary#')
    end
end

local function setSliderBar(meter, ratio)
    local r = clamp(ratio, 0, 1)
    local maxW = BAR_W * S
    local fillW = math.max(6 * S, math.floor(maxW * r + 0.5))
    SKIN:Bang('!SetOption', meter, 'Shape',
        'Rectangle 0,0,' .. string.format('%.1f', maxW) .. ',' .. sc(6) .. ',' .. sc(3) .. ',' .. sc(3) .. ' | Fill Color #TrackFill# | StrokeWidth 0')
    SKIN:Bang('!SetOption', meter, 'Shape2',
        'Rectangle 0,0,' .. string.format('%.1f', fillW) .. ',' .. sc(6) .. ',' .. sc(3) .. ',' .. sc(3) .. ' | Fill Color #Accent# | StrokeWidth 0')
end

function Render()
    local preset = SKIN:GetVariable('GlassPreset') or 'Frost'
    local gAlpha = tonumber(SKIN:GetVariable('GlassAlpha')) or 135
    local bAlpha = tonumber(SKIN:GetVariable('GlassBorderAlpha')) or 62
    local sAlpha = tonumber(SKIN:GetVariable('GlassSheenAlpha')) or 34
    local theme  = SKIN:GetVariable('Theme') or 'Dark'

    stylePresetPill('MeterPreClear', 'MeterPreClearLbl', preset == 'Clear')
    stylePresetPill('MeterPreFrost', 'MeterPreFrostLbl', preset == 'Frost')
    stylePresetPill('MeterPreSmoke', 'MeterPreSmokeLbl', preset == 'Smoke')
    stylePresetPill('MeterPreSolid', 'MeterPreSolidLbl', preset == 'Solid')

    local opacityPct = alphaToPct(gAlpha)
    local outlinePct = alphaToPct(bAlpha)
    local sheenPct   = alphaToPct(sAlpha)
    local scaleGlob  = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1.0
    local sizePct    = math.floor(scaleGlob * 100 + 0.5)

    SKIN:Bang('!SetOption', 'MeterOpacityVal', 'Text', tostring(opacityPct) .. '%')
    SKIN:Bang('!SetOption', 'MeterOutlineVal', 'Text', tostring(outlinePct) .. '%')
    SKIN:Bang('!SetOption', 'MeterSheenVal',   'Text', tostring(sheenPct) .. '%')
    SKIN:Bang('!SetOption', 'MeterSizeVal',    'Text', tostring(sizePct) .. '%')

    setSliderBar('MeterOpacityBar', (opacityPct - 10) / 85)
    setSliderBar('MeterOutlineBar', (outlinePct - 5) / 55)
    setSliderBar('MeterSheenBar',   sheenPct / 35)
    setSliderBar('MeterSizeBar',    (sizePct - 65) / 60)

    -- Theme pills
    if theme == 'Dark' then
        SKIN:Bang('!SetOption', 'MeterThemeDarkBtn', 'Shape', 'Rectangle 0,0,' .. sc(104) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterThemeDarkLbl', 'FontColor', '#Accent#')
        SKIN:Bang('!SetOption', 'MeterThemeLightBtn', 'Shape', 'Rectangle 0,0,' .. sc(104) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', 'MeterThemeLightLbl', 'FontColor', '#TextSecondary#')
    else
        SKIN:Bang('!SetOption', 'MeterThemeDarkBtn', 'Shape', 'Rectangle 0,0,' .. sc(104) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', 'MeterThemeDarkLbl', 'FontColor', '#TextSecondary#')
        SKIN:Bang('!SetOption', 'MeterThemeLightBtn', 'Shape', 'Rectangle 0,0,' .. sc(104) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterThemeLightLbl', 'FontColor', '#Accent#')
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
    Render()
end

function Update()
    return 0
end

function ApplyPreset(name)
    local p = PRESETS[name]
    if not p then return end
    writeSetting('GlassPreset', name)
    writeSetting('GlassAlpha', p.glass)
    writeSetting('SurfaceAlpha', p.surface)
    writeSetting('SurfaceHoverAlpha', p.hover)
    writeSetting('GlassBorderAlpha', p.border)
    writeSetting('BorderStrongAlpha', p.strong)
    writeSetting('GlassSheenAlpha', p.sheen)
    writeSetting('GlassSheenMidAlpha', p.mid)
    refreshAllWorkspaceWidgets()
end

function StepOpacity(deltaPct)
    local cur = alphaToPct(tonumber(SKIN:GetVariable('GlassAlpha')) or 135)
    local nextPct = clamp(cur + deltaPct, 10, 95)
    local gAlpha = pctToAlpha(nextPct)
    local sAlpha = clamp(math.floor(gAlpha * 0.76 + 0.5), 24, 225)
    local hAlpha = clamp(sAlpha + 46, 56, 245)

    writeSetting('GlassPreset', 'Custom')
    writeSetting('GlassAlpha', gAlpha)
    writeSetting('SurfaceAlpha', sAlpha)
    writeSetting('SurfaceHoverAlpha', hAlpha)
    refreshAllWorkspaceWidgets()
end

function StepOutline(deltaPct)
    local cur = alphaToPct(tonumber(SKIN:GetVariable('GlassBorderAlpha')) or 62)
    local nextPct = clamp(cur + deltaPct, 5, 60)
    local bAlpha = pctToAlpha(nextPct)
    local strongAlpha = clamp(bAlpha + 44, 38, 210)

    writeSetting('GlassPreset', 'Custom')
    writeSetting('GlassBorderAlpha', bAlpha)
    writeSetting('BorderStrongAlpha', strongAlpha)
    refreshAllWorkspaceWidgets()
end

function StepSheen(deltaPct)
    local cur = alphaToPct(tonumber(SKIN:GetVariable('GlassSheenAlpha')) or 34)
    local nextPct = clamp(cur + deltaPct, 0, 35)
    local sAlpha = pctToAlpha(nextPct)
    local midAlpha = math.floor(sAlpha * 0.25 + 0.5)

    writeSetting('GlassPreset', 'Custom')
    writeSetting('GlassSheenAlpha', sAlpha)
    writeSetting('GlassSheenMidAlpha', midAlpha)
    refreshAllWorkspaceWidgets()
end

function SetTheme(themeName)
    writeSetting('Theme', themeName)
    refreshAllWorkspaceWidgets()
end

function StepSize(delta)
    local cur = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1.0
    local nextVal = clamp(math.floor((cur + delta) * 100 + 0.5) / 100, 0.65, 1.25)
    writeSetting('ScaleGlobal', string.format('%.2f', nextVal))
    refreshAllWorkspaceWidgets()
end

function ResetAll()
    writeSetting('ScaleGlobal', '1.00')
    local keys = {
        'ScaleHeader','ScaleClock','ScaleWeather','ScaleSysMon','ScaleActivity',
        'ScalePomodoro','ScaleTasks','ScaleDeveloper','ScaleCalendar','ScaleNotes','ScaleGlassStudio'
    }
    for _, k in ipairs(keys) do
        writeSetting(k, '1.00')
    end
    ApplyPreset('Frost')
end
