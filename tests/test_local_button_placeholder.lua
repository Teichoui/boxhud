local support = require('tests.support')
local character = support.Character('alice')
character:drawColumnButton('Tell', '/tell #botName# hello')
local command = support.state.CommandQueue[1] and support.state.CommandQueue[1].command or support.state.StoredCommand
assert(command == '/tell alice hello', 'Local custom buttons must replace #botName#')
local drawn = 0
ImGui.SmallButton = function() drawn = drawn + 1 return false end
character:drawColumnButton('Port', '/sit', 'dru,wiz')
assert(drawn == 0, 'A toon with no class yet must not get a class button')
character.ClassName = 'war'
character:drawColumnButton('Port', '/sit', 'dru,wiz')
assert(drawn == 0, 'Other classes must not get the button')
character.ClassName = 'wiz'
character:drawColumnButton('Port', '/sit', 'dru,wiz')
character:drawColumnButton('Port', '/sit')
assert(drawn == 2)
local Column = require('classes.config.column')
local column = Column({ Name = 'Port', Type = 'button', Action = '/sit', Classes = ' DRU, wiz', })
assert(column:validate() and column.Classes == 'dru,wiz')
column.Classes = ' , '
assert(column:validate() and column.Classes == nil, 'A blank class list must mean every class')
for _, classes in ipairs({ 'druid', 'er,', 5, true, }) do
    column.Classes = classes
    assert(not column:validate(), 'Unknown classes must be refused')
end
