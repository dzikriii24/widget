-- ============================================================================
-- PersonalWorkspace — Analog + Digital Clock Controller
-- Smooth trigonometric analog hands + 12H/24H digital readout & seconds toggle
-- ============================================================================

local S = 1
local function sc(v) return string.format('%.1f', v * S) end
local CX = 44
local CY = 44

local function handCoords(angleDeg, lenFront, lenBack)
    local rad = math.rad(angleDeg - 90)
    local cosA = math.cos(rad)
    local sinA = math.sin(rad)
    local cx, cy = CX * S, CY * S
    local x1 = cx - cosA * ((lenBack or 0) * S)
    local y1 = cy - sinA * ((lenBack or 0) * S)
    local x2 = cx + cosA * (lenFront * S)
    local y2 = cy + sinA * (lenFront * S)
    return string.format('%.1f,%.1f,%.1f,%.1f', x1, y1, x2, y2)
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
    UpdateClock()
end

function Update()
    UpdateClock()
    return 0
end

function UpdateClock()
    local is24 = tonumber(SKIN:GetVariable('Clock24Hour') or '1') or 1
    local showSec = tonumber(SKIN:GetVariable('ClockShowSeconds') or '0') or 0

    local t = os.date('*t')
    local h24 = t.hour or 0
    local min = t.min or 0
    local sec = t.sec or 0

    -- Smooth analog hand angles
    local hourAngle = ((h24 % 12) + min / 60 + sec / 3600) * 30
    local minAngle  = (min + sec / 60) * 6
    local secAngle  = sec * 6

    local hourLine = handCoords(hourAngle, 22, 4)
    local minLine  = handCoords(minAngle, 32, 5)

    SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape',
        'Line ' .. hourLine .. ' | StrokeWidth ' .. sc(2.8) .. ' | Stroke Color #TextPrimary# | StrokeStartCap Round | StrokeEndCap Round')
    SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape2',
        'Line ' .. minLine .. ' | StrokeWidth ' .. sc(1.9) .. ' | Stroke Color #TextPrimary# | StrokeStartCap Round | StrokeEndCap Round')

    if showSec == 1 then
        local secLine = handCoords(secAngle, 35, 9)
        SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape3',
            'Line ' .. secLine .. ' | StrokeWidth ' .. sc(1.2) .. ' | Stroke Color #Accent# | StrokeStartCap Round | StrokeEndCap Round')
    else
        SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape3', 'Ellipse ' .. sc(CX) .. ',' .. sc(CY) .. ',0,0 | StrokeWidth 0')
    end

    SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape4',
        'Ellipse ' .. sc(CX) .. ',' .. sc(CY) .. ',' .. sc(3.2) .. ',' .. sc(3.2) .. ' | Fill Color #Accent# | StrokeWidth 0')
    SKIN:Bang('!SetOption', 'MeterDialHands', 'Shape5',
        'Ellipse ' .. sc(CX) .. ',' .. sc(CY) .. ',' .. sc(1.2) .. ',' .. sc(1.2) .. ' | Fill Color #BgCanvas# | StrokeWidth 0')

    -- Digital readout below analog dial
    local digitalStr
    if is24 == 1 then
        if showSec == 1 then
            digitalStr = string.format('%02d:%02d:%02d', h24, min, sec)
        else
            digitalStr = string.format('%02d:%02d', h24, min)
        end
    else
        local h12 = h24 % 12
        if h12 == 0 then h12 = 12 end
        local ampm = (h24 >= 12) and 'PM' or 'AM'
        if showSec == 1 then
            digitalStr = string.format('%d:%02d:%02d %s', h12, min, sec, ampm)
        else
            digitalStr = string.format('%d:%02d %s', h12, min, ampm)
        end
    end

    local dayName = os.date('%A')
    local dateLine = os.date('%B %d, %Y'):gsub(' 0(%d),', ' %1,')

    SKIN:Bang('!SetOption', 'MeterDigital', 'Text', digitalStr)
    SKIN:Bang('!SetOption', 'MeterDayDate', 'Text', dayName .. '  \183  ' .. dateLine)

    -- Format toggle pill states
    SKIN:Bang('!SetOption', 'MeterFmtLabel', 'Text', (is24 == 1) and '24H' or '12H')
    if showSec == 1 then
        SKIN:Bang('!SetOption', 'MeterSecBtn', 'Shape', 'Rectangle 0,0,' .. sc(38) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterSecLabel', 'FontColor', '#Accent#')
    else
        SKIN:Bang('!SetOption', 'MeterSecBtn', 'Shape', 'Rectangle 0,0,' .. sc(38) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', 'MeterSecLabel', 'FontColor', '#TextMuted#')
    end
end

function Toggle24Hour()
    local is24 = tonumber(SKIN:GetVariable('Clock24Hour') or '1') or 1
    local nextVal = (is24 == 1) and '0' or '1'
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Clock24Hour', nextVal, settingsFile)
    SKIN:Bang('!SetVariable', 'Clock24Hour', nextVal)
    UpdateClock()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function ToggleSeconds()
    local showSec = tonumber(SKIN:GetVariable('ClockShowSeconds') or '0') or 0
    local nextVal = (showSec == 1) and '0' or '1'
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'ClockShowSeconds', nextVal, settingsFile)
    SKIN:Bang('!SetVariable', 'ClockShowSeconds', nextVal)
    UpdateClock()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end
