-- ============================================================================
-- PersonalWorkspace — Productivity / To-Do Engine
-- Persistent TSV storage, Today / Upcoming / Completed views, priority & due
-- ============================================================================

local tasks = {}
local activeTab = 'today' -- 'today' | 'upcoming' | 'done'
local currentPage = 1
local ROWS = 6
local S = 1
local BAR_W = 296
local function sc(v) return string.format('%.1f', v * S) end

local function trim(s)
    if not s then return '' end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

local function sanitizeField(s)
    return trim((s or ''):gsub('[\t\r\n]', ' '))
end

local function todayISO()
    return os.date('%Y-%m-%d')
end

local function tomorrowISO()
    return os.date('%Y-%m-%d', os.time() + 86400)
end

local function loadTasks()
    tasks = {}
    local path = SKIN:GetVariable('TasksDataFile')
    if not path then return end
    local f = io.open(path, 'r')
    if not f then return end
    for line in f:lines() do
        if trim(line) ~= '' then
            local id, title, bucket, prio, due, done = line:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$')
            if title and title ~= '' then
                table.insert(tasks, {
                    id = id ~= '' and id or tostring(os.time() .. math.random(100, 999)),
                    title = title,
                    bucket = (bucket == 'upcoming') and 'upcoming' or 'today',
                    priority = (prio == 'high' or prio == 'low') and prio or 'med',
                    due = due or '',
                    done = (done == '1')
                })
            end
        end
    end
    f:close()
end

local function syncHeaderProgress()
    local total = #tasks
    local doneCount = 0
    for _, t in ipairs(tasks) do
        if t.done then doneCount = doneCount + 1 end
    end
    local pending = total - doneCount
    local pct = (total > 0) and math.floor((doneCount / total) * 100 + 0.5) or 0
    local summary
    if total == 0 then
        summary = '0 tasks · Ready'
    else
        summary = string.format('%d/%d done · %d%%', doneCount, total, pct)
    end

    local progPath = SKIN:GetVariable('DailyProgressFile')
    if progPath then
        local pf = io.open(progPath, 'wb')
        if pf then
            pf:write('\239\187\191[Variables]\r\n')
            pf:write('TasksTotal=' .. total .. '\r\n')
            pf:write('TasksDone=' .. doneCount .. '\r\n')
            pf:write('TasksPending=' .. pending .. '\r\n')
            pf:write('TasksPercent=' .. pct .. '\r\n')
            pf:write('TasksSummary=' .. summary .. '\r\n')
            pf:close()
        end
    end
    SKIN:Bang('!Refresh', 'PersonalWorkspace')
end

local function saveTasks()
    local path = SKIN:GetVariable('TasksDataFile')
    if not path then return end
    local f = io.open(path, 'w')
    if not f then return end
    for _, t in ipairs(tasks) do
        f:write(table.concat({
            sanitizeField(t.id),
            sanitizeField(t.title),
            t.bucket,
            t.priority,
            sanitizeField(t.due),
            t.done and '1' or '0'
        }, '\t') .. '\n')
    end
    f:close()
    syncHeaderProgress()
end

local function getFiltered()
    local list = {}
    for idx, t in ipairs(tasks) do
        if activeTab == 'done' and t.done then
            table.insert(list, { idx = idx, task = t })
        elseif activeTab == 'today' and (not t.done) and t.bucket == 'today' then
            table.insert(list, { idx = idx, task = t })
        elseif activeTab == 'upcoming' and (not t.done) and t.bucket == 'upcoming' then
            table.insert(list, { idx = idx, task = t })
        end
    end
    return list
end

local function priorityColor(p)
    if p == 'high' then return '#Error#' end
    if p == 'med' then return '#Warning#' end
    return '#Accent#'
end

local function formatDueLabel(due)
    if not due or due == '' then return '' end
    if due == todayISO() then return 'Today' end
    if due == tomorrowISO() then return 'Tmrw' end
    local y, m, d = due:match('^(%d%d%d%d)-(%d%d)-(%d%d)$')
    if y then
        local months = { 'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec' }
        return (months[tonumber(m)] or m) .. ' ' .. tostring(tonumber(d))
    end
    return due
end

