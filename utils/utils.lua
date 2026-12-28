--- @type Mq
local mq = require 'mq'
local state = require 'state'

function print_msg(msg, ...) printf('\at[\ayBOXHUD\at] \at' .. msg, ...) end
function print_err(msg, ...) printf('\at[\ayBOXHUD\at] \ar' .. msg, ...) end

local utils = {}

local theme = nil
local themeFile = mq.configDir..'/MyThemeZ.lua'
function utils.loadTheme()
    if theme then return theme end
    if utils.FileExists(themeFile) then
        local customTheme, failure = utils.LoadTable(themeFile)
        if customTheme and type(customTheme.Theme) == 'table' then
            theme = customTheme
            return theme
        end
        print_err('Unable to load themes from \ayMyThemeZ.lua\ar, using the included themes: %s', failure or 'no Theme table')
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
            print_msg("Plugin \ayMQ2EQBC\ax is required. Loading it now.")
            mq.cmd('/plugin mq2eqbc noauto')
        end
        if not mq.TLO.Plugin('mq2netbots').IsLoaded() then
            print_msg("Plugin \ayMQ2NetBots\ax is required. Loading it now.")
            mq.cmd('/plugin mq2netbots noauto')
        end
    end
end

utils.getNetBots = function()
    if state.IsUsingNetBots and mq.TLO.Plugin('mq2netbots').IsLoaded() then return mq.TLO.NetBots end
    return nil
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
