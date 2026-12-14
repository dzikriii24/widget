-- ============================================================================
-- PersonalWorkspace — Monthly Calendar & Local Events Engine
-- Pure Lua calendar grid (Mon-Sun), month navigation, and persistent events
-- ============================================================================

local S = 1
local function sc(v) return string.format('%.1f', v * S) end
local viewYear, viewMonth
local selectedISO = ''
local cellDates = {}
local events = {} -- list of { date='YYYY-MM-DD', title='...' }
local visibleEventIndices = {}

local MONTHS = {
    'January','February','March','April','May','June',
    'July','August','September','October','November','December'
}

local function trim(s)
    if not s then return '' end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

local function sanitize(s)
    return trim((s or ''):gsub('[\t\r\n]', ' '))
end

local function makeISO(y, m, d)
    return string.format('%04d-%02d-%02d', y, m, d)
end

local function todayISO()
    return os.date('%Y-%m-%d')
end

local function daysInMonth(y, m)
    local nextM = (m == 12) and 1 or (m + 1)
    local nextY = (m == 12) and (y + 1) or y
    local t = os.time({ year = nextY, month = nextM, day = 1, hour = 12 }) - 86400
    return tonumber(os.date('%d', t))
end

local function loadEvents()
    events = {}
    local path = SKIN:GetVariable('EventsDataFile')
    if not path then return end
    local f = io.open(path, 'r')
    if not f then return end
    for line in f:lines() do
        local d, title = line:match('^([%d%-]+)\t(.+)$')
        if d and title then
            table.insert(events, { date = trim(d), title = trim(title) })
        end
    end
    f:close()
    table.sort(events, function(a, b) return a.date < b.date end)
end

local function saveEvents()
    local path = SKIN:GetVariable('EventsDataFile')
    if not path then return end
    local f = io.open(path, 'w')
    if not f then return end
    for _, ev in ipairs(events) do
        f:write(sanitize(ev.date) .. '\t' .. sanitize(ev.title) .. '\n')
    end
    f:close()
end

local function buildEventMap()
    local map = {}
    for _, ev in ipairs(events) do
        map[ev.date] = (map[ev.date] or 0) + 1
    end
    return map
end

