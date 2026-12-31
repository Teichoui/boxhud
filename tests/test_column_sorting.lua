local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol, ImGuiTableFlags, ImGuiTableColumnFlags = enum, enum, enum, enum
ImGuiSortDirection = { Ascending = 1, }
bit32 = { bor = function() return 0 end, }
ImGuiListClipper = { new = function()
    return { Begin = function() end, Step = function() return false end, End = function() end, }
end, }
local sortSpecs = nil
ImGui = setmetatable({
    BeginTable = function() return true end,
    TableGetSortSpecs = function() return sortSpecs end,
}, { __index = function() return function() end end, })
require('impl.window')
local Window = require('classes.config.window')
local state = support.state
state.Settings = { Tabs = {}, Columns = {
    Name = { Name = 'Name', },
    ['Spell/Disc'] = { Name = 'Spell/Disc', Properties = { all = 'cast', melee = 'disc', }, },
    Buff = { Name = 'Buff', InZone = true, Properties = { all = 'buff', }, },
    ['MP%'] = { Name = 'MP%', Properties = { caster = 'mana', }, },
}, }
local function add(name, class, properties)
    state.Characters[name] = support.Character(name)
    state.Characters[name].ClassName = class
    state.Characters[name].Properties = properties
end
add('ann', 'war', { cast = '', disc = 'Zeal', })
add('bob', 'clr', { cast = 'Heal', disc = '', mana = '90', })
add('cat', 'war', { cast = '', disc = 'Aegis', })
add('dan', 'wiz', { cast = 'Bolt', mana = '100', })
add('eve', 'wiz', nil)
local window = Window({ Name = 'default', Tabs = {}, })
local function sorted(column, direction)
    state.WindowStates.default = { Toons = { 'ann', 'bob', 'cat', 'dan', 'eve', }, }
    sortSpecs = { SpecsDirty = true, SpecsCount = 1, Specs = function() return { ColumnUserID = 2, SortDirection = direction, } end, }
    window:drawTableTab({ 'Name', column, }, 'tab')
    return table.concat(state.WindowStates.default.SortedToons, ',')
end
assert(sorted('Spell/Disc', 1) == 'eve,cat,dan,bob,ann', 'Class-specific columns must sort by the value each toon shows')
assert(sorted('Spell/Disc', 2) == 'ann,bob,dan,cat,eve')
assert(sorted('MP%', 2) == 'dan,bob,ann,cat,eve', 'Columns without an all property must sort by their value')
state.Characters.ann.Properties = { buff = '3', BotInZone = true, }
state.Characters.bob.Properties = { buff = '9', BotInZone = false, }
assert(sorted('Buff', 2) == 'ann,bob,cat,dan,eve', 'Values hidden for toons in another zone must not affect sorting')
