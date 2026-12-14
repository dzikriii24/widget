-- ============================================================================
-- PersonalWorkspace — Weather Parser & Vector Icon Controller
-- Supports Open-Meteo (default, no key) and OpenWeatherMap (optional API key)
-- ============================================================================

local WMO_MAP = {
    [0]  = { label = 'Clear Sky',      icon = 'sun' },
    [1]  = { label = 'Mostly Clear',   icon = 'sun' },
    [2]  = { label = 'Partly Cloudy',  icon = 'partly' },
    [3]  = { label = 'Overcast',       icon = 'cloud' },
    [45] = { label = 'Foggy',          icon = 'fog' },
    [48] = { label = 'Rime Fog',       icon = 'fog' },
    [51] = { label = 'Light Drizzle',  icon = 'rain' },
    [53] = { label = 'Drizzle',        icon = 'rain' },
    [55] = { label = 'Heavy Drizzle',  icon = 'rain' },
    [61] = { label = 'Light Rain',     icon = 'rain' },
    [63] = { label = 'Rain',           icon = 'rain' },
    [65] = { label = 'Heavy Rain',     icon = 'rain' },
    [71] = { label = 'Light Snow',     icon = 'snow' },
    [73] = { label = 'Snow',           icon = 'snow' },
    [75] = { label = 'Heavy Snow',     icon = 'snow' },
    [80] = { label = 'Rain Showers',   icon = 'rain' },
    [81] = { label = 'Showers',        icon = 'rain' },
    [82] = { label = 'Heavy Showers',  icon = 'rain' },
    [95] = { label = 'Thunderstorm',   icon = 'storm' },
    [96] = { label = 'Storm & Hail',   icon = 'storm' },
    [99] = { label = 'Severe Storm',   icon = 'storm' },
}

local function round(n)
    if not n then return '--' end
    return tostring(math.floor(n + 0.5))
end

local function parseNumberArray(block, key)
    local arr = {}
    local raw = block:match('"' .. key .. '"%s*:%s*%[(.-)%]')
    if not raw then return arr end
    for v in raw:gmatch('[-%d%.]+') do
        table.insert(arr, tonumber(v))
    end
    return arr
end

local function parseStringArray(block, key)
    local arr = {}
    local raw = block:match('"' .. key .. '"%s*:%s*%[(.-)%]')
    if not raw then return arr end
    for v in raw:gmatch('"([^"]+)"') do
        table.insert(arr, v)
    end
    return arr
end

local function dayShortFromISO(iso)
    if not iso then return '---' end
    local y, m, d = iso:match('(%d+)-(%d+)-(%d+)')
    if not y then return '---' end
    local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
    return os.date('%a', t)
end

local S = 1
local function sc(v) return string.format('%.1f', v * S) end

local function setWeatherIcon(kind)
    if kind == 'sun' then
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Ellipse ' .. sc(22) .. ',' .. sc(22) .. ',' .. sc(10) .. ',' .. sc(10) .. ' | Fill Color #Warning# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Ellipse ' .. sc(22) .. ',' .. sc(22) .. ',' .. sc(16) .. ',' .. sc(16) .. ' | Fill Color #WarningDim# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', '')
    elseif kind == 'partly' then
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Ellipse ' .. sc(28) .. ',' .. sc(15) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #Warning# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Rectangle ' .. sc(8) .. ',' .. sc(20) .. ',' .. sc(26) .. ',' .. sc(13) .. ',' .. sc(6.5) .. ',' .. sc(6.5) .. ' | Fill Color #TextPrimary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', 'Ellipse ' .. sc(18) .. ',' .. sc(20) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #TextPrimary# | StrokeWidth 0')
    elseif kind == 'rain' then
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Rectangle ' .. sc(8) .. ',' .. sc(12) .. ',' .. sc(26) .. ',' .. sc(13) .. ',' .. sc(6.5) .. ',' .. sc(6.5) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Ellipse ' .. sc(19) .. ',' .. sc(12) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', 'Line ' .. sc(14) .. ',' .. sc(28) .. ',' .. sc(12) .. ',' .. sc(35) .. ' | StrokeWidth ' .. sc(2) .. ' | Stroke Color #Accent# | StrokeEndCap Round')
    elseif kind == 'storm' then
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Rectangle ' .. sc(8) .. ',' .. sc(11) .. ',' .. sc(26) .. ',' .. sc(13) .. ',' .. sc(6.5) .. ',' .. sc(6.5) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Ellipse ' .. sc(19) .. ',' .. sc(11) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', 'Line ' .. sc(21) .. ',' .. sc(24) .. ',' .. sc(16) .. ',' .. sc(32) .. ' | StrokeWidth ' .. sc(2.2) .. ' | Stroke Color #Warning# | StrokeEndCap Round')
    elseif kind == 'fog' then
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Line ' .. sc(8) .. ',' .. sc(16) .. ',' .. sc(34) .. ',' .. sc(16) .. ' | StrokeWidth ' .. sc(2.5) .. ' | Stroke Color #TextSecondary# | StrokeEndCap Round')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Line ' .. sc(11) .. ',' .. sc(23) .. ',' .. sc(31) .. ',' .. sc(23) .. ' | StrokeWidth ' .. sc(2.5) .. ' | Stroke Color #TextMuted# | StrokeEndCap Round')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', 'Line ' .. sc(14) .. ',' .. sc(30) .. ',' .. sc(28) .. ',' .. sc(30) .. ' | StrokeWidth ' .. sc(2.5) .. ' | Stroke Color #TextMuted# | StrokeEndCap Round')
    else
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape', 'Rectangle ' .. sc(8) .. ',' .. sc(18) .. ',' .. sc(26) .. ',' .. sc(13) .. ',' .. sc(6.5) .. ',' .. sc(6.5) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape2', 'Ellipse ' .. sc(18) .. ',' .. sc(18) .. ',' .. sc(8) .. ',' .. sc(8) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
        SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'Shape3', 'Ellipse ' .. sc(26) .. ',' .. sc(20) .. ',' .. sc(6) .. ',' .. sc(6) .. ' | Fill Color #TextSecondary# | StrokeWidth 0')
    end
