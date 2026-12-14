-- ============================================================================
-- PersonalWorkspace — Quick Notes Engine
-- Persistent TSV storage, inline edit, auto-save, pin/unpin, pagination
-- ============================================================================

local S = 1
local function sc(v) return string.format('%.1f', v * S) end
local notes = {}
local currentPage = 1
local ROWS = 4
local editingIndex = nil
local visibleMap = {}

local function trim(s)
    if not s then return '' end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

local function sanitize(s)
    return trim((s or ''):gsub('[\t\r\n]', ' '))
end

local function sortNotes()
    table.sort(notes, function(a, b)
        if a.pinned ~= b.pinned then
            return a.pinned
        end
        return (a.ts or 0) > (b.ts or 0)
    end)
end

local function loadNotes()
    notes = {}
    local path = SKIN:GetVariable('NotesDataFile')
    if not path then return end
    local f = io.open(path, 'r')
    if not f then return end
    for line in f:lines() do
        if trim(line) ~= '' then
            local id, title, body, pinned, updated, ts = line:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?([^\t]*)$')
            if title or body then
                table.insert(notes, {
                    id = id ~= '' and id or tostring(os.time() .. math.random(100, 999)),
                    title = title or 'Note',
                    body = body or '',
                    pinned = (pinned == '1'),
                    updated = updated or '',
                    ts = tonumber(ts) or 0
                })
            end
        end
    end
    f:close()
    sortNotes()
end

local function saveNotes()
    sortNotes()
    local path = SKIN:GetVariable('NotesDataFile')
    if not path then return end
    local f = io.open(path, 'w')
    if not f then return end
    for _, n in ipairs(notes) do
        f:write(table.concat({
            sanitize(n.id),
            sanitize(n.title),
            sanitize(n.body),
            n.pinned and '1' or '0',
            sanitize(n.updated),
            tostring(n.ts or 0)
        }, '\t') .. '\n')
    end
    f:close()
end

local function parseTitleBody(raw)
    local clean = sanitize(raw)
    local t, b = clean:match('^([^|]+)|(.+)$')
    if t and b then
        return trim(t), trim(b)
    end
    if #clean > 34 then
        return clean:sub(1, 31) .. '...', clean
    end
    return clean, ''
end

function Render()
    SKIN:Bang('!SetOption', 'MeterNotesCount', 'Text', tostring(#notes) .. ' saved')

    local totalPages = math.max(1, math.ceil(#notes / ROWS))
    if currentPage > totalPages then currentPage = totalPages end
    if currentPage < 1 then currentPage = 1 end

    visibleMap = {}
    local startIdx = (currentPage - 1) * ROWS

    if #notes == 0 then
        SKIN:Bang('!ShowMeter', 'MeterNotesEmpty')
    else
        SKIN:Bang('!HideMeter', 'MeterNotesEmpty')
    end

    for i = 1, ROWS do
        local idx = startIdx + i
        local n = notes[idx]
        local grp = 'NoteRow' .. i
        if n then
            visibleMap[i] = idx
            if n.pinned then
                SKIN:Bang('!SetOption', 'MeterNoteBg' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(320) .. ',' .. sc(66) .. ',' .. sc(10) .. ',' .. sc(10) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #AccentBorder#')
                SKIN:Bang('!SetOption', 'MeterNotePinBar' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(3) .. ',' .. sc(44) .. ',' .. sc(1.5) .. ',' .. sc(1.5) .. ' | Fill Color #Accent# | StrokeWidth 0')
                SKIN:Bang('!SetOption', 'MeterNotePinBtn' .. i, 'Shape',
                    'Ellipse ' .. sc(5) .. ',' .. sc(5) .. ',' .. sc(3.8) .. ',' .. sc(3.8) .. ' | Fill Color #Accent# | StrokeWidth 0')
            else
                SKIN:Bang('!SetOption', 'MeterNoteBg' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(320) .. ',' .. sc(66) .. ',' .. sc(10) .. ',' .. sc(10) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
                SKIN:Bang('!SetOption', 'MeterNotePinBar' .. i, 'Shape',
                    'Rectangle 0,0,' .. sc(3) .. ',' .. sc(44) .. ',' .. sc(1.5) .. ',' .. sc(1.5) .. ' | Fill Color 0,0,0,0 | StrokeWidth 0')
                SKIN:Bang('!SetOption', 'MeterNotePinBtn' .. i, 'Shape',
                    'Ellipse ' .. sc(5) .. ',' .. sc(5) .. ',' .. sc(3.8) .. ',' .. sc(3.8) .. ' | Fill Color 0,0,0,0 | StrokeWidth 1.2 | Stroke Color #TextMuted#')
            end

            SKIN:Bang('!SetOption', 'MeterNoteTitle' .. i, 'Text', n.title)
            SKIN:Bang('!SetOption', 'MeterNoteBody' .. i, 'Text', (n.body ~= '') and n.body or 'Click to edit note...')
            SKIN:Bang('!SetOption', 'MeterNoteTime' .. i, 'Text', n.updated)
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
    loadNotes()
    Render()
end

function Update()
    return 0
end

function AddNote(rawInput)
    local clean = sanitize(rawInput)
    if clean == '' then return end
    local title, body = parseTitleBody(clean)
    table.insert(notes, 1, {
        id = tostring(os.time()) .. tostring(math.random(100, 999)),
        title = title,
        body = body,
        pinned = false,
        updated = os.date('%b %d, %H:%M'),
        ts = os.time()
    })
    currentPage = 1
    saveNotes()
    Render()
end

function BeginEdit(rowNum)
    local idx = visibleMap[rowNum]
    if not idx or not notes[idx] then return end
    editingIndex = idx
    local n = notes[idx]
    local prefill = (n.body ~= '') and (n.title .. ' | ' .. n.body) or n.title
    prefill = prefill:gsub('"', "'")
    SKIN:Bang('!SetOption', 'MeasureNoteEditInput', 'DefaultValue', prefill)
    SKIN:Bang('!UpdateMeasure', 'MeasureNoteEditInput')
    SKIN:Bang('!CommandMeasure', 'MeasureNoteEditInput', 'ExecuteBatch 1')
end

function CommitEdit(rawInput)
    if not editingIndex or not notes[editingIndex] then return end
    local clean = sanitize(rawInput)
    if clean == '' then
        editingIndex = nil
        return
    end
    local title, body = parseTitleBody(clean)
    notes[editingIndex].title = title
    notes[editingIndex].body = body
    notes[editingIndex].updated = os.date('%b %d, %H:%M')
    notes[editingIndex].ts = os.time()
    editingIndex = nil
    saveNotes()
    Render()
end

function TogglePin(rowNum)
    local idx = visibleMap[rowNum]
    if not idx or not notes[idx] then return end
    notes[idx].pinned = not notes[idx].pinned
    saveNotes()
    Render()
end

function DeleteNote(rowNum)
    local idx = visibleMap[rowNum]
    if not idx or not notes[idx] then return end
    table.remove(notes, idx)
    saveNotes()
    Render()
end

function PrevPage()
    if currentPage > 1 then
        currentPage = currentPage - 1
        Render()
    end
end

function NextPage()
    local totalPages = math.max(1, math.ceil(#notes / ROWS))
    if currentPage < totalPages then
        currentPage = currentPage + 1
        Render()
    end
end
