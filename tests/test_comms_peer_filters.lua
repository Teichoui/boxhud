local support = require('tests.comms_support')
local alice = support.newClient('Alice', {}, {})
local bob = support.newClient('Bob', {}, {})
support.connect(alice, bob)
assert(#alice.comms.getPeers('zone') == 2)
assert(#alice.comms.getPeers('group') == 2)
bob.instance = 7
bob.comms.tick()
assert(#alice.comms.getPeers('zone') == 1, 'The same zone in another instance must not match the zone window')
assert(#alice.comms.getPeers('all') == 2, 'The all window must retain characters in other instances')
bob.instance = 0
bob.zone = 11
bob.comms.tick()
assert(#alice.comms.getPeers('zone') == 1, 'A zoned peer must leave the zone window')
assert(#alice.comms.getPeers('group') == 2, 'Group membership must not depend on the zone')
alice.groupMembers = {}
assert(#alice.comms.getPeers('group') == 1, 'Leaving the group must remove a peer from the group window')
local previousMessageCount = #support.messages
alice.comms.requestRefresh()
alice.comms.tick()
assert(#support.messages > previousMessageCount, 'Manual refresh must send a subscription before its normal interval')
