local support = require('tests.support')
local Column = require('classes.config.column')
printf = function(...) return string.format(...) end
support.state.Settings.Properties = {}
local valid = Column({Name = 'HP%', Type = 'unknown'}):validate()
assert(valid == false, 'A column name with a percent sign must report its error instead of failing to format it')
local shown = {}
ImGui.PushStyleColor = function() end
ImGui.PopStyleColor = function() end
ImGui.SetCursorPosX = function() end
ImGui.GetCursorPosX = function() return 0 end
ImGui.GetColumnWidth = function() return 0 end
ImGui.CalcTextSize = function() return 0 end
ImGui.GetScrollX = function() return 0 end
ImGui.Text = function(text) table.insert(shown, text) end
ImGuiCol = {Text = 0}
support.state.Settings.Colors = {Default = {1, 1, 1}}
local character = support.Character('bob', nil)
character.Properties = {BotInZone = true, ['Me.Gold'] = 'inf'}
character:drawColumnProperty({Properties = {all = 'Me.Gold'}, Prettify = true})
character.Properties['Me.Gold'] = '1234567'
character:drawColumnProperty({Properties = {all = 'Me.Gold'}, Prettify = true})
assert(shown[1] == 'inf' and shown[2] == '1,234,567', 'Prettify must leave inf as text and group digits')
