-- ============================================================================
-- PersonalWorkspace — System Monitor Formatter & Progress Bar Controller
-- Lightweight formatting over native Rainmeter hardware measures
-- ============================================================================

local S = 1
local BAR_MAX_W = 296
local function sc(v) return string.format('%.1f', v * S) end

local function barColor(pct)
    if pct >= 90 then return '#Error#' end
    if pct >= 75 then return '#Warning#' end
    return '#Accent#'
end

local function formatBytesGB(bytes)
    local gb = (bytes or 0) / 1073741824
    if gb >= 100 then
        return string.format('%.0f GB', gb)
    end
    return string.format('%.1f GB', gb)
end

local function formatRate(bytesPerSec)
    local v = bytesPerSec or 0
    if v >= 1048576 then
        return string.format('%.1f MB/s', v / 1048576)
    elseif v >= 1024 then
        return string.format('%.0f KB/s', v / 1024)
    else
        return string.format('%.0f B/s', v)
    end
end

local function setBar(meterName, pct)
    local p = math.max(0, math.min(100, pct or 0))
    local maxW = BAR_MAX_W * S
    local w = math.max(4 * S, math.floor((maxW * p) / 100 + 0.5))
    local col = barColor(p)
    SKIN:Bang('!SetOption', meterName, 'Shape',
        'Rectangle 0,0,' .. string.format('%.1f', maxW) .. ',' .. sc(6) .. ',' .. sc(3) .. ',' .. sc(3) .. ' | Fill Color #TrackFill# | StrokeWidth 0')
    SKIN:Bang('!SetOption', meterName, 'Shape2',
        'Rectangle 0,0,' .. string.format('%.1f', w) .. ',' .. sc(6) .. ',' .. sc(3) .. ',' .. sc(3) .. ' | Fill Color ' .. col .. ' | StrokeWidth 0')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w
end

function Update()
    local mCPU = SKIN:GetMeasure('MeasureCPU')
    local mRAMUsed = SKIN:GetMeasure('MeasureRAMUsed')
    local mRAMTotal = SKIN:GetMeasure('MeasureRAMTotal')
    local mDiskUsed = SKIN:GetMeasure('MeasureDiskUsed')
    local mDiskTotal = SKIN:GetMeasure('MeasureDiskTotal')
    local mNetIn = SKIN:GetMeasure('MeasureNetIn')
    local mNetOut = SKIN:GetMeasure('MeasureNetOut')
    local mBatPct = SKIN:GetMeasure('MeasureBatteryPct')
    local mACLine = SKIN:GetMeasure('MeasureACLine')
    local mBatStatus = SKIN:GetMeasure('MeasureBatteryStatus')

    local cpu = mCPU and mCPU:GetValue() or 0
    local ramUsed = mRAMUsed and mRAMUsed:GetValue() or 0
    local ramTotal = mRAMTotal and mRAMTotal:GetValue() or 1
    local ramPct = (ramTotal > 0) and (ramUsed / ramTotal * 100) or 0

    local diskUsed = mDiskUsed and mDiskUsed:GetValue() or 0
    local diskTotal = mDiskTotal and mDiskTotal:GetValue() or 1
    local diskPct = (diskTotal > 0) and (diskUsed / diskTotal * 100) or 0

    local netIn = mNetIn and mNetIn:GetValue() or 0
    local netOut = mNetOut and mNetOut:GetValue() or 0

    -- CPU
    SKIN:Bang('!SetOption', 'MeterCPUVal', 'Text', string.format('%.0f%%', cpu))
    setBar('MeterCPUBar', cpu)

    -- RAM
    SKIN:Bang('!SetOption', 'MeterRAMVal', 'Text',
        string.format('%s / %s  (%.0f%%)', formatBytesGB(ramUsed), formatBytesGB(ramTotal), ramPct))
    setBar('MeterRAMBar', ramPct)

    -- Disk C:
    SKIN:Bang('!SetOption', 'MeterDiskVal', 'Text',
        string.format('%s / %s  (%.0f%%)', formatBytesGB(diskUsed), formatBytesGB(diskTotal), diskPct))
    setBar('MeterDiskBar', diskPct)

    -- Network
    SKIN:Bang('!SetOption', 'MeterNetDownVal', 'Text', formatRate(netIn))
    SKIN:Bang('!SetOption', 'MeterNetUpVal', 'Text', formatRate(netOut))

    -- Battery / Power (gracefully handles desktops with no battery)
    local batStatus = mBatStatus and mBatStatus:GetValue() or 0
    local batPct = mBatPct and mBatPct:GetValue() or 0
    local acLine = mACLine and mACLine:GetValue() or 1

    local powerText
    if batStatus == 0 or batPct > 100 then
        powerText = 'AC Power'
    elseif acLine == 1 then
        powerText = string.format('%.0f%% \183 Plugged', batPct)
    else
        powerText = string.format('%.0f%% \183 Battery', batPct)
    end
    SKIN:Bang('!SetOption', 'MeterPowerVal', 'Text', powerText)

    return 0
end
