# boxhud

A Lua / ImGui boxing HUD for EverQuest.

# Requirements

- MQ
- MQ2Lua
- Actors routing through the MacroQuest launcher
- MQ2EQBC+MQ2NetBots only when using optional NetBots properties or discovering toons through NetBots

Run BoxHUD on every character whose data or commands you want to use. MQ automatically discovers other computers on the same LAN. If they do not connect, configure `NetworkPeers` in MacroQuest.ini using their IPv4 addresses.

# Installation

Add the `boxhud` folder to the `lua` folder of your MQ directory, or wherever your configured lua path may be.
On first start, you will be prompted to download `lfs.dll` from the MQ luarocks server if it is not already present.

# Usage

Run the script with:

```
/lua run boxhud
```

Stop the script with:
```
/boxhudend
```
or
```
/lua stop boxhud
```

Toggle the window with:

```
/boxhud
```

If a window was closed with its own close button, running `/boxhud` again brings all of the windows back.

Show help output, or the running version:

```
/bhhelp
/bhversion
```

Admin commands. Admin mode hides the window while configuring the HUD:

```
/bhadmin                  -- toggle admin mode
/bhadmin reset            -- request a full snapshot of Actor properties from all toons
/bhadmin reset <name>     -- request a full snapshot from one toon (name is not case sensitive)
/bhadmin anon             -- toggle showing class names instead of character names
```

# Overview

BoxHUD provides an alternative to a similar [MQ2NetBots/MQ2HUD based HUD](MQ2HUD/README.md). It uses Actors subscriptions to collect configured properties from other characters running BoxHUD on the same server. It is also still possible to use MQ2NetBots values if desired.

The default settings include the following columns:

General tab:
- Name -- in green if in same zone as the character running the script, in ( ) if invis, in red if not in same zone
- HP% -- with % threshold based coloring, red < 35, yellow < 70, green > 70
- MP% -- with % threshold based coloring, red < 35, yellow < 70, green > 70.
- EP% -- with % threshold based coloring, red < 35, yellow < 70, green > 70.
- Distance -- if character is in same zone, displays distance away from the character, green if dist < 100, yellow < 200, red > 200
- Target -- if character is in same zone, name of their target
- Spell/Disc -- name of spell currently being cast. Melee and hybrid classes show their running disc instead while they have one

Macros tab:
- Macro -- the name of the currently running macro
- Paused -- shows PAUSED if the currently running macro is paused
- Pause button -- sends `/mqp` through Actors to the character
- End button -- sends `/end` through Actors to the character

XP tab:
- Exp% -- current level experience percentage
- AA Unspent -- current number of unspent AAs

Additionally, the character names are buttons with the following function:
- Left click -- Brings the character to the foreground with an Actors `/foreground` command.
- Right click -- Opens a context menu with some helpful buttons specific to the selected toon. Also includes a `Send Command` text input which sends the text through Actors to that character

These button actions are more just to play around with the capabilities provided by lua and ImGui. 

Example:

![](images/example-tab1.png)

![](images/example-tab2.png)

![](images/example-tab3.png)

Context menu on Name column:  
![](images/example-popup.png)

Context menu on table:  
![](images/example-tablemenu.png)

Hide columns using the table menu:  
![](images/example-tablehide.png)

Click and drag headers to rearrange table columns:  
![](images/example-tablerearrange.png)

Configuration:  
![](images/example-add-observed.png)

![](images/example-add-column.png)

![](images/example-add-tab.png)

![](images/example-general-settings.png)

![](images/example-save-pending.png)

![](images/example-save-none.png)

![](images/example-height-tall.png)

![](images/example-height-short.png)

Finding other toons can take up to five seconds. Each character samples requested properties in its main loop and sends only changed values directly to its subscribers, with a full snapshot every 5 seconds; clients can use different property configurations.
Rows with no update for 10 seconds are greyed out. Characters that stop publishing are removed after `StaleDataTimeout` (30 seconds by default, 10 seconds minimum). Closing the HUD window keeps publishing; `/boxhud` reopens it.

# Configuration
Settings are stored in the MQ config directory as `boxhud-settings-server-charactername.lua`, using the server short name. An existing `boxhud-settings-charactername.lua` is copied to the new name on first start and kept. Otherwise, on first start, defaults from `boxhud/settings/boxhud-settings.lua` are copied there. A settings filename can also be supplied as `/lua run boxhud custom-settings.lua`.

Existing settings in `lua/boxhud/settings` are copied to config when no config copy exists; the original is retained. Existing `PeerSource='dannet'` settings run as `actors`, and the file keeps `dannet` when settings are saved. `Observed` properties keep their existing names and configuration format.

