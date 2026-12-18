local support = {
    observed = {},
    sentCommands = {},
    queuedCommands = {},
    ownName = 'Alice',
}

local function spawnValue()
    return setmetatable({
        ID = function() return 7 end,
        Invis = function() return false end,
        Type = function() return 'PC' end,
        Distance3D = function() return 10 end,
    }, { __call = function() return support.ownName end, })
end

support.mq = {
    luaDir = 'lua',
    configDir = 'config',
    TLO = {
        Me = {
            CleanName = function() return support.ownName end,
            DisplayName = function() return support.ownName end,
            Name = function() return support.ownName end,
        },
        EverQuest = {
            Server = function() return 'test' end,
            GameState = function() return 'INGAME' end,
        },
        DanNet = function()
            return {
                Observe = function(propertyName)
                    return function() return support.observed[propertyName] end
                end,
            }
        end,
        Spawn = function() return spawnValue() end,
        Plugin = function() return { IsLoaded = function() return false end, } end,
    },
    cmd = function(command) table.insert(support.sentCommands, command) end,
    cmdf = function(command, ...) table.insert(support.sentCommands, string.format(command, ...)) end,
    gettime = function() return 100 end,
}

package.preload['mq'] = function() return support.mq end
package.preload['settings.settings'] = function() return {} end
package.preload['actors'] = function() return {} end
ImGui = {
    SmallButton = function() return true end,
    CloseCurrentPopup = function() end,
}
printf = function() end
require('impl.character')
support.Character = require('classes.hud.character')
support.state = require('state')
support.state.MyName = support.ownName
support.state.CommandQueue = {}
return support
