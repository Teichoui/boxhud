local support = require('tests.support')
local comms = require('utils.comms')
local utils = require('utils.utils')
local WindowState = require('classes.hud.windowstate')
require('impl.windowstate')
support.state.PeerSource = 'actors'
support.state.Settings.Windows = {default = {PeerGroup = 'all'}}
local peers = {'ann', 'bobc'}
comms.getPeers = function() return peers end
local window = WindowState('default', 'all', nil)
window:refreshPeers()
window.PeersDirty = false
window.SortedPeers = window.Peers
peers = {'annb', 'obc'}
window:refreshPeers()
assert(window.Peers == peers, 'Different names with identical concatenation must replace the peer list')
assert(window.PeersDirty and window.SortedPeers == nil, 'A changed peer list must invalidate sorted rows')
assert(support.state.Characters.annb and support.state.Characters.obc, 'Replacement peers must have character records')
assert(utils.DoTablesMatch({'ann', 'bobc'}, {'ann', 'bobc'}))
assert(not utils.DoTablesMatch({'ann'}, {'ann', 'bobc'}))
support.state.Settings.Windows = {}
window:refreshPeers()
assert(#window.Peers == 2, 'Refreshing a deleted window must do nothing')