local function styleTab(btn, lbl, isActive, w, text)
    SKIN:Bang('!SetOption', lbl, 'Text', text)
    if isActive then
        SKIN:Bang('!SetOption', btn, 'Shape',
            'Rectangle 0,0,' .. sc(w) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', lbl, 'FontColor', '#Accent#')
    else
        SKIN:Bang('!SetOption', btn, 'Shape',
            'Rectangle 0,0,' .. sc(w) .. ',' .. sc(24) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', lbl, 'FontColor', '#TextSecondary#')
    end
end

local currentVisibleIds = {}

function Render()
    local total = #tasks
    local cToday, cUp, cDone = 0, 0, 0
    for _, t in ipairs(tasks) do
        if t.done then cDone = cDone + 1
        elseif t.bucket == 'upcoming' then cUp = cUp + 1
        else cToday = cToday + 1 end
    end
    local pending = cToday + cUp
    local pct = (total > 0) and math.floor((cDone / total) * 100 + 0.5) or 0

    SKIN:Bang('!SetOption', 'MeterPendingBadge', 'Text', tostring(pending) .. ' pending')
    SKIN:Bang('!SetOption', 'MeterPctVal', 'Text', tostring(pct) .. '%')

    local maxW = BAR_W * S
    local fillW = (pct > 0) and math.max(6 * S, math.floor((maxW * pct) / 100 + 0.5)) or 0
    SKIN:Bang('!SetOption', 'MeterProgressBar', 'Shape',
        'Rectangle 0,0,' .. string.format('%.1f', maxW) .. ',' .. sc(5) .. ',' .. sc(2.5) .. ',' .. sc(2.5) .. ' | Fill Color #TrackFill# | StrokeWidth 0')
    if fillW > 0 then
        SKIN:Bang('!SetOption', 'MeterProgressBar', 'Shape2',
            'Rectangle 0,0,' .. string.format('%.1f', fillW) .. ',' .. sc(5) .. ',' .. sc(2.5) .. ',' .. sc(2.5) .. ' | Fill Color #Success# | StrokeWidth 0')
    else
        SKIN:Bang('!SetOption', 'MeterProgressBar', 'Shape2',
            'Rectangle 0,0,0,' .. sc(5) .. ',' .. sc(2.5) .. ',' .. sc(2.5) .. ' | Fill Color 0,0,0,0 | StrokeWidth 0')
    end

    styleTab('MeterTabToday', 'MeterTabTodayLbl', activeTab == 'today', 108, 'Today (' .. cToday .. ')')
    styleTab('MeterTabUpcoming', 'MeterTabUpcomingLbl', activeTab == 'upcoming', 118, 'Upcoming (' .. cUp .. ')')
    styleTab('MeterTabDone', 'MeterTabDoneLbl', activeTab == 'done', 106, 'Done (' .. cDone .. ')')

    local filtered = getFiltered()
    local totalPages = math.max(1, math.ceil(#filtered / ROWS))
    if currentPage > totalPages then currentPage = totalPages end
    if currentPage < 1 then currentPage = 1 end

    currentVisibleIds = {}
    local startIdx = (currentPage - 1) * ROWS

    if #filtered == 0 then
        local emptyText = 'No tasks for today \151 click + Add to create one'
        if activeTab == 'upcoming' then emptyText = 'No upcoming tasks \151 add with @YYYY-MM-DD'
        elseif activeTab == 'done' then emptyText = 'No completed tasks yet' end
        SKIN:Bang('!SetOption', 'MeterEmptyState', 'Text', emptyText)
        SKIN:Bang('!ShowMeter', 'MeterEmptyState')
    else
        SKIN:Bang('!HideMeter', 'MeterEmptyState')
    end

    for i = 1, ROWS do
        local item = filtered[startIdx + i]
        local grp = 'TaskRow' .. i
        if item then
            local t = item.task
            currentVisibleIds[i] = item.idx

            -- Checkbox appearance with crisp vector checkmark
            if t.done then
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(15) .. ',' .. sc(15) .. ',' .. sc(4) .. ',' .. sc(4) .. ' | Fill Color #Success# | StrokeWidth 1 | Stroke Color #Success#')
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape2',
                    'Line ' .. sc(3.5) .. ',' .. sc(8) .. ',' .. sc(6.5) .. ',' .. sc(11) .. ' | StrokeWidth ' .. sc(1.8) .. ' | Stroke Color #BgCanvas# | StrokeEndCap Round')
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape3',
                    'Line ' .. sc(6.5) .. ',' .. sc(11) .. ',' .. sc(11.8) .. ',' .. sc(4.5) .. ' | StrokeWidth ' .. sc(1.8) .. ' | Stroke Color #BgCanvas# | StrokeEndCap Round')
                SKIN:Bang('!SetOption', 'MeterTaskTitle' .. i, 'FontColor', '#TextMuted#')
            else
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(15) .. ',' .. sc(15) .. ',' .. sc(4) .. ',' .. sc(4) .. ' | Fill Color 0,0,0,0 | StrokeWidth 1.5 | Stroke Color #BorderStrong#')
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape2', '')
                SKIN:Bang('!SetOption', 'MeterTaskCheck' .. i, 'Shape3', '')
                SKIN:Bang('!SetOption', 'MeterTaskTitle' .. i, 'FontColor', '#TextPrimary#')
            end

            SKIN:Bang('!SetOption', 'MeterTaskTitle' .. i, 'Text', t.title)
            SKIN:Bang('!SetOption', 'MeterTaskPrio' .. i, 'Shape',
                'Ellipse ' .. sc(4) .. ',' .. sc(4) .. ',' .. sc(4) .. ',' .. sc(4) .. ' | Fill Color ' .. priorityColor(t.priority) .. ' | StrokeWidth 0')
            SKIN:Bang('!SetOption', 'MeterTaskDue' .. i, 'Text', formatDueLabel(t.due))
            SKIN:Bang('!ShowMeterGroup', grp)
        else
            SKIN:Bang('!HideMeterGroup', grp)
        end
    end

    SKIN:Bang('!SetOption', 'MeterPageLbl', 'Text', 'Page ' .. currentPage .. ' / ' .. totalPages)
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
    loadTasks()
    Render()