function Render()
    SKIN:Bang('!SetOption', 'MeterMonthYear', 'Text', MONTHS[viewMonth] .. ' ' .. tostring(viewYear))

    local firstWday = tonumber(os.date('%w', os.time({ year = viewYear, month = viewMonth, day = 1, hour = 12 })))
    -- Convert Sunday=0..Saturday=6 into Monday=1..Sunday=7
    local startCol = (firstWday == 0) and 7 or firstWday
    local numDays = daysInMonth(viewYear, viewMonth)

    local prevM = (viewMonth == 1) and 12 or (viewMonth - 1)
    local prevY = (viewMonth == 1) and (viewYear - 1) or viewYear
    local prevDays = daysInMonth(prevY, prevM)

    local nextM = (viewMonth == 12) and 1 or (viewMonth + 1)
    local nextY = (viewMonth == 12) and (viewYear + 1) or viewYear

    local tISO = todayISO()
    local evMap = buildEventMap()
    cellDates = {}

    for i = 1, 42 do
        local dNum, y, m, inMonth
        if i < startCol then
            dNum = prevDays - (startCol - i) + 1
            y, m, inMonth = prevY, prevM, false
        elseif i >= startCol + numDays then
            dNum = i - (startCol + numDays) + 1
            y, m, inMonth = nextY, nextM, false
        else
            dNum = i - startCol + 1
            y, m, inMonth = viewYear, viewMonth, true
        end

        local iso = makeISO(y, m, dNum)
        cellDates[i] = iso
        local isToday = (iso == tISO)
        local isSelected = (iso == selectedISO)
        local hasEvent = (evMap[iso] ~= nil)

        local bgShape
        if isToday then
            bgShape = 'Rectangle 0,0,' .. sc(40) .. ',' .. sc(28) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #Accent# | StrokeWidth 0'
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontColor', '#BgCanvas#')
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontWeight', '700')
        elseif isSelected then
            bgShape = 'Rectangle 0,0,' .. sc(40) .. ',' .. sc(28) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#'
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontColor', '#TextPrimary#')
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontWeight', '600')
        else
            bgShape = 'Rectangle 0,0,' .. sc(40) .. ',' .. sc(28) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color 0,0,0,1 | StrokeWidth 0'
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontColor', inMonth and '#TextPrimary#' or '#TextMuted#')
            SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'FontWeight', inMonth and '400' or '400')
        end

        SKIN:Bang('!SetOption', 'MeterDayBg' .. i, 'Shape', bgShape)
        SKIN:Bang('!SetOption', 'MeterDayTxt' .. i, 'Text', tostring(dNum))

        if hasEvent then
            local dotCol = isToday and '#BgCanvas#' or '#Success#'
            SKIN:Bang('!SetOption', 'MeterDayDot' .. i, 'Shape',
                'Ellipse ' .. sc(2) .. ',' .. sc(2) .. ',' .. sc(2) .. ',' .. sc(2) .. ' | Fill Color ' .. dotCol .. ' | StrokeWidth 0')
            SKIN:Bang('!ShowMeter', 'MeterDayDot' .. i)
        else
            SKIN:Bang('!HideMeter', 'MeterDayDot' .. i)
        end
    end

    -- Render events for selected date, or upcoming events in viewed month
    local list = {}
    local selectedOnly = false
    for idx, ev in ipairs(events) do
        if ev.date == selectedISO then
            table.insert(list, { idx = idx, ev = ev })
            selectedOnly = true
        end
    end

    local headerText
    if selectedOnly then
        headerText = 'EVENTS \183 ' .. selectedISO
    else
        headerText = 'UPCOMING \183 ' .. MONTHS[viewMonth]:sub(1, 3):upper()
        local ymPrefix = string.format('%04d-%02d', viewYear, viewMonth)
        for idx, ev in ipairs(events) do
            if ev.date:sub(1, 7) == ymPrefix or ev.date >= tISO then
                table.insert(list, { idx = idx, ev = ev })
            end
        end
    end

    SKIN:Bang('!SetOption', 'MeterEventsHeader', 'Text', headerText)

    visibleEventIndices = {}
    if #list == 0 then
        SKIN:Bang('!SetOption', 'MeterEventsEmpty', 'Text', 'No events on ' .. selectedISO .. ' \151 click + Event')
        SKIN:Bang('!ShowMeter', 'MeterEventsEmpty')
    else
        SKIN:Bang('!HideMeter', 'MeterEventsEmpty')
    end

    for i = 1, 3 do
        local item = list[i]
        local grp = 'EventRow' .. i
        if item then
            visibleEventIndices[i] = item.idx
            local shortDate = item.ev.date:sub(6)
            SKIN:Bang('!SetOption', 'MeterEvDate' .. i, 'Text', shortDate)
            SKIN:Bang('!SetOption', 'MeterEvTitle' .. i, 'Text', item.ev.title)
            SKIN:Bang('!ShowMeterGroup', grp)
        else
            SKIN:Bang('!HideMeterGroup', grp)
        end
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
    viewYear = tonumber(os.date('%Y'))
    viewMonth = tonumber(os.date('%m'))
    selectedISO = todayISO()
    loadEvents()
    Render()
end

function Update()
    return 0
end

function PrevMonth()
    viewMonth = viewMonth - 1
    if viewMonth < 1 then
        viewMonth = 12
        viewYear = viewYear - 1
    end
    Render()
end

function NextMonth()
    viewMonth = viewMonth + 1
    if viewMonth > 12 then
        viewMonth = 1
        viewYear = viewYear + 1
    end
    Render()
end

function GoToday()
    viewYear = tonumber(os.date('%Y'))
    viewMonth = tonumber(os.date('%m'))
    selectedISO = todayISO()
    Render()
end

function SelectCell(idx)
    if not cellDates[idx] then return end
    selectedISO = cellDates[idx]
    local y, m = selectedISO:match('^(%d%d%d%d)-(%d%d)')
    if y and m then
        viewYear = tonumber(y)
        viewMonth = tonumber(m)
    end
    Render()
end

function AddEvent(rawTitle)
    local title = sanitize(rawTitle)
    if title == '' then return end
    local targetDate = selectedISO ~= '' and selectedISO or todayISO()
    table.insert(events, { date = targetDate, title = title })
    table.sort(events, function(a, b) return a.date < b.date end)
    saveEvents()
    Render()
end

function DeleteEvent(rowNum)
    local idx = visibleEventIndices[rowNum]
    if not idx or not events[idx] then return end
    table.remove(events, idx)
    saveEvents()
    Render()
end