Boxhud configuration is broken up into 4 main sections: Properties, Columns, Tabs and Windows.

- Properties define what data you want to watch in the HUD. These can include Actors observed properties, NetBots properties and Spawn properties.
- Columns define the display settings for a given property, such as whether it should only show for toons in the same zone as you, or whether it is a percentage value. They can also be used to define value mappings to display different text based on the value returned for a property.
- Tabs define a group of columns to be displayed together.
- Windows define individual ImGui windows to display, which allows for having separate groups of characters displayed in separate windows.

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

Observed properties are MQ expressions evaluated on the character supplying the value, then sent as strings through Actors. `NULL` values display as empty text. Dependency expressions are evaluated before their dependent properties; comma-separated dependency values match whole values without case sensitivity. `Inverse=true` requires a nonmatching value.

Use dependency settings to avoid evaluating properties on characters that do not provide them, such as class-specific plugin properties.

```
  Properties = {
    ['CWTN.Mode'] = {
      ['Name']='CWTN.Mode',
      ['Type']='Observed',
      ['DependsOnName']='Me.Class.ShortName',
      ['DependsOnValue']='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM'
    }
  }
```

The example above would observe `CWTN.Mode` only on toons whose class is listed in `DependsOnValue`, which are the classes that have CWTN plugins available.

`DependsOnValue` is a comma separated list, matched as plain text and ignoring case. Add `['Inverse']=true` to do the opposite, and observe the property only on toons whose value is **not** in the list.

Using `Refresh` from the right click menu, `Refresh Properties` on the Actors tab, or `/bhadmin reset` requests a full snapshot right away.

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
      DependsOnValue='MNK,ROG,WAR,SHD,MAG,ENC,CLR,BST,SHM'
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

### Button Columns
Each button column specifies the command to run on click, for example:

```
        ['Pause'] = {
            Type='button',
            Action='/dex #botName# /mqp'
        },
```

The button `Action` replaces `#botName#` with the row's character name. Existing `/dex #botName# <command>` actions are translated to addressed Actors commands without requiring DanNet. Other actions run locally. Button and Send Command expressions normally expand on the sending toon. Use `/noparse /dex #botName# <command>` in a button or `/noparse <command>` in the popup to expand the command on the receiving toon. UI and incoming commands are queued for the main loop.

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

Omitted groups default to `zone`. Custom DanNet group names are not supported. With `PeerSource='netbots'` only one window is supported, and it shows every NetBots toon whatever its `PeerGroup`.

The key, `default` in this example, is used as the window's name.

Windows can be added, edited and deleted from the config tab.

### Keeping characters of the same group together
To sort characters by their EQ group, observe `Group.Leader`, add a column for it, and add that column to a tab. Clicking the column header sorts by it, and rows with the same group leader stay together:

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

Some other configuration options include:

## PeerSource
Use **actors** (default) or **netbots**. Actors discovery includes characters running this script on the same server. NetBots discovery remains optional; Observed values still require BoxHUD on the receiving character. Commands to a toon without BoxHUD are sent with `/dex` if MQ2DanNet is loaded, otherwise with `/bct` if MQ2EQBC is loaded.

## Window PeerGroup
Use **all** for every current BoxHUD toon on the server, **zone** for the same zone and instance, or **group** for current group members including yourself. Omitted groups default to **zone**. Legacy `DanNetPeerGroup` is accepted for the default window. Custom DanNet group names are unsupported and must be replaced with one of these groups before startup.

## RefreshInterval
Configure the main-loop sampling delay in milliseconds. Used in `mq.delay()`.
**Default**: 250 (0.25 seconds)

## StaleDataTimeout
Configure the time in seconds before entries without new snapshots are removed. Values below 10 seconds, twice the 5 second full snapshot interval, are raised to 10 so healthy toons are not removed between snapshots.
**Default**: 30

# Extra notes:
- I'm far from (read: not at all) a Lua expert, so don't be too surprised if any Lua best practices haven't been followed here or things could be done in much more clean ways.
- I'm open to suggestions / improvements :)
- This is mostly just written as me wanting to explore some of the possibilities provided by the new Lua support
- This is still very much a work in progress

## Validation

Run the LuaJIT regression suite with Python and `lupa` installed:

```
py -3 tests/run_tests.py
```

The suite uses real LuaJIT with mocked MQ/Actors/ImGui services. It does not replace a live check with two MQ clients. Before relying on the migration in game, check discovery, cross-machine routing, zone and instance changes, optional plugin expressions, remote buttons, restart recovery, and hide/reopen behavior.

For automatic startup, add `/lua run boxhud` to the appropriate MQ `server_character.cfg` or `ingame.cfg` file on each client.
