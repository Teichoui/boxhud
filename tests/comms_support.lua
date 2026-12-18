local support = { clients = {}, time = 100, messages = {}, dropKinds = {}, }

function support.roundtrip(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, entry in pairs(value) do
        local decodedEntry = support.roundtrip(entry)
        if decodedEntry ~= nil then result[key] = decodedEntry end
    end
    if next(result) == nil then return nil end
    return result
end

function support.newClient(name, definitions, values)
    local client = { name = name, values = values, commands = {}, plugins = {}, zone = 10, instance = 0, groupMembers = {}, }
    client.groupMembers[1] = name == 'Alice' and 'Bob' or 'Alice'
    client.state = {
        MyName = name,
        Settings = { Properties = definitions, },
        Characters = {},
        CommandQueue = {},
        StaleDataTimeout = 30,
    }
    client.mq = {
        configDir = 'config',
        gettime = function() return support.time end,
        parse = function(expression)
            local property = expression:match('^%${(.-)}$')
            if property then return client.values[property] or 'NULL' end
            return (expression:gsub('%${Me.Name}', name):gsub('%${Target.CleanName}', client.values['Target.CleanName'] or 'NULL'))
        end,
        cmd = function(command)
            if not command:lower():find('^/noparse') then command = client.mq.parse(command) end
            table.insert(client.commands, command)
        end,
        cmdf = function(command, ...) client.mq.cmd(string.format(command, ...)) end,
        TLO = {
            Plugin = function(pluginName) return { IsLoaded = function() return client.plugins[pluginName] == true end, } end,
            EverQuest = { Server = function() return 'test' end, PID = function() return name == 'Alice' and 1 or 2 end, },
            Zone = { ID = function() return client.zone end, },
            Me = { Instance = function() return client.instance end, },
            Group = {
                Members = function() return #client.groupMembers end,
                Member = function(index) return { Name = function() return client.groupMembers[index] end, } end,
            },
        },
    }
    package.loaded['mq'] = client.mq
    package.loaded['state'] = client.state
    package.loaded['actors'] = {
        register = function(_, handler)
            client.receive = handler
            return {
                send = function(_, address, content, callback)
                    local sender = {server = 'test', character = name, script = 'boxhud', mailbox = 'boxhud'}
                    local decodedContent = support.roundtrip(content)
                    table.insert(support.messages, { sender = sender, address = address, content = decodedContent, })
                    if support.onSend then support.onSend(sender, address, decodedContent) end
                    local delivered = false
                    for _, recipient in ipairs(support.clients) do
                        if recipient.receive and not support.dropKinds[content.kind] and (not address.character or address.character:lower() == recipient.name:lower()) then
                            delivered = true
                            recipient.receive({
                                sender = sender, content = support.roundtrip(content),
                                reply = function(_, status) if callback then callback(status) end end,
                            })
                        end
                    end
                    if callback and not delivered then callback(-3) end
                end,
                unregister = function() client.receive = nil end,
            }
        end,
    }
    package.loaded['utils.comms'] = nil
    client.comms = require('utils.comms')
    table.insert(support.clients, client)
    client.comms.start()
    return client
end

function support.connect(alice, bob)
    alice.comms.tick()
    bob.comms.tick()
    alice.comms.tick()
    bob.comms.tick()
end

printf = function() end
print_err = function() end
return support
