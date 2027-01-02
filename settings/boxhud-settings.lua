--[[
Default settings for BoxHUD, copied to the MQ config folder for each toon.

- PeerSource:           Where to find other toons. Either:
                          - actors
                          - netbots

- DanNetPeerGroup:      Toon group for the default window when it has no PeerGroup. Options:
                          - all: All BoxHUD toons on this server
                          - zone: The current zone and instance
                          - group: Current group members, including yourself

- RefreshInterval:      Milliseconds between readings, from 50 to 5000 (separate from ImGui refresh rate)

- StaleDataTimeout:     Number of seconds before removing stale observed data.
                        This applies to toons which have stopped sending data (camped, crashed, etc.)
                        Minimum 15, which leaves time to grey toons out at 10 seconds; smaller values are raised to 15.

- AcceptCommands:       Set to false to refuse commands from other toons. Defaults to true.

- Tabs:                 Describe the input to each tab to be displayed.
                        Properties:
                          - Name: (string)        Name of the tab
                          - Columns: (table)      Columns to display on the tab

- Columns:              Describe the input to each column to be displayed.
                        Each tab lists the names of the columns it shows.
                        Properties:
                          - Name: (string)        Name of the column
                          - Type: (string)        The type of the column data. May be either:
                                                    - property: content is from an observed or spawn property
                                                    - button: content is a button with user defined action
                          - Properties: (table)   Table of properties for this column
                                                  Valid keys:
                                                    - all: read this property name for all classes
                                                    - caster: read this property name for caster classes
                                                    - melee: read this property name for melee classes
                                                    - hybrids: read this property name for hybrid classes
                                                    - ranged: read this property name for rangers
                                                    - a class short name such as war or clr
                                                      (needs the Me.Class.ShortName property)
                                                  Checked in this order: class short name, ranged,
                                                  hybrids, caster, melee. all is used when none
                                                  match or the value is blank
                          - Mappings: (table)     Map one value to another. For example, Macro.Paused
                                                  returns TRUE or FALSE, so this could be used to map
                                                  those to PAUSED and "".
                          - Thresholds: (array)   1 threshold value for red/green coloring, or
                                                  2 threshold values for red/yellow/green coloring
                          - Percentage: (boolean) Is the property value a percentage
                          - Ascending: (boolean)  Set to true if higher value is better (green)
                                                  For example, PctHPs Ascending=true so 100% hp is green
                          - InZone: (boolean)     Only use this property when BotInZone == true
                          - Prettify: (boolean)   Show 1,000 instead of 1000
                          - Color: (table)        Red, green and blue from 0 to 1, such as {1,0.5,0}. Used for
                                                  every value instead of the threshold and true/false colors.
                                                  Set OwnColor=true as well so the editor keeps it
                          - IncludeLevel: (boolean) Name column only. Show the level after the name
                          - Action: (string)      The command to execute if the column type is button
                          - Classes: (string)     Buttons only. Comma separated class short names that get the button

- Windows:              Describe each HUD window, keyed by window name. A default window with every
                        tab is added when there are none. Properties:
                          - PeerGroup: (string)   all, zone or group
                          - Tabs: (table)         Names of the tabs to show in the window
                          - TextSize: (number)    Text size in percent, from 50 to 200
                          - ScrollColumns: (boolean) Scroll sideways when the columns do not fit
                          - HideTabs: (boolean)   Hide the tabs and the lock button

- Colors:               Text colors, each as red, green and blue from 0 to 1. Easiest to change in
                        Configuration > Display Settings

- Properties:           Describe the data to read, keyed by property name.
                        Properties:
                          - Type: (string)        Where the value comes from. May be either:
                                                    - Observed: read on each toon and sent through Actors
                                                    - Spawn: read from the toon's spawn data on this client
                                                    - NetBots: read from MQ2NetBots
                          Observed properties also accept:
                          - DependsOnName: (string)  Name of observed property used to check whether this
                                                     property should be read
                          - DependsOnValue: (string) Acceptable values of the depended upon property
                                                     for this property to be read. A comma separated
                                                     list, matched as plain text and ignoring case
                          - Inverse: (boolean)       Set to true to read the property only when the depended
                                                     upon property is NOT one of the DependsOnValue values

                          Spawn properties also accept:
                          - FromIDProperty: (string) Name of ID property to use for spawn search

--]]

