package.preload['mq'] = function() return { TLO = {}, configDir = 'config', luaDir = 'lua', } end
package.preload['actors'] = function() return {} end
package.preload['lfs'] = function() return {} end
local errors = 0
printf = function() errors = errors + 1 end
local settings = require('settings.settings')
local state = require('state')
for index = 1, 200 do
    state.Settings = { Properties = {}, Columns = {}, }
    local first, second, third = 'A' .. index, 'B' .. index * 7, 'C' .. index * 13
    settings.ImportSettings({ Properties = {
        [first] = { Type = 'Observed', DependsOnName = second, DependsOnValue = 'x', selected = true, },
        [second] = { Type = 'Observed', selected = true, },
        [third] = { Type = 'Spawn', FromIDProperty = first, selected = true, },
    }, })
    for _, name in ipairs({ first, second, third, }) do
        assert(state.Settings.Properties[name], 'Selected properties must import whatever their order')
    end
end
assert(errors == 0)
for index = 1, 50 do
    state.Settings = { Properties = {}, Columns = {}, }
    local first, second = 'A' .. index, 'B' .. index * 7
    settings.ImportSettings({ Properties = {
        [first] = { Type = 'Observed', FromIDProperty = second, selected = true, },
        [second] = { Type = 'Observed', DependsOnName = first, DependsOnValue = '1', selected = true, },
    }, })
    assert(state.Settings.Properties[first] and state.Settings.Properties[second], 'Fields unused by a property type must not affect importing')
end
assert(errors == 0)
state.Settings = { Properties = {}, Columns = {}, }
settings.ImportSettings({ Properties = {
    Loop = { Type = 'Observed', DependsOnName = 'Pool', DependsOnValue = 'x', selected = true, },
    Pool = { Type = 'Observed', DependsOnName = 'Loop', DependsOnValue = 'x', selected = true, },
    Child = { Type = 'Observed', DependsOnName = 'Parent', DependsOnValue = 'x', selected = true, },
    Parent = { Type = 'Observed', },
}, })
assert(next(state.Settings.Properties) == nil, 'Circular properties and properties missing an unselected dependency must not import')
assert(errors > 0, 'Rejected properties must be reported')
