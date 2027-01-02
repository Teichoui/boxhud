local support = require('tests.support')
local character = support.Character('alice')
character.Properties = {}
ImGui.BeginDisabled = function() end
ImGui.EndDisabled = function() end
character:drawCmdButton('Invite', '/invite %s')
assert(#support.sentCommands == 0, 'Render actions must queue commands until the main loop')
assert(#support.queuedCommands > 0 or #support.state.CommandQueue > 0 or support.state.StoredCommand, 'Render action must retain its pending command')
local logged = nil
printf = function(...) logged = string.format(...) end
ImGuiInputTextFlags = {EnterReturnsTrue = 1}
ImGui.BeginPopupContextItem = function() return true end
ImGui.SmallButton = function() return false end
ImGui.Text = function() end
ImGui.SameLine = ImGui.Text
ImGui.EndPopup = ImGui.Text
ImGui.BeginMenu = function() return false end
ImGui.InputText = function() return '/echo 50% %s', true end
character:drawContextMenu()
assert(logged:find('/echo 50% %s', 1, true))
assert(support.state.CommandQueue[2].command == '/echo 50% %s')
assert(#support.sentCommands == 0)
ImGui.InputText = function() return '', false end
ImGui.BeginMenu = function() return true end
ImGui.EndMenu = ImGui.Text
ImGui.SmallButton = function(label) return label == 'Exit now##alice' end
character:drawContextMenu()
assert(support.state.CommandQueue[3].command == '/dex alice /exit' and #support.sentCommands == 0)
