# BoxHUD

A Lua / ImGui boxing HUD for EverQuest.

**BoxHUD must run on every toon you want to see or control.** Since version 3.0.0 each toon shares its own data through MQ Actors, so a toon that is not running BoxHUD does not appear in the HUD. There are two exceptions:
- In NetBots mode, toons are found through MQ2NetBots.
- Commands to a toon that is not running BoxHUD are sent through MQ2DanNet or MQ2EQBC when one of them is loaded.

BoxHUD was originally written by aquietone. Teichou maintains this Actors version.

# Requirements

- MQ with MQ2Lua
- The MacroQuest launcher running on each computer. It carries the Actors messages
- MQ2Nav for the `Nav To` and `Come To Me` buttons
- MQ2EQBC and MQ2NetBots only for NetBots properties or `PeerSource='netbots'`. BoxHUD loads both plugins when your settings use them

MQ finds other computers on the same LAN by itself. If they do not connect, add their IPv4 addresses to the `[NetworkPeers]` section of MacroQuest.ini, such as `192.168.1.101=0`. The `0` uses the default port.

# Installation

The main way to install and update scripts from RedGuides is [redfetch](https://www.redguides.com/community/resources/redfetch.3177/). Click `watch` on the BoxHUD page on RedGuides, then click `Easy Update` in redfetch.

To install it by hand, put the `boxhud` folder in the `lua` folder of your MQ directory. Keep the folder name `boxhud`, in lower case.

On first start you are asked to download `lfs.dll` from the MQ luarocks server if it is not already there.

# Usage

Start BoxHUD on every toon, typing the name in lower case:

```
/lua run boxhud
```

To start it by itself, add that line to the MQ `ingame.cfg` file, or to the `server_character.cfg` file of each toon.

| Command | What it does |
| --- | --- |
| `/boxhud` or `/boxhud toggle` | Toggle the HUD. If you closed a window with its X, this brings every window back |
| `/boxhud help` | List the commands |
| `/boxhud version` | Show the running version |
| `/boxhud stop` or `/boxhud end` | End the script and remove this toon from the other HUDs right away |
| `/boxhud admin` | Hide the HUD, or show it again |
| `/boxhud anon` | Toggle class names instead of toon names, including when another column shows the name of a toon running BoxHUD |
| `/boxhud reset [name]` | Ask all toons, or one toon, for a full update |
| `/boxhud unlock` | Unlock every window and move it to the top left of the screen, for a window that is locked or off screen |
| `/boxhud tabs` | Hide the tabs and the lock button, or show them again |

Hiding the HUD does not stop BoxHUD, and the toon keeps sharing its data. After `/lua stop boxhud` a toon stays on the other HUDs until `StaleDataTimeout`, so use `/boxhud stop` instead.

The older `/bhhelp`, `/bhversion`, `/boxhudend` and `/bhadmin` commands still work.

# Overview

The default settings include these columns.

General tab:
- Name: green in the same zone, red in another zone, and in ( ) when invisible. To color IVU and Double Invis names differently, add `Me.Invis[1]` and `Me.Invis[2]` as Observed properties
- HP%, MP% and EP%: red below 35, yellow from 35, green from 70
- Distance: green below 100, yellow from 100, red from 200. Only for toons in the same zone
- Target: name of the target. Only for toons in the same zone
- Spell/Disc: name of the spell being cast. Melee and hybrid classes show their running disc while they have one

![General tab with an added Group column](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-general-tab.png)

Macros tab:
- Macro: name of the running macro
- Paused: shows PAUSED while the macro is paused
- Pause button: sends `/mqp` to the toon
- End button: sends `/end` to the toon

![Macros tab](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-macros-tab.png)

XP tab:
- Exp%: current level experience
- AA Unspent: number of unspent AAs

![XP tab](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-xp-tab.png)

The toon names are buttons:
- Left click brings that toon's game window to the front with `/foreground`
- Right click opens a menu to target, navigate, invite, refresh, send a command to that toon or close its game

![Right click menu](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-popup.png)

Right click a column header to hide columns or size them to fit:

![Column header menu](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-tablemenu.png)

Drag the headers to rearrange the columns:

![Rearranging the columns](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-tablerearrange.png)

Hidden, resized and rearranged columns, and the sorting, are kept when BoxHUD restarts. Adding, removing or reordering columns under Configuration > Tabs starts that tab over. Right click a header and choose Reset order to undo your dragging.

The lock button stops the window and its columns from being moved or resized by dragging, and greys out the column header menu.

Finding other toons can take up to five seconds. After that each toon sends only the values that changed, with a full update every 5 seconds. Each toon can use its own settings.
Rows with no update for 10 seconds are greyed out. In NetBots mode this only applies to toons that also run BoxHUD. Toons that stop sending are removed after `StaleDataTimeout`.

## Commands from other toons
Your toons can run commands on each other through BoxHUD: the buttons, `Send Command`, and any button column you add. BoxHUD accepts these from toons that are connected to your MQ through the MacroQuest launcher and are on the same server. If you share an Actors network with other people, turn off `Accept commands from other toons` in Configuration > Display Settings, or set `AcceptCommands=false` in the settings file, on each toon that should refuse them.

# Configuration
Settings are stored in the MQ config directory as `boxhud-settings-server-charactername.lua`, using the server short name. An existing `boxhud-settings-charactername.lua` is copied to the new name on first start and kept. Otherwise, on first start, defaults from `boxhud/settings/boxhud-settings.lua` are copied there. A settings filename can also be supplied as `/lua run boxhud custom-settings.lua`.

Most settings can be changed in the Configuration tab of the HUD. A window's position is written to the settings file when you lock or unlock the window, or save any setting. `Import Configuration` copies properties and columns from another settings file. Choosing a file runs it to read its settings, so only choose files you trust.

Existing settings in `lua/boxhud/settings` are copied to config when no config copy exists; the original is retained. Existing `PeerSource='dannet'` settings run as `actors`, and the file keeps `dannet` when settings are saved. `Observed` properties keep their existing names and configuration format.

BoxHUD configuration has 4 main sections: Properties, Columns, Tabs and Windows.

- Properties define what data you want to watch in the HUD. These can include Actors observed properties, NetBots properties and Spawn properties.
- Columns define the display settings for a given property, such as whether it should only show for toons in the same zone as you, or whether it is a percentage value. They can also be used to define value mappings to display different text based on the value returned for a property.
- Tabs define a group of columns to be displayed together.
- Windows define individual ImGui windows to display, which allows for having separate groups of toons displayed in separate windows.

## Properties
There are 3 types of properties: Observed, NetBots and Spawn.

### Observed properties

```
  Properties = {
    ['Me.PctHPs'] = { 
      ['Name']='Me.PctHPs',
      ['Type']='Observed'
    }
  }
```

Observed properties are MQ expressions evaluated on the toon supplying the value, then sent as strings through Actors. `NULL` values display as empty text. Dependency expressions are evaluated before their dependent properties; comma-separated dependency values match whole values without case sensitivity. `Inverse=true` requires a nonmatching value.

Use dependency settings to avoid evaluating properties on toons that do not provide them, such as class-specific plugin properties.

```
  Properties = {
    ['CWTN.Mode'] = {
      ['Name']='CWTN.Mode',
      ['Type']='Observed',
      ['DependsOnName']='Me.Class.ShortName',
      ['DependsOnValue']='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM,BER,BRD,DRU,NEC,PAL,RNG,WIZ'
    }
  }
```

The example above would observe `CWTN.Mode` only on toons whose class is listed in `DependsOnValue`. Change the list to match the CWTN plugins you use.

`DependsOnValue` is a comma separated list, matched as plain text and ignoring case. Add `['Inverse']=true` to do the opposite, and observe the property only on toons whose value is **not** in the list.

Using `Refresh` from the right click menu, `Refresh Properties` on the Actors tab, or `/boxhud reset` requests a full snapshot right away.

### NetBots properties

```
  Properties = {
    ['PctMana'] = {
      ['Name']='PctMana',
      ['Type']='NetBots'
    }
  }
```

NetBots properties define a property to get from NetBots for each toon.

### Spawn properties

```
  Properties = {
    ['Distance3D'] = { Type='Spawn' }
  }
```

Spawn properties define a property to read from the Spawn data for each toon. These will only work for toons that are in the same zone as only they would have Spawn data available.

### Properties summary

All 3 types of properties can be mixed together, provided they have unique names. Combining the 3 example properties above, we would have:

```
  Properties = {
    ['Me.PctHPs'] = { Name='Me.PctHPs', Type='Observed' },
    ['PctMana'] = { Name='PctMana', Type='NetBots' },
    ['Distance3D'] = { Name='Distance3D', Type='Spawn' },
    ['CWTN.Mode'] = {
      Name='CWTN.Mode',
      Type='Observed',
      DependsOnName='Me.Class.ShortName',
      DependsOnValue='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM,BER,BRD,DRU,NEC,PAL,RNG,WIZ'
    }
  }
```

## Columns
Columns can have two types, `property` or `button`.

### Property Columns
Each property column includes several settings, for example:

```
        ['MP%'] = {
            Type='property',
            Properties={caster='Me.PctMana'},
            Thresholds={35,70},
            Percentage=true,
            Ascending=true,
            InZone=false
        },
```

Each column lists the property or properties which it uses to populate its data.
More details on each setting can be found in the provided `boxhud-settings.lua`.
Note that the `Name` column is treated as a special case.

![Adding a column in the Configuration tab](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-add-column.png)

### Button Columns
Each button column specifies the command to run on click, for example:

```
        ['Pause'] = {
            Type='button',
            Action='/dex #botName# /mqp'
        },
```

Add `Classes='dru,wiz'` to only show the button for those class short names. This works in Actors mode and needs the `Me.Class.ShortName` property, which is in the default settings.

The button `Action` replaces `#botName#` with the row's toon name. Existing `/dex #botName# <command>` actions are translated to addressed Actors commands without requiring DanNet. Other actions run locally. Button and Send Command expressions normally expand on the sending toon. Use `/noparse /dex #botName# <command>` in a button or `/noparse <command>` in the popup to expand the command on the receiving toon. UI and incoming commands are queued for the main loop.

## Tabs
Each tab includes a name and list of columns to be included in that tab, for example:

```
    {
        Name='General',
        Columns={
            'Name',
            'HP%',
            'MP%'
        }
    },
```

A new tab is added to the window you create it from. Edit the other windows to show it there too.

![Adding a tab in the Configuration tab](https://raw.githubusercontent.com/Teichoui/boxhud/master/images/example-add-tab.png)

## Windows
Windows include a name and a list of tabs to be shown on the window.

```
    ['default'] = {
        Name='default',
        PeerGroup='zone',
        Tabs={
            'General'
        }
    }
```

`PeerGroup` chooses which toons the window shows. It can be:
- `all`: every BoxHUD toon on the server
- `zone`: toons in the same zone and instance
- `group`: current group members, including yourself

Omitted groups default to `zone`. The older `DanNetPeerGroup` setting is used for the `default` window when it has no `PeerGroup`. A custom DanNet group name is changed to `zone` with a message. With `PeerSource='netbots'` only one window is supported, and it shows every NetBots toon whatever its `PeerGroup`.

The key, `default` in this example, is used as the window's name.

Windows can be added, edited and deleted from the Configuration tab. Text size, sideways scrolling and hiding the tabs are under Configuration > Display Settings. With the tabs hidden, a window opens on its first tab.

### Keeping toons of the same group together
To sort toons by their EQ group, observe `Group.Leader`, add a column for it, and add that column to a tab. Clicking the column header sorts by it, and rows with the same group leader stay together:

```
  Properties = {
    ['Group.Leader'] = { Name='Group.Leader', Type='Observed' }
  },
  Columns = {
    ['Group'] = {
      Name='Group',
      Type='property',
      Properties={all='Group.Leader'},
      InZone=false
    }
  }
```

## PeerSource
Use **actors** (default) or **netbots**. Actors shows toons running this script on the same server. NetBots shows every connected NetBots toon, but Observed values still need BoxHUD running on that toon. Commands to a toon without BoxHUD are sent with `/dex` if MQ2DanNet is loaded, otherwise with `/bct` if MQ2EQBC is loaded.

## RefreshInterval
Configure the main-loop sampling delay in milliseconds. Values outside 50 to 5000 are raised or lowered to fit.
**Default**: 250 (0.25 seconds)

## StaleDataTimeout
Configure the time in seconds before entries without new snapshots are removed. Values below 15 seconds are raised to 15, which leaves time for toons to be greyed out at 10 seconds before they are removed.
**Default**: 30

## AcceptCommands
Set to **false** to refuse commands from other toons. This covers commands sent through BoxHUD. MQ2DanNet and MQ2EQBC still run what they receive.
**Default**: true

# Running the tests

The tests are in the [GitHub repository](https://github.com/Teichoui/boxhud), not in the download. They need Python with `lupa` installed:

```
py -3 tests/run_tests.py
```

They run the scripts in LuaJIT with stand-ins for MQ, Actors and ImGui, so they do not replace trying a change in game.
