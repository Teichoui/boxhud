local support = require('tests.support')
local character = support.Character('alice', nil)
character:drawColumnButton('Tell', '/tell #botName# hello')
local command = support.state.CommandQueue[1] and support.state.CommandQueue[1].command or support.state.StoredCommand
assert(command == '/tell alice hello', 'Local custom buttons must replace #botName#')
