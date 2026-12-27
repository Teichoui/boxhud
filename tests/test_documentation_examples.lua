local file = assert(io.open(testRoot .. '/README.md', 'r'))
local readme = file:read('*a'):gsub('\r', '')
file:close()
local checked = 0
for block in readme:gmatch('```\n(.-)```') do
    if block:find('=%s*{') or block:find('^%s*{') then
        local chunk, failure = loadstring('return {' .. block .. '}')
        assert(chunk, 'README example does not compile: ' .. tostring(failure) .. '\n' .. block)
        for _, tab in ipairs(chunk()) do
            for _, column in ipairs(tab.Columns or {}) do assert(type(column) == 'string', 'Tab columns must be names') end
        end
        checked = checked + 1
    end
end
assert(checked >= 8, 'README examples must be found')
file = assert(io.open(testRoot .. '/settings/boxhud-settings.lua', 'r'))
local defaults = file:read('*a'):gsub('\r', '')
file:close()
local header, body = defaults:match('^(%-%-%[%[.-%-%-%]%])(.*)$')
assert(header and loadstring(body))
body = body:gsub('%-%-%[%[[^\n]*', ''):gsub('%-%-%]%]', ''):gsub("%-%-(%s*[%[}])", '%1'):gsub('%-%-(    %a+=)', '%1')
assert(loadstring(body), 'The commented examples must compile when enabled')
