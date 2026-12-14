-- ============================================================================
-- PersonalWorkspace — Focus / Pomodoro Timer Engine
-- Persistent daily session counter, customizable durations, native sound chime
-- ============================================================================

local mode = 'focus' -- 'focus' | 'short' | 'long'
local running = false
local totalSeconds = 1500
local remainingSeconds = 1500
local sessionsToday = 0
local statusMsg = 'Ready to focus'
local S = 1
local BAR_W = 296
local function sc(v) return string.format('%.1f', v * S) end

local function todayKey()
    return os.date('%Y-%m-%d')
end

local function getDuration(m)
    if m == 'short' then
        return (tonumber(SKIN:GetVariable('PomodoroShortBreakMin')) or 5) * 60
    elseif m == 'long' then
        return (tonumber(SKIN:GetVariable('PomodoroLongBreakMin')) or 15) * 60
    else
        return (tonumber(SKIN:GetVariable('PomodoroFocusMin')) or 25) * 60
    end
end

local function loadState()
    local path = SKIN:GetVariable('PomodoroDataFile')
    if not path then return end
    local f = io.open(path, 'r')
    if not f then
        sessionsToday = 0
        return
    end
    local line = f:read('*l') or ''
    f:close()
    local countStr, savedDate = line:match('^(%d+)|([%d%-]+)$')
    if savedDate == todayKey() then
        sessionsToday = tonumber(countStr) or 0
    else
        sessionsToday = 0
    end
end

local function saveState()
    local path = SKIN:GetVariable('PomodoroDataFile')
    if not path then return end
    local f = io.open(path, 'w')
    if not f then return end
    f:write(tostring(sessionsToday) .. '|' .. todayKey() .. '\n')
    f:close()
end

local function formatMMSS(sec)
    local s = math.max(0, math.floor(sec))
    return string.format('%02d:%02d', math.floor(s / 60), s % 60)
end

local function setModePill(meterBtn, meterLbl, isActive, w)
    if isActive then
        SKIN:Bang('!SetOption', meterBtn, 'Shape',
            'Rectangle 0,0,' .. sc(w) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', meterLbl, 'FontColor', '#Accent#')
    else
        SKIN:Bang('!SetOption', meterBtn, 'Shape',
            'Rectangle 0,0,' .. sc(w) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', meterLbl, 'FontColor', '#TextSecondary#')
    end
end

local function render()
    SKIN:Bang('!SetOption', 'MeterCountdown', 'Text', formatMMSS(remainingSeconds))
    SKIN:Bang('!SetOption', 'MeterStatus', 'Text', statusMsg)
    SKIN:Bang('!SetOption', 'MeterSessions', 'Text', 'Sessions: ' .. tostring(sessionsToday))

    setModePill('MeterModeFocus', 'MeterModeFocusLbl', mode == 'focus', 94)
    setModePill('MeterModeShort', 'MeterModeShortLbl', mode == 'short', 94)
    setModePill('MeterModeLong',  'MeterModeLongLbl',  mode == 'long',  94)

    -- Progress bar
    local elapsed = math.max(0, totalSeconds - remainingSeconds)
    local pct = (totalSeconds > 0) and (elapsed / totalSeconds) or 0
    local maxW = BAR_W * S
    local fillW = math.max(4 * S, math.floor(maxW * pct + 0.5))
    local barCol = (mode == 'focus') and '#Accent#' or '#Success#'
    SKIN:Bang('!SetOption', 'MeterProgressBar', 'Shape',
        'Rectangle 0,0,' .. string.format('%.1f', maxW) .. ',' .. sc(5) .. ',' .. sc(2.5) .. ',' .. sc(2.5) .. ' | Fill Color #TrackFill# | StrokeWidth 0')
    SKIN:Bang('!SetOption', 'MeterProgressBar', 'Shape2',
        'Rectangle 0,0,' .. string.format('%.1f', fillW) .. ',' .. sc(5) .. ',' .. sc(2.5) .. ',' .. sc(2.5) .. ' | Fill Color ' .. barCol .. ' | StrokeWidth 0')

    -- Start / Pause button
    if running then
        SKIN:Bang('!SetOption', 'MeterStartBtn', 'Shape',
            'Rectangle 0,0,' .. sc(92) .. ',' .. sc(30) .. ',' .. sc(9) .. ',' .. sc(9) .. ' | Fill Color #WarningDim# | StrokeWidth 1 | Stroke Color #Warning#')
        SKIN:Bang('!SetOption', 'MeterStartLbl', 'FontColor', '#Warning#')
        SKIN:Bang('!SetOption', 'MeterStartLbl', 'Text', 'Pause')
    else
        SKIN:Bang('!SetOption', 'MeterStartBtn', 'Shape',
            'Rectangle 0,0,' .. sc(92) .. ',' .. sc(30) .. ',' .. sc(9) .. ',' .. sc(9) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterStartLbl', 'FontColor', '#TextPrimary#')
        SKIN:Bang('!SetOption', 'MeterStartLbl', 'Text', (remainingSeconds < totalSeconds and remainingSeconds > 0) and 'Resume' or 'Start')
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
    loadState()
    mode = 'focus'
    totalSeconds = getDuration('focus')
    remainingSeconds = totalSeconds
    running = false
    statusMsg = 'Ready to focus'
    render()
end

function Update()
    if not running then return 0 end

    remainingSeconds = remainingSeconds - 1
    if remainingSeconds <= 0 then
        remainingSeconds = 0
        running = false
        if mode == 'focus' then
            sessionsToday = sessionsToday + 1
            saveState()
            statusMsg = 'Focus session complete!'
        else
            statusMsg = 'Break finished — ready!'
        end

        local notify = tonumber(SKIN:GetVariable('PomodoroNotify') or '1') or 1
        if notify == 1 then
            SKIN:Bang('Play', 'C:\\Windows\\Media\\Windows Notify System Generic.wav')
        end
    end

    render()
    return 0
end

function ToggleStartPause()
    if remainingSeconds <= 0 then
        totalSeconds = getDuration(mode)
        remainingSeconds = totalSeconds
    end
    running = not running
    if running then
        if mode == 'focus' then statusMsg = 'Deep work in progress'
        elseif mode == 'short' then statusMsg = 'Short break — stretch'
        else statusMsg = 'Long break — recharge' end
    else
        statusMsg = 'Paused'
    end
    render()
end

function ResetTimer()
    running = false
    totalSeconds = getDuration(mode)
    remainingSeconds = totalSeconds
    statusMsg = (mode == 'focus') and 'Ready to focus' or 'Ready for break'
    render()
end

function SetMode(newMode)
    mode = newMode
    running = false
    totalSeconds = getDuration(mode)
    remainingSeconds = totalSeconds
    if mode == 'focus' then statusMsg = 'Ready to focus'
    elseif mode == 'short' then statusMsg = 'Short break ready'
    else statusMsg = 'Long break ready' end
    render()
end
