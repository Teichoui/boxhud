local support = require('tests.support')
local state = support.state
local shown = nil
ImGui.PushStyleColor = function() end
ImGui.PopStyleColor = function() end
ImGui.Text = function(text) shown = text end
ImGuiCol = { Text = 0, }
state.Settings.Colors = { Default = { 1, 1, 1, }, True = { 0, 1, 0, }, False = { 1, 0, 0, }, }
state.Characters.bob = support.Character('bob')
state.Characters.bob.ClassName = 'shd'
state.Characters.cat = support.Character('cat')
state.Characters.dan = support.Character('dan')
state.Characters.dan.ActorValues = { ['Me.Class.ShortName'] = 'CLR', }
local character = support.Character('ann')
character.ClassName = 'war'
local function display(property, value, mappings)
    character.Properties = { BotInZone = true, [property] = value, }
    shown = nil
    character:drawColumnProperty({ Properties = { all = property, }, Mappings = mappings, })
    return shown
end
local function check(property, value, expected, mappings)
    local actual = display(property, value, mappings)
    assert(actual == expected, string.format('%s %s: expected %s, got %s', property, tostring(value), tostring(expected), tostring(actual)))
end
check('Group.Leader', 'Bob', 'Bob')
state.Anonymize = true
check('Group.Leader', 'Bob', 'SHD')
check('Group.Leader', 'Cat', 'UNKNOWN')
check('Group.Leader', 'Dan', 'CLR')
check('Group.Leader', 'Stranger', 'UNKNOWN')
check('Group.Leader.Name', 'Stranger', 'UNKNOWN')
check('Group.Leader', '', '')
check('Group.Leader', 'NULL', nil)
check('Group.Leader', 'x', 'SHD', { x = 'Bob', })
check('Target.CleanName', 'Bob', 'SHD')
check('Target.CleanName', "Bob's corpse", "SHD's corpse")
check('Target.CleanName', 'Bob`s pet', 'SHD`s pet')
check('Target.CleanName', 'a gnoll', 'a gnoll')
check('Me.Casting.Name', 'Bob of Wolf', 'Bob of Wolf')
check('CWTN.Paused', 'TRUE', 'TRUE')
check('CWTN.Paused', true, 'true')
state.Anonymize = false
check('Group.Leader', 'Stranger', 'Stranger')
support.mq.parse = function(text) return text end
local comms = require('utils.comms')
local function commandError(target)
    local message = nil
    printf = function(text, ...) message = string.format(text, ...) end
    comms.queueCommand('/sit', target)
    comms.processCommands()
    return message or ''
end
assert(commandError('Bob'):find('Bob', 1, true))
state.Anonymize = true
assert(commandError('Bob'):find('SHD', 1, true) and not commandError('Bob'):find('Bob', 1, true), 'Command errors must not show the name')
assert(commandError('Stranger'):find('UNKNOWN', 1, true))
