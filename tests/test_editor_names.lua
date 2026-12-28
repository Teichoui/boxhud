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
ImGui.Selectable = function(label) return label == clicked end
for kind, drawName in pairs({ Property = 'drawPropertiesTreeSelector', Column = 'drawColumnTreeSelector', Tab = 'drawTabTreeSelector', Window = 'drawWindowTreeSelector', }) do
    local edited = require('classes.inputs.' .. kind:lower() .. 'input')()
    edited.EditedName = 'Old'
    configPanel['New' .. kind] = edited
    configPanel.SelectedItemType = 'addnew' .. kind:lower()
    clicked = 'Add new ' .. kind:lower() .. '...'
    configPanel[drawName](configPanel)
    assert(configPanel['New' .. kind] ~= edited and not configPanel['New' .. kind].EditedName, 'Add new must replace an open edit form')
end
