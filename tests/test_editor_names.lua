local support = require('tests.support')
package.preload['mq.icons'] = function() return {} end
package.preload['ImGui'] = function() return {} end
package.preload['lfs'] = function() return {} end
local enum = setmetatable({}, { __index = function() return 0 end, })
ImGuiStyleVar, ImGuiCol = enum, enum
local clicked = nil
local titles = {}
ImGui = setmetatable({
    Button = function(label) return label == clicked end,
    SmallButton = function(label) return label == clicked end,
    RadioButton = function(_, value) return value, false end,
    TextColored = function(_, _, _, _, text) table.insert(titles, text) end,
}, { __index = function() return function() end end, })
local helpers = require('utils.uihelpers')
helpers.HelpMarker = function() end
helpers.DrawLabelAndTextInput = function(_, _, value) return value end
helpers.DrawCheckBox = function(_, _, value) return value end
helpers.DrawComboBox = function(_, value) return value end
require('settings.settings').SaveSettings = function() end
require('impl.window')
require('impl.column')
require('impl.property')
require('impl.tab')
require('impl.configurationpanel')
local state = support.state
state.PeerSource = 'actors'
state.Settings = { Columns = {}, Properties = {}, Tabs = {}, Windows = {}, Colors = {}, }
local function build(kind, values)
    local item = require('classes.config.' .. kind)(values)
    return item
end
state.Settings.Properties.hp = build('property', { Name = 'hp', Type = 'Observed', })
state.Settings.Properties.mana = build('property', { Name = 'mana', Type = 'Observed', })
state.Settings.Columns.HP = build('column', { Name = 'HP', Type = 'property', Properties = { all = 'hp', }, })
state.Settings.Tabs[1] = build('tab', { Name = 'General', Columns = { 'HP', }, })
state.Settings.Windows.default = build('window', { Name = 'default', PeerGroup = 'zone', Tabs = { 'General', }, })
local panel = { Name = 'default', clearSelection = function() end, selectItem = function() end, }

local function save(input, button)
    clicked, titles = button, {}
    input.showSaveWarning, input.saveWarningName, input.saveWarningType = true, input.Name, input.Type
    input.warningName, input.warningType = input.Name, input.Type
    input:draw(400, panel)
    return input.Message
end
local editors = {
    { 'column', 'HP', 'Save##newcolumndefault', { Properties = { { 'all', 'mana', }, }, }, 'NewColumn', state.Settings.Columns.HP, },
    { 'property', 'hp', 'Confirm', { Type = 3, }, 'NewProperty', state.Settings.Properties.hp, },
    { 'tab', 'General', 'Save##newtabdefault', { Columns = {}, }, 'NewTab', state.Settings.Tabs[1], },
    { 'window', 'default', 'Save##newwindowdefault', {}, 'NewWindow', state.Settings.Windows.default, },
}
for _, editor in ipairs(editors) do
    local kind, name, button, values, field, existing = unpack(editor)
    local input = require('classes.inputs.' .. kind .. 'input')()
    input.Name = name
    for key, value in pairs(values) do input[key] = value end
    assert(save(input, button) == 'That name is already used.', kind .. ' must not replace an existing name')
    assert(titles[1]:find('^Add New'), titles[1])
    clicked = 'Edit##' .. name
    existing:draw(panel)
    assert(save(panel[field], button) == nil, kind .. ' must save an edit under its own name')
    assert(titles[1]:find('^Edit') and titles[1]:find(name, 1, true), titles[1])
