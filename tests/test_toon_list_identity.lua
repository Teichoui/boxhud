local support = require('tests.support')
local comms = require('utils.comms')
local utils = require('utils.utils')
local WindowState = require('classes.hud.windowstate')
require('impl.windowstate')
support.state.PeerSource = 'actors'
support.state.Settings.Windows = {default = {PeerGroup = 'all'}}
local toons = {'ann', 'bobc'}
comms.getToons = function() return toons end
local window = WindowState('default', 'all', nil)
window:refreshToons()
window.ToonsDirty = false
window.SortedToons = window.Toons
toons = {'annb', 'obc'}
window:refreshToons()
assert(window.Toons == toons, 'Different names with identical concatenation must replace the toon list')
assert(window.ToonsDirty and window.SortedToons == nil, 'A changed toon list must invalidate sorted rows')
assert(support.state.Characters.annb and support.state.Characters.obc, 'Replacement toons must have character records')
assert(utils.DoTablesMatch({'ann', 'bobc'}, {'ann', 'bobc'}))
assert(not utils.DoTablesMatch({'ann'}, {'ann', 'bobc'}))
support.state.Settings.Windows = {}
window:refreshToons()
assert(#window.Toons == 2, 'Refreshing a deleted window must do nothing')
