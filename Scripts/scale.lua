-- ============================================================================
-- PersonalWorkspace — Per-Widget Vector Scale Helper
-- Used by right-click context menu on every widget to resize cleanly
-- ============================================================================

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function Initialize()
end

function Update()
    return 0
end

function Step(delta)
    local key = SKIN:GetVariable('ScaleKey')
    if not key or key == '' then return end
    local cur = tonumber(SKIN:GetVariable(key)) or 1.0
    local nextVal = clamp(math.floor((cur + delta) * 100 + 0.5) / 100, 0.60, 1.30)
    local sf = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', key, string.format('%.2f', nextVal), sf)
    SKIN:Bang('!Refresh')
end

function Set(val)
    local key = SKIN:GetVariable('ScaleKey')
    if not key or key == '' then return end
    local nextVal = clamp(tonumber(val) or 1.0, 0.60, 1.30)
    local sf = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', key, string.format('%.2f', nextVal), sf)
    SKIN:Bang('!Refresh')
end