end
assert(state.Settings.Columns.HP.Properties.all == 'hp' and state.Settings.Properties.hp.Type == 'Observed')
assert(#state.Settings.Tabs == 1 and state.Settings.Tabs[1].Columns[1] == 'HP' and state.Settings.Windows.default.Tabs[1] == 'General')

local tabInput = require('classes.inputs.tabinput')()
tabInput.Name, tabInput.Columns = 'Second', { 'HP', }
assert(save(tabInput, 'Save##newtabdefault') == nil and table.concat(state.Settings.Windows.default.Tabs, ',') == 'General,Second', 'A new tab must show in the window')
state.Settings.Windows.default.Tabs = { 'General', }
tabInput.EditedName = 'Second'
save(tabInput, 'Save##newtabdefault')
assert(#state.Settings.Windows.default.Tabs == 1, 'Editing a tab must not add it back to a window')

local columnInput = require('classes.inputs.columninput')()
columnInput.Name, columnInput.Properties = 'Empty', {}
assert(save(columnInput, 'Save##newcolumndefault') == 'Add at least one property.')
columnInput.Type = 2
assert(save(columnInput, 'Save##newcolumndefault') == 'Enter an action.' and not state.Settings.Columns.Empty)

local configPanel = require('classes.config.configurationpanel')('default')
ImGuiTreeNodeFlags = enum
ImGui.TreeNodeEx = function(label) return label == 'Properties##default' or label == 'Columns##default' or label == 'Tabs##default' or label == 'Windows##default' end
ImGui.Selectable = function(label, selected) return selected or label == clicked, label == clicked end
for kind, drawName in pairs({ Property = 'drawPropertiesTreeSelector', Column = 'drawColumnTreeSelector', Tab = 'drawTabTreeSelector', Window = 'drawWindowTreeSelector', }) do
    local edited = require('classes.inputs.' .. kind:lower() .. 'input')()
    edited.EditedName = 'Old'
    configPanel['New' .. kind] = edited
    configPanel.SelectedItemType = 'addnew' .. kind:lower()
    clicked = nil
    configPanel[drawName](configPanel)
    assert(configPanel['New' .. kind] == edited, 'An open edit form must stay open on the next frame')
    clicked = 'Add new ' .. kind:lower() .. '...'
    configPanel[drawName](configPanel)
    assert(configPanel['New' .. kind] ~= edited and not configPanel['New' .. kind].EditedName, 'Add new must replace an open edit form')
end

clicked = nil
local function edit(kind, name, newName, button)
    local input = require('classes.inputs.' .. kind .. 'input')()
    local existing = kind == 'tab' and require('utils.utils').GetTabByName(name) or state.Settings[kind == 'property' and 'Properties' or kind == 'column' and 'Columns' or 'Windows'][name]
    input = input['from' .. kind:sub(1, 1):upper() .. kind:sub(2)](input, existing)
    input.Name, input.EditedName = newName, name
    return save(input, button)
end
state.Settings.Properties.other = build('property', { Name = 'other', Type = 'Observed', DependsOnName = 'hp', DependsOnValue = '1', })
state.Settings.Properties.linked = build('property', { Name = 'linked', Type = 'Spawn', FromIDProperty = 'hp', })
state.Settings.Windows.default.Theme, state.Settings.Windows.default.Transparency, state.Settings.Windows.default.SavePos = 'Kept', true, false
assert(edit('property', 'hp', 'health', 'Confirm') == nil and not state.Settings.Properties.hp and state.Settings.Properties.health)
assert(state.Settings.Columns.HP.Properties.all == 'health' and state.Settings.Properties.other.DependsOnName == 'health' and state.Settings.Properties.linked.FromIDProperty == 'health')
assert(edit('column', 'HP', 'Health', 'Save##newcolumndefault') == nil and not state.Settings.Columns.HP and state.Settings.Tabs[1].Columns[1] == 'Health')
local tabCount = #state.Settings.Tabs
assert(edit('tab', 'General', 'Main', 'Save##newtabdefault') == nil and #state.Settings.Tabs == tabCount and state.Settings.Tabs[1].Name == 'Main')
assert(table.concat(state.Settings.Windows.default.Tabs, ',') == 'Main', 'A renamed tab must stay in its window')
local before = state.Settings.Windows.default
assert(edit('window', 'default', 'Raid', 'Save##newwindowdefault') == nil and not state.Settings.Windows.default)
assert(state.Settings.Windows.Raid.Name == 'Raid' and state.Settings.Windows.Raid.Theme == 'Kept' and state.Settings.Windows.Raid.Transparency and state.Settings.Windows.Raid.SavePos == false and state.Settings.Windows.Raid.Tabs[1] == 'Main')
assert(before.Name == 'default', 'The window being drawn must keep its name until the frame ends')

state.Settings.Columns.Name = { Name = 'Name', IncludeLevel = true, }
state.Settings.Properties['Me.Level'] = build('property', { Name = 'Me.Level', Type = 'Observed', })

for _, stale in ipairs({ { 'property', 'health', 'Confirm', state.Settings.Properties, }, { 'column', 'Health', 'Save##newcolumndefault', state.Settings.Columns, },
    { 'window', 'Raid', 'Save##newwindowdefault', state.Settings.Windows, }, { 'tab', 'Main', 'Save##newtabdefault', }, }) do
    local kind, name, button, section = unpack(stale)
    local input = require('classes.inputs.' .. kind .. 'input')()
    local existing = section and section[name] or state.Settings.Tabs[1]
    input = input['from' .. kind:sub(1, 1):upper() .. kind:sub(2)](input, existing)
    input.EditedName, input.Name = 'Gone', 'Gone'
    assert(save(input, button) == 'This item was renamed or deleted in another window.', kind)
    assert(not (section and section.Gone) and not require('utils.utils').GetTabByName('Gone'), kind .. ' must not come back under its old name')
end
ImGuiInputTextFlags = enum
ImGui.InputText = function(_, value) return value, false end
local mappingInput = require('classes.inputs.columninput')()
mappingInput.Name, mappingInput.Properties, mappingInput.Mappings, mappingInput.MappingCount = 'Mapped', { { 'all', 'health', }, }, { { 'TRUE', 'a', }, { 'TRUE', 'b', }, }, 2
assert(save(mappingInput, 'Save##newcolumndefault'):find('more than one mapping row', 1, true) and not state.Settings.Columns.Mapped)
mappingInput.Mappings[2][1] = 'FALSE'
assert(save(mappingInput, 'Save##newcolumndefault') == nil and state.Settings.Columns.Mapped.Mappings.FALSE == 'b')
local thresholdInput = require('classes.inputs.columninput')()
thresholdInput.Name, thresholdInput.Properties, thresholdInput.Thresholds, thresholdInput.ThresholdCount = 'Limits', { { 'all', 'health', }, }, { 'abc', '50', }, 2
assert(save(thresholdInput, 'Save##newcolumndefault') == 'Thresholds must be numbers.' and not state.Settings.Columns.Limits)
thresholdInput.Thresholds = { 'nan', }
assert(save(thresholdInput, 'Save##newcolumndefault') == 'Thresholds must be numbers.')
thresholdInput.Thresholds = { '-5', '35.5', }
assert(save(thresholdInput, 'Save##newcolumndefault') == nil and state.Settings.Columns.Limits.Thresholds[2] == 35.5)

state.IsUsingNetBots, state.NetBotsCheckPending = false, false
local duplicate = require('classes.inputs.propertyinput')()
duplicate.Name, duplicate.Type = 'health', 2
assert(save(duplicate, 'Confirm') == 'That name is already used.' and not state.IsUsingNetBots and not state.NetBotsCheckPending, 'A refused property must not load the NetBots plugins')

local buttons = {}
ImGui.SmallButton = function(label) table.insert(buttons, label) return false end
state.Settings.Properties['Me.Class'] = build('property', { Name = 'Me.Class', Type = 'Observed', })
state.ClassVar = 'Me.Class'
state.Settings.Properties['Me.Class']:draw(panel)
assert(#buttons == 0, 'The class property in use must not be deletable')
state.ClassVar = 'Me.Class.ShortName'
state.Settings.Properties['Me.Class']:draw(panel)
assert(#buttons == 2)
buttons = {}
for _, includeLevel in ipairs({ true, false, }) do
    state.Settings.Columns.Name.IncludeLevel = includeLevel
    state.Settings.Properties['Me.Level']:draw(panel)
end
assert(#buttons == 0, 'Me.Level must not be deletable, even while Name includes Level is off')
