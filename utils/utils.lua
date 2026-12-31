--- @type Mq
local mq = require 'mq'
local state = require 'state'

function printMsg(msg, ...) printf('\at[\ayBOXHUD\at] \at' .. msg, ...) end
function printErr(msg, ...) printf('\at[\ayBOXHUD\at] \ar' .. msg, ...) end

local utils = {}

local theme = nil
local themeFile = mq.configDir..'/MyThemeZ.lua'

local function isEnumId(id, count)
    return type(id) == 'number' and id >= 0 and id < count and id % 1 == 0
end

local function isVectorStyle(styleId)
    for _, name in ipairs({'WindowPadding', 'WindowMinSize', 'WindowTitleAlign', 'FramePadding', 'ItemSpacing', 'ItemInnerSpacing', 'CellPadding',
        'TableAngledHeadersTextAlign', 'ButtonTextAlign', 'SelectableTextAlign', 'SeparatorTextAlign', 'SeparatorTextPadding'}) do
        if ImGuiStyleVar[name] == styleId then return true end
    end
    return false
end

local function isTheme(entry)
    if type(entry) ~= 'table' or type(entry.Name) ~= 'string' or type(entry.Color) ~= 'table' then return false end
    for colorId, colorData in pairs(entry.Color) do
        if type(colorData) ~= 'table' or not utils.IsColor(colorData.Color) then return false end
        if colorData.PropertyName == 'COUNT' or not ImGuiCol[colorData.PropertyName] and not isEnumId(colorId, ImGuiCol.COUNT) then return false end
        if colorData.Color[4] ~= nil and type(colorData.Color[4]) ~= 'number' then return false end
    end
    if not entry.Style then return true end
    if type(entry.Style) ~= 'table' then return false end
    for styleId, styleData in pairs(entry.Style) do
        if type(styleData) ~= 'table' then return false end
        local namedId = ImGuiStyleVar[styleData.PropertyName]
        if styleData.PropertyName == 'COUNT' or not namedId and not isEnumId(styleId, ImGuiStyleVar.COUNT) then return false end
        if styleData.Size ~= nil and isVectorStyle(namedId or styleId) then return false end
        if styleData.Size == nil and styleData.X ~= nil and not isVectorStyle(namedId or styleId) then return false end
        if styleData.Size ~= nil and type(styleData.Size) ~= 'number' then return false end
        if styleData.Size == nil and styleData.X ~= nil and (type(styleData.X) ~= 'number' or type(styleData.Y) ~= 'number') then return false end
    end
    return true
end

function utils.loadTheme()
    if theme then return theme end
    if utils.FileExists(themeFile) then
        local customTheme, failure = utils.LoadTable(themeFile)
        if customTheme and type(customTheme.Theme) == 'table' then
            for _, key in ipairs(utils.TableKeys(customTheme.Theme)) do
                if not isTheme(customTheme.Theme[key]) then
                    printErr('Theme \ay%s\ar in \ayMyThemeZ.lua\ar is not valid, ignoring it', tostring(key))
                    customTheme.Theme[key] = nil
                end
            end
            if next(customTheme.Theme) then
                theme = customTheme
                return theme
            end
        end
        printErr('Unable to load themes from \ayMyThemeZ.lua\ar, using the included themes: %s', failure or 'no valid themes')
    end
    theme = require('settings.themes')
    return theme
end

utils.LoadTable = function(path)
    local chunk, failure = loadfile(path)
    if not chunk then return nil, failure end
    local succeeded, result = pcall(chunk)
    if succeeded and type(result) == 'table' then return result end
    return nil, succeeded and 'file did not return a table' or tostring(result)
end

utils.FileExists = function(path)
    local file = io.open(path, "r")
    if file ~= nil then io.close(file) return true else return false end
end

utils.IsLocked = function(path)
    local file, _, errorCode = io.open(path, 'r')
    if file then io.close(file) end
    return not file and errorCode ~= 2
end

utils.IsWritable = function(path)
    local file = io.open(path, 'a')
    if not file then return false end
    io.close(file)
    return true
end

utils.CopyFile = function(source, dest)
    local file = io.open(source, 'r')
    if not file then return false end
    local contents = file:read('*a')
    io.close(file)
    file = io.open(dest, 'w')
    if not file then return false end
    local written = file:write(contents)
    return io.close(file) and written ~= nil
end

-- Split a string using the provided separator, | by default
utils.Split = function(input, sep)
    if sep == nil then
        sep = "|"
    end
    local parts = {}
    for str in string.gmatch(input, "([^"..sep.."]+)") do
        table.insert(parts, str)
    end
    return parts
end

-- Create a table of {key:true, ..} from a list for checking a value is in the list
utils.Set = function(list)
    local set = {}
    for _, value in ipairs(list) do set[value] = true end
    return set
end

utils.TitleCase = function(phrase)
    local result = string.gsub( phrase, "(%a)([%w_']*)",
        function(first, rest)
            return first:upper() .. rest:lower()
        end
    )
    return result
end

utils.TableKeys = function(values)
    local keys = {}
    for key in pairs(values) do table.insert(keys, key) end
    return keys
end

utils.TableClone = function(org)
    return {unpack(org)}
end

utils.IsColor = function(value)
    return type(value) == 'table' and type(value[1]) == 'number' and type(value[2]) == 'number' and type(value[3]) == 'number'
end

utils.NamedTables = function(values)
    local tables = {}
    if type(values) ~= 'table' then return tables end
    for name, entry in pairs(values) do
        if type(name) == 'string' and type(entry) == 'table' then tables[name] = entry end
    end
    return tables
end

utils.DoTablesMatch = function(leftNames, rightNames)
    if #leftNames ~= #rightNames then return false end
    for index, name in ipairs(leftNames) do
        if name ~= rightNames[index] then return false end
    end
    return true
end

-- Load required plugins
utils.PluginCheck = function()
    if state.NetBotsCheckPending then
        state.NetBotsCheckPending = false
        if not mq.TLO.Plugin('mq2eqbc').IsLoaded() then
            printMsg("Plugin \ayMQ2EQBC\ax is required. Loading it now.")
            mq.cmd('/plugin mq2eqbc noauto')
        end
        if not mq.TLO.Plugin('mq2netbots').IsLoaded() then
            printMsg("Plugin \ayMQ2NetBots\ax is required. Loading it now.")
            mq.cmd('/plugin mq2netbots noauto')
        end
    end
end

utils.ReadNetBots = function(member)
    if not state.IsUsingNetBots or not mq.TLO.Plugin('mq2netbots').IsLoaded() then return nil end
    local value = mq.parse('${NetBots'..member..'}')
    return value ~= 'NULL' and value or nil
end

utils.IsNetBotsMember = function(name)
    return tonumber(mq.parse('${Type[NetBots].Member['..name..']}')) ~= nil
end

utils.GetTabByName = function(tabName)
    for _,tab in ipairs(state.Settings['Tabs']) do
        if tab['Name'] == tabName then
            return tab
        end
    end
    return nil
end

return utils
