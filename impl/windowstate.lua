local Character = require 'classes.hud.character'
local WindowState = require 'classes.hud.windowstate'
local utils = require 'utils.utils'
local comms = require 'utils.comms'
local state = require 'state'

--- @type Mq
local mq = require 'mq'

function WindowState:refreshPeers()
    local windowSettings = state.Settings.Windows[self.Name]
    if not windowSettings then return end
    self.PeerGroup = windowSettings.PeerGroup or 'zone'
    local t = {}
    if state.PeerSource == 'actors' then
        t = comms.getPeers(self.PeerGroup)
    else
        local netBots = utils.getNetBots()
        t = utils.Split(netBots and netBots.Client() or '', ' ')
        for index, name in ipairs(t) do t[index] = name:lower() end
        table.sort(t)
    end

    if not self.Peers or not utils.DoTablesMatch(self.Peers, t) then
        self.Peers = t
        self.PeersDirty = true
        self.SortedPeers = nil
    end
    for _,peerName in ipairs(self.Peers) do
        if not state.Characters[peerName] then
            state.Characters[peerName] = Character(peerName,nil)
        end
    end
end
