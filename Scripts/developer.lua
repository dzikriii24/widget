-- ============================================================================
-- PersonalWorkspace — Developer Workspace Controller
-- Quick app launcher, project/repo shortcuts, live .git/HEAD branch reader
-- ============================================================================

local projects = {}
local MAX_ROWS = 4

local function trim(s)
    if not s then return '' end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

local function sanitize(s)
    return trim((s or ''):gsub('[\t\r\n]', ' '))
end

local function readGitBranch(dirPath)
    if not dirPath or dirPath == '' then return nil end
    local clean = dirPath:gsub('[\\/]+$', '')
    local f = io.open(clean .. '\\.git\\HEAD', 'r')
    if not f then return nil end
    local line = f:read('*l') or ''
    f:close()
    local branch = line:match('^ref:%s*refs/heads/(.+)$')
    if branch then
        return trim(branch)
    end
    local hash = trim(line):sub(1, 7)
    if hash ~= '' then return hash end
    return 'git'
end

local function shortenPath(p)
    if not p then return '' end
    local home = os.getenv('USERPROFILE') or ''
    if home ~= '' and p:lower():sub(1, #home) == home:lower() then
        return '~' .. p:sub(#home + 1)
    end
    return p
end

local function loadProjects()
    projects = {}
    local seen = {}

    -- 1. Load custom/recent projects from persistent file first
    local recentFile = SKIN:GetVariable('RecentProjectsFile')
    if recentFile then
        local f = io.open(recentFile, 'r')
        if f then
            for line in f:lines() do
                local name, path = line:match('^([^\t]+)\t([^\t]+)$')
                if name and path then
                    local key = path:lower()
                    if not seen[key] then
                        seen[key] = true
                        table.insert(projects, { name = trim(name), path = trim(path) })
                    end
                end
            end
            f:close()
        end
    end

    -- 2. Merge configured Project1..Project5 from Settings.inc
    for i = 1, 5 do
        local name = trim(SKIN:GetVariable('Project' .. i .. 'Name') or '')
        local path = trim(SKIN:GetVariable('Project' .. i .. 'Path') or '')
        if name ~= '' and path ~= '' then
            local key = path:lower()
            if not seen[key] then
                seen[key] = true
                table.insert(projects, { name = name, path = path })
            end
        end
    end
end

local function saveRecentProjects()
    local recentFile = SKIN:GetVariable('RecentProjectsFile')
    if not recentFile then return end
    local f = io.open(recentFile, 'w')
    if not f then return end
    for i = 1, math.min(#projects, 10) do
        f:write(sanitize(projects[i].name) .. '\t' .. sanitize(projects[i].path) .. '\n')
    end
    f:close()
end

local function bumpProject(idx)
    if idx > 1 and projects[idx] then
        local item = table.remove(projects, idx)
        table.insert(projects, 1, item)
        saveRecentProjects()
        Render()
    end
end

function Render()
    if #projects == 0 then
        SKIN:Bang('!ShowMeter', 'MeterProjEmpty')
    else
        SKIN:Bang('!HideMeter', 'MeterProjEmpty')
    end

    for i = 1, MAX_ROWS do
        local p = projects[i]
        local grp = 'ProjRow' .. i
        if p then
            local branch = readGitBranch(p.path)
            local sub = shortenPath(p.path)
            if branch then
                SKIN:Bang('!SetOption', 'MeterProjBranch' .. i, 'Text', 'git:' .. branch)
                SKIN:Bang('!SetOption', 'MeterProjBranch' .. i, 'FontColor', '#Success#')
            else
                SKIN:Bang('!SetOption', 'MeterProjBranch' .. i, 'Text', 'folder')
                SKIN:Bang('!SetOption', 'MeterProjBranch' .. i, 'FontColor', '#TextMuted#')
            end
            SKIN:Bang('!SetOption', 'MeterProjName' .. i, 'Text', p.name)
            SKIN:Bang('!SetOption', 'MeterProjPath' .. i, 'Text', sub)
            SKIN:Bang('!ShowMeterGroup', grp)
        else
            SKIN:Bang('!HideMeterGroup', grp)
        end
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    loadProjects()
    Render()
end

function Update()
    return 0
end

function LaunchApp(slot)
    local path = trim(SKIN:GetVariable('DevApp' .. slot .. 'Path') or '')
    if path == '' then
        SKIN:Bang('"' .. (SKIN:GetVariable('SettingsFile') or '') .. '"')
        return
    end
    SKIN:Bang('"' .. path .. '"')
end

function OpenProjectInEditor(rowNum)
    local p = projects[rowNum]
    if not p then return end
    local editor = trim(SKIN:GetVariable('DevApp1Path') or '')
    if editor ~= '' then
        SKIN:Bang('"' .. editor .. '" "' .. p.path .. '"')
    else
        SKIN:Bang('explorer.exe "' .. p.path .. '"')
    end
    bumpProject(rowNum)
end

function OpenProjectInTerminal(rowNum)
    local p = projects[rowNum]
    if not p then return end
    local term = trim(SKIN:GetVariable('DevApp2Path') or 'wt.exe')
    if term:lower():find('wt%.exe') then
        SKIN:Bang('"' .. term .. '" -d "' .. p.path .. '"')
    else
        SKIN:Bang('cmd.exe /K cd /d "' .. p.path .. '"')
    end
    bumpProject(rowNum)
end

function OpenProjectInExplorer(rowNum)
    local p = projects[rowNum]
    if not p then return end
    SKIN:Bang('explorer.exe "' .. p.path .. '"')
    bumpProject(rowNum)
end

function AddProject(rawInput)
    local raw = sanitize(rawInput)
    if raw == '' then return end
    local name, path = raw:match('^([^|]+)|(.+)$')
    if name and path then
        name = trim(name)
        path = trim(path)
    else
        path = raw
        name = path:match('([^\\/]+)[\\/]?$') or 'Project'
    end
    if path == '' then return end

    for i = #projects, 1, -1 do
        if projects[i].path:lower() == path:lower() then
            table.remove(projects, i)
        end
    end
    table.insert(projects, 1, { name = name, path = path })
    saveRecentProjects()
    Render()
end