return {
    PeerSource = 'actors',
    DanNetPeerGroup = 'zone',

    RefreshInterval = 250,

    StaleDataTimeout = 30,

    AcceptCommands = true,
    -- Columns available to the tabs below
    Columns = {
        ['Name'] = {
            Type='property',
            Properties=nil,
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['HP%'] = {
            Type='property',
            Properties={all='Me.PctHPs'},
            Thresholds={35,70},
            Percentage=true,
            Ascending=true,
            InZone=false
        },
        ['MP%'] = {
            Type='property',
            Properties={all='Me.PctMana'},
            Thresholds={35,70},
            Percentage=true,
            Ascending=true,
            InZone=false
        },
        ['EP%'] = {
            Type='property',
            Properties={all='Me.PctEndurance'},
            Thresholds={35,70},
            Percentage=true,
            Ascending=true,
            InZone=false
        },
        ['Distance'] = {
            Type='property',
            Properties={all='Distance3D'},
            Thresholds={100,200},
            Percentage=false,
            Ascending=false,
            InZone=true
        },
        ['Target'] = {
            Type='property',
            Properties={all='Target.CleanName'},
            Thresholds=nil,
            Percentage=false,
            InZone=true
        },
        ['Spell/Disc'] = {
            Type='property',
            Properties={
                all='Me.Casting.Name',
                melee='Me.ActiveDisc.Name'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Macro'] = {
            Type='property',
            Properties={
                all='Macro.Name'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Paused'] = {
            Type='property',
            Properties={
                all='Macro.Paused'
            },
            Mappings={
                TRUE='PAUSED',
                FALSE=''
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Pause'] = {
            Type='button',
            Action='/dex #botName# /mqp'
        },
        ['End'] = {
            Type='button',
            Action='/dex #botName# /end'
        },
        ['Exp%'] = {
            Type='property',
            Properties={
                all='Me.PctExp'
            },
            Thresholds={33,66},
            Percentage=true,
            Ascending=true,
            InZone=false
        },
        ['AA Unspent'] = {
            Type='property',
            Properties={
                all='Me.AAPoints'
            },
            Thresholds={50,100},
            Percentage=false,
            Ascending=false,
            InZone=false
        },
        --[[ Example columns
        ['Macro'] = {
            Type='property',
            Properties={
                all='Macro.Name',
                war='CWTN.Mode',
                ber='CWTN.Mode',
                bst='CWTN.Mode',
                shd='CWTN.Mode',
                clr='CWTN.Mode',
                shm='CWTN.Mode',
                rog='CWTN.Mode'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Paused'] = {
            Type='property',
            Properties={
                all='Macro.Paused',
                war='CWTN.Paused',
                ber='CWTN.Paused',
                bst='CWTN.Paused',
                shd='CWTN.Paused',
                clr='CWTN.Paused',
                shm='CWTN.Paused',
                rog='CWTN.Paused'
            },
            Mappings={
                TRUE='PAUSED',
                FALSE=''
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['CombatState'] = {
            Type='property',
            Properties={
                all='Me.CombatState'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Junk Drink'] = {
            Type='property',
            Properties={
                all='FindItemCount[=Water Flask]'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['IVU'] = {
            Type='property',
            Properties={
                all='Me.Invis[UNDEAD]'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        -- NetBots example columns
        ['InZone'] = {
            Type='property',
            Properties={
                all='InZone'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Casting'] = {
            Type='property',
            Properties={
                all='Casting'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        },
        ['Invis'] = {
            Type='property',
            Properties={
                all='Invis'
            },
            Thresholds=nil,
            Percentage=false,
            InZone=false
        }
        --]]
    },

    Tabs = {
        {
            Name='General',
            Columns={
                'Name',
                'HP%',
                'MP%',
                'EP%',
                'Distance',
                'Target',
                'Spell/Disc'
            }
        },
        {
            Name='Macros',
            Columns = {
                'Name',
                'Macro',
                'Paused',
                'Pause',
                'End'
            }
        },
        {
            Name='XP',
            Columns = {
                'Name',
                'Exp%',
                'AA Unspent'
            }
        },
        --[[
        {
            Name='Examples',
            Columns = {
                'CombatState',
                'Junk Drink',
                'IVU'
            }
        },
        --]]
        --[[
        {
            Name='NetBotsExamples',
            Columns = {
                'InZone',
                'Casting',
                'Invis'
            }
        }
        --]]
    },

    Properties = {
        -- Column specific
        ['Me.Class.ShortName'] = { Type='Observed' },
        ['Me.PctHPs'] = { Type='Observed' },
        ['Me.PctMana'] = { Type='Observed' },
        ['Me.PctEndurance'] = { Type='Observed' },
        ['Me.Casting.Name'] = { Type='Observed' },
        ['Me.ActiveDisc.Name'] = { Type='Observed' },
        ['Target.CleanName'] = { Type='Observed' },
        ['Macro.Name'] = { Type='Observed' },
        ['Macro.Paused'] = { Type='Observed' },
        ['Me.PctExp'] = { Type='Observed' },
        ['Me.AAPoints'] = { Type='Observed' },
        ['Distance3D'] = { Type='Spawn' },
        -- Other example properties
        --['CWTN.Paused'] = {
        --    Type='Observed',
        --    DependsOnName='Me.Class.ShortName',
        --    DependsOnValue='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM,BER,BRD,DRU,NEC,PAL,RNG,WIZ'
        --},
        --['CWTN.Mode'] = {
        --    Type='Observed',
        --    DependsOnName='Me.Class.ShortName',
        --    DependsOnValue='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM,BER,BRD,DRU,NEC,PAL,RNG,WIZ'
        --},
        --['Me.CombatState'] = { Type='Observed'},
        --['FindItemCount[=Water Flask]'] = { Type='Observed' },
        --['Me.Invis[UNDEAD]'] = { Type='Observed' },
        -- Example netbots properties
        --['TargetID'] = { Type='NetBots' },
        --['InZone'] = { Type='NetBots' },
        --['Casting'] = { Type='NetBots' },
        --['Invis'] = { Type='NetBots' }
    }
}