end

function Update()
    return 0
end

function SetTab(tab)
    activeTab = tab
    currentPage = 1
    Render()
end

function PrevPage()
    if currentPage > 1 then
        currentPage = currentPage - 1
        Render()
    end
end

function NextPage()
    local filtered = getFiltered()
    local totalPages = math.max(1, math.ceil(#filtered / ROWS))
    if currentPage < totalPages then
        currentPage = currentPage + 1
        Render()
    end
end

function AddTask(rawInput)
    local text = sanitizeField(rawInput)
    if text == '' then return end

    local prio = 'med'
    if text:lower():find('!high') or text:lower():find('!h%f[%W]') then
        prio = 'high'
        text = text:gsub('%s*![Hh][Ii][Gg][Hh]', ''):gsub('%s*![Hh]%f[%W]', '')
    elseif text:lower():find('!low') or text:lower():find('!l%f[%W]') then
        prio = 'low'
        text = text:gsub('%s*![Ll][Oo][Ww]', ''):gsub('%s*![Ll]%f[%W]', '')
    elseif text:lower():find('!med') or text:lower():find('!m%f[%W]') then
        prio = 'med'
        text = text:gsub('%s*![Mm][Ee][Dd]', ''):gsub('%s*![Mm]%f[%W]', '')
    end

    local due = ''
    local bucket = (activeTab == 'upcoming') and 'upcoming' or 'today'

    local atDate = text:match('@(%d%d%d%d%-%d%d%-%d%d)')
    if atDate then
        due = atDate
        text = text:gsub('%s*@%d%d%d%d%-%d%d%-%d%d', '')
        if atDate > todayISO() then bucket = 'upcoming' else bucket = 'today' end
    elseif text:lower():find('@tomorrow') or text:lower():find('@tmrw') then
        due = tomorrowISO()
        bucket = 'upcoming'
        text = text:gsub('%s*@[Tt][Oo][Mm][Oo][Rr][Rr][Oo][Ww]', ''):gsub('%s*@[Tt][Mm][Rr][Ww]', '')
    elseif text:lower():find('@today') then
        due = todayISO()
        bucket = 'today'
        text = text:gsub('%s*@[Tt][Oo][Dd][Aa][Yy]', '')
    else
        due = (bucket == 'today') and todayISO() or ''
    end

    text = trim(text)
    if text == '' then return end

    table.insert(tasks, 1, {
        id = tostring(os.time()) .. tostring(math.random(100, 999)),
        title = text,
        bucket = bucket,
        priority = prio,
        due = due,
        done = false
    })

    if activeTab == 'done' then
        activeTab = bucket
    end
    currentPage = 1
    saveTasks()
    Render()
end

function ToggleTask(rowNum)
    local idx = currentVisibleIds[rowNum]
    if not idx or not tasks[idx] then return end
    tasks[idx].done = not tasks[idx].done
    saveTasks()
    Render()
end

function CyclePriority(rowNum)
    local idx = currentVisibleIds[rowNum]
    if not idx or not tasks[idx] then return end
    local cur = tasks[idx].priority
    if cur == 'low' then tasks[idx].priority = 'med'
    elseif cur == 'med' then tasks[idx].priority = 'high'
    else tasks[idx].priority = 'low' end
    saveTasks()
    Render()
end

function DeleteTask(rowNum)
    local idx = currentVisibleIds[rowNum]
    if not idx or not tasks[idx] then return end
    table.remove(tasks, idx)
    saveTasks()
    Render()
end
