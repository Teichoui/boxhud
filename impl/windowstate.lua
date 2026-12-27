local Character = require 'classes.hud.character'
local WindowState = require 'classes.hud.windowstate'
local utils = require 'utils.utils'
local comms = require 'utils.comms'
local state = require 'state'

function WindowState:refreshToons()
    local windowSettings = state.Settings.Windows[self.Name]
    if not windowSettings then return end
    self.ToonGroup = windowSettings.PeerGroup or 'zone'
    local toons = {}
    if state.PeerSource == 'actors' then
        toons = comms.getToons(self.ToonGroup)
    else
        local netBots = utils.getNetBots()
        toons = utils.Split(netBots and netBots.Client() or '', ' ')
        for index, name in ipairs(toons) do toons[index] = name:lower() end
        table.sort(toons)
    end

    if not self.Toons or not utils.DoTablesMatch(self.Toons, toons) then
        self.Toons = toons
        self.ToonsDirty = true
        self.SortedToons = nil
    end
    for _,toonName in ipairs(self.Toons) do
        if not state.Characters[toonName] then
            state.Characters[toonName] = Character(toonName,nil)
        end
    end
end
