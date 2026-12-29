local path = os.tmpname():gsub('\\', '/')
local folder, name = path:match('^(.*)/([^/]+)$')
local contents = nil
package.preload['mq'] = function()
    return {
        TLO = { EverQuest = { Server = function() return 'Test' end, }, }, luaDir = 'lua', configDir = folder, exit = function() end,
        pickle = function(target) local file = assert(io.open(target, 'w')) file:write(contents) file:close() end,
    }
end
package.preload['actors'] = function() return {} end
local messages = {}
printf = function(text, ...) table.insert(messages, string.format(text, ...)) end
require('utils.utils')
local settings = require('settings.settings')
require('state').MyName = 'Alice'
local function read(target)
    local file = io.open(target)
    if not file then return nil end
    local text = file:read('*a')
    file:close()
    return text
end
local function write(target, text) local file = assert(io.open(target, 'w')) file:write(text) file:close() end
local renameFile = os.rename
write(path, 'return {}')
settings.LoadSettings({ name, })
contents = 'return {First=1}'
assert(settings.SaveSettings() and read(path) == contents and not read(path .. '.new') and not read(path .. '.old'))
contents = 'return {Second='
assert(not settings.SaveSettings() and read(path) == 'return {First=1}' and not read(path .. '.new'), 'A save cut off partway must keep the old settings')
assert(messages[#messages]:find('Could not write', 1, true))
contents = 'return {Third=3}'
os.rename = function(source, target) if source:find('%.new$') then return nil end return renameFile(source, target) end
assert(not settings.SaveSettings() and read(path) == 'return {First=1}', 'The old settings must come back when the new file cannot be moved')
os.rename = renameFile
renameFile(path, path .. '.old')
assert(settings.LoadSettings({ name, }) and read(path) == 'return {First=1}', 'Settings left under .old must be used again')
renameFile(path, path .. '.old')
os.rename = function() return nil end
assert(not settings.LoadSettings({ name, }) and not read(path) and read(path .. '.old') == 'return {First=1}', 'Defaults must not replace settings that could not be restored')
assert(not settings.SaveSettings() and read(path .. '.old') == 'return {First=1}', 'A failed save must not delete the only good copy')
os.rename = renameFile
local openFile = io.open
io.open = function(target, mode) if target == path .. '.old' then return nil, 'Permission denied', 13 end return openFile(target, mode) end
assert(not settings.LoadSettings({ name, }), 'Defaults must not load while the .old copy is locked')
io.open = openFile
assert(settings.LoadSettings({ name, }) and read(path) == 'return {First=1}')
os.remove(path)