end

local triedHttpFallback = false
local activeProvider = 'openmeteo'
local openMeteoHttpUrl = ''
local activeCity = 'Bandung'
local activeLat = '-6.9175'
local activeLon = '107.6191'

local function updateAutoButtonVisual()
    local isAuto = tonumber(SKIN:GetVariable('WeatherAutoLocation') or '1') or 1
    if isAuto == 1 then
        SKIN:Bang('!SetOption', 'MeterAutoBtn', 'Shape', 'Rectangle 0,0,' .. sc(46) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #AccentDim# | StrokeWidth 1 | Stroke Color #AccentBorder#')
        SKIN:Bang('!SetOption', 'MeterAutoLabel', 'FontColor', '#Accent#')
        SKIN:Bang('!SetOption', 'MeterAutoLabel', 'Text', 'Auto')
    else
        SKIN:Bang('!SetOption', 'MeterAutoBtn', 'Shape', 'Rectangle 0,0,' .. sc(46) .. ',' .. sc(22) .. ',' .. sc(7) .. ',' .. sc(7) .. ' | Fill Color #SurfaceFill# | StrokeWidth 1 | Stroke Color #BorderSubtle#')
        SKIN:Bang('!SetOption', 'MeterAutoLabel', 'FontColor', '#TextMuted#')
        SKIN:Bang('!SetOption', 'MeterAutoLabel', 'Text', 'Pin')
    end
end

local function setHeaderCity(city)
    SKIN:Bang('!SetOption', 'MeterLabel', 'Text', 'WEATHER \183 ' .. (city or 'Bandung'))
end

local function fetchWeather(lat, lon, city)
    triedHttpFallback = false
    activeLat = tostring(lat or '-6.9175')
    activeLon = tostring(lon or '107.6191')
    activeCity = (city and city ~= '') and city or 'Bandung'

    local provider = (SKIN:GetVariable('WeatherProvider') or 'OpenMeteo'):lower()
    activeProvider = provider
    local units = (SKIN:GetVariable('WeatherUnits') or 'metric'):lower()
    local apiKey = SKIN:GetVariable('OpenWeatherApiKey') or ''

    setHeaderCity(activeCity)

    local url
    if provider == 'openweather' and apiKey ~= '' then
        url = string.format(
            'https://api.openweathermap.org/data/2.5/weather?lat=%s&lon=%s&units=%s&appid=%s',
            activeLat, activeLon, units, apiKey
        )
        openMeteoHttpUrl = ''
    else
        local tempUnit = (units == 'imperial') and 'fahrenheit' or 'celsius'
        local windUnit = (units == 'imperial') and 'mph' or 'kmh'
        local query = string.format(
            'api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&temperature_unit=%s&wind_speed_unit=%s&timezone=auto&forecast_days=4',
            activeLat, activeLon, tempUnit, windUnit
        )
        url = 'https://' .. query
        openMeteoHttpUrl = 'http://' .. query
    end

    SKIN:Bang('!SetOption', 'MeasureWeatherRaw', 'URL', url)
    SKIN:Bang('!UpdateMeasure', 'MeasureWeatherRaw')
    SKIN:Bang('!CommandMeasure', 'MeasureWeatherRaw', 'Update')
    SKIN:Bang('!UpdateMeter', 'MeterLabel')
    SKIN:Bang('!Redraw')
end

function Initialize()
    local g = tonumber(SKIN:GetVariable('ScaleGlobal')) or 1
    local k = SKIN:GetVariable('ScaleKey')
    local w = (k and tonumber(SKIN:GetVariable(k))) or 1
    S = g * w

    local fallbackCity = SKIN:GetVariable('WeatherCity') or 'Bandung'
    local fallbackLat = SKIN:GetVariable('WeatherLat') or '-6.9175'
    local fallbackLon = SKIN:GetVariable('WeatherLon') or '107.6191'
    local isAuto = tonumber(SKIN:GetVariable('WeatherAutoLocation') or '1') or 1

    setWeatherIcon('partly')
    updateAutoButtonVisual()
    setHeaderCity(fallbackCity)

    if isAuto == 1 then
        SKIN:Bang('!EnableMeasure', 'MeasureGeoRaw')
        SKIN:Bang('!CommandMeasure', 'MeasureGeoRaw', 'Update')
    else
        SKIN:Bang('!DisableMeasure', 'MeasureGeoRaw')
        fetchWeather(fallbackLat, fallbackLon, fallbackCity)
    end
end

function OnGeoSuccess()
    local m = SKIN:GetMeasure('MeasureGeoRaw')
    local raw = m and m:GetStringValue() or ''
    local ok = raw:match('"status"%s*:%s*"success"')
    local city = raw:match('"city"%s*:%s*"([^"]+)"')
    local lat = raw:match('"lat"%s*:%s*([-%d%.]+)')
    local lon = raw:match('"lon"%s*:%s*([-%d%.]+)')

    if ok and lat and lon then
        fetchWeather(lat, lon, (city and city ~= '') and city or (SKIN:GetVariable('WeatherCity') or 'Bandung'))
    else
        OnGeoError()
    end
end

function OnGeoError()
    local fallbackCity = SKIN:GetVariable('WeatherCity') or 'Bandung'
    local fallbackLat = SKIN:GetVariable('WeatherLat') or '-6.9175'
    local fallbackLon = SKIN:GetVariable('WeatherLon') or '107.6191'
    fetchWeather(fallbackLat, fallbackLon, fallbackCity)
end

function ToggleAutoLocation()
    local isAuto = tonumber(SKIN:GetVariable('WeatherAutoLocation') or '1') or 1
    local nextVal = (isAuto == 1) and '0' or '1'
    local settingsFile = SKIN:GetVariable('SettingsFile')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'WeatherAutoLocation', nextVal, settingsFile)
    SKIN:Bang('!SetVariable', 'WeatherAutoLocation', nextVal)
    updateAutoButtonVisual()

    if nextVal == '1' then
        SKIN:Bang('!EnableMeasure', 'MeasureGeoRaw')
        SKIN:Bang('!CommandMeasure', 'MeasureGeoRaw', 'Update')
    else
        SKIN:Bang('!DisableMeasure', 'MeasureGeoRaw')
        local fallbackCity = SKIN:GetVariable('WeatherCity') or 'Bandung'
        local fallbackLat = SKIN:GetVariable('WeatherLat') or '-6.9175'
        local fallbackLon = SKIN:GetVariable('WeatherLon') or '107.6191'
        fetchWeather(fallbackLat, fallbackLon, fallbackCity)
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function ManualSync()
    local isAuto = tonumber(SKIN:GetVariable('WeatherAutoLocation') or '1') or 1
    if isAuto == 1 then
        SKIN:Bang('!EnableMeasure', 'MeasureGeoRaw')
        SKIN:Bang('!CommandMeasure', 'MeasureGeoRaw', 'Update')
    else
        local fallbackCity = SKIN:GetVariable('WeatherCity') or 'Bandung'
        local fallbackLat = SKIN:GetVariable('WeatherLat') or '-6.9175'
        local fallbackLon = SKIN:GetVariable('WeatherLon') or '107.6191'
        fetchWeather(fallbackLat, fallbackLon, fallbackCity)
    end
end

function Update()
    return 0
end

function ParseData()
    local m = SKIN:GetMeasure('MeasureWeatherRaw')
    if not m then return end
    local raw = m:GetStringValue() or ''
    if raw == '' then
        SetOffline()
        return
    end

    local units = (SKIN:GetVariable('WeatherUnits') or 'metric'):lower()
    local windSuffix = (units == 'imperial') and 'mph' or 'km/h'

    -- Open-Meteo format
    local curBlock = raw:match('"current"%s*:%s*(%b{})')
    if curBlock then
        local temp = tonumber(curBlock:match('"temperature_2m"%s*:%s*([-%d%.]+)'))
        local hum  = tonumber(curBlock:match('"relative_humidity_2m"%s*:%s*([-%d%.]+)'))
        local feel = tonumber(curBlock:match('"apparent_temperature"%s*:%s*([-%d%.]+)'))
        local code = tonumber(curBlock:match('"weather_code"%s*:%s*(%d+)')) or 0
        local wind = tonumber(curBlock:match('"wind_speed_10m"%s*:%s*([-%d%.]+)'))

        local info = WMO_MAP[code] or { label = 'Fair', icon = 'partly' }
        setWeatherIcon(info.icon)

        SKIN:Bang('!SetOption', 'MeterTemp', 'Text', round(temp) .. '\176')
        SKIN:Bang('!SetOption', 'MeterCondition', 'Text', info.label)
        SKIN:Bang('!SetOption', 'MeterStats', 'Text',
            string.format('Feels %s\176 \183 %s%% \183 %s %s', round(feel), round(hum), round(wind), windSuffix)
        )

        local dailyBlock = raw:match('"daily"%s*:%s*(%b{})')
        if dailyBlock then
            local dates = parseStringArray(dailyBlock, 'time')
            local tmax  = parseNumberArray(dailyBlock, 'temperature_2m_max')
            local tmin  = parseNumberArray(dailyBlock, 'temperature_2m_min')
            for i = 1, 3 do
                local idx = i + 1
                local dayLbl = dayShortFromISO(dates[idx])
                local hi = round(tmax[idx])
                local lo = round(tmin[idx])
                SKIN:Bang('!SetOption', 'MeterFcDay' .. i, 'Text', dayLbl)
                SKIN:Bang('!SetOption', 'MeterFcVal' .. i, 'Text', hi .. '\176 / ' .. lo .. '\176')
            end
        end

        SKIN:Bang('!UpdateMeter', '*')
        SKIN:Bang('!Redraw')
        return
    end

    -- OpenWeatherMap fallback format
    local mainBlock = raw:match('"main"%s*:%s*(%b{})')
    if mainBlock then
        local temp = tonumber(mainBlock:match('"temp"%s*:%s*([-%d%.]+)'))
        local feel = tonumber(mainBlock:match('"feels_like"%s*:%s*([-%d%.]+)'))
        local hum  = tonumber(mainBlock:match('"humidity"%s*:%s*([-%d%.]+)'))
        local windBlock = raw:match('"wind"%s*:%s*(%b{})') or ''
        local wind = tonumber(windBlock:match('"speed"%s*:%s*([-%d%.]+)'))
        local desc = raw:match('"description"%s*:%s*"([^"]+)"') or 'Clear'
        desc = desc:gsub('^%l', string.upper)

        local low = desc:lower()
        if low:find('rain') or low:find('drizzle') then setWeatherIcon('rain')
        elseif low:find('storm') or low:find('thunder') then setWeatherIcon('storm')
        elseif low:find('clear') then setWeatherIcon('sun')
        elseif low:find('fog') or low:find('mist') then setWeatherIcon('fog')
        else setWeatherIcon('partly') end

        SKIN:Bang('!SetOption', 'MeterTemp', 'Text', round(temp) .. '\176')
        SKIN:Bang('!SetOption', 'MeterCondition', 'Text', desc)
        SKIN:Bang('!SetOption', 'MeterStats', 'Text',
            string.format('Feels %s\176 \183 %s%% \183 %s %s', round(feel), round(hum), round(wind), windSuffix)
        )
        for i = 1, 3 do
            SKIN:Bang('!SetOption', 'MeterFcDay' .. i, 'Text', 'OWM')
            SKIN:Bang('!SetOption', 'MeterFcVal' .. i, 'Text', 'Live')
        end
        SKIN:Bang('!UpdateMeter', '*')
        SKIN:Bang('!Redraw')
        return
    end

    SetOffline()
end

function SetOffline()
    -- If WinINet HTTPS failed due to CRL/OCSP revocation check on Open-Meteo (no API key), retry once over HTTP
    if activeProvider ~= 'openweather' and (not triedHttpFallback) and openMeteoHttpUrl ~= '' then
        triedHttpFallback = true
        SKIN:Bang('!SetOption', 'MeasureWeatherRaw', 'URL', openMeteoHttpUrl)
        SKIN:Bang('!CommandMeasure', 'MeasureWeatherRaw', 'Update')
        return
    end

    setWeatherIcon('cloud')
    SKIN:Bang('!SetOption', 'MeterTemp', 'Text', '--\176')
    SKIN:Bang('!SetOption', 'MeterCondition', 'Text', 'Unavailable \151 click Sync')
    SKIN:Bang('!SetOption', 'MeterStats', 'Text', 'Check connection or Settings.inc')
    for i = 1, 3 do
        SKIN:Bang('!SetOption', 'MeterFcDay' .. i, 'Text', '---')
        SKIN:Bang('!SetOption', 'MeterFcVal' .. i, 'Text', '-- / --')
    end
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end
