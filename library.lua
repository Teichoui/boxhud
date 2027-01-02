local library = {}

library['Properties'] = {
    {
        ["Inverse"] = false;
        ["DependsOnValue"] = "war,shd,clr,shm,mag,bst,mnk,ber,rog,enc,brd,dru,nec,pal,rng,wiz";
        ["Type"] = "Observed";
        ["DependsOnName"] = "Me.Class.ShortName";
        ["Name"] = "CWTN.Mode";
    },
    {
        ["Inverse"] = false;
        ["DependsOnValue"] = "war,shd,clr,shm,mag,bst,mnk,ber,rog,enc,brd,dru,nec,pal,rng,wiz";
        ["Type"] = "Observed";
        ["DependsOnName"] = "Me.Class.ShortName";
        ["Name"] = "CWTN.Paused";
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.CurrentFavor";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.TributeActive";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.TributeTimer.TimeHMS";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.TrophyActive";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.TrophyTimer.TimeHMS";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Invis[1]";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Invis[2]";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Raid.Member[${Me.CleanName}].Group";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Group.Leader.Name";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Zone.ShortName";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Subscription";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.SubscriptionDays";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.AltAbilityReady[Mass Group Buff]";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.AltAbilityReady[Mythic Glyph of Dragon Scales VI]";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.AltAbilityReady[Mythic Glyph of Ultimate Power VI]";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Pet.PctHPs";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Class.ShortName";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.PctAAExp";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.PctMercAAExp";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Mercenary.AAPoints";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Inventory[powersource].PctPower";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.CountersCurse";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.CountersDisease";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.CountersPoison";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.CountersCorruption";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.PctAirSupply";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.Aura";
        ["Inverse"] = false;
    },
    {
        ["Type"] = "Observed";
        ["Name"] = "Me.LDoNPoints";
        ["Inverse"] = false;
    }
}

library['Columns'] = {
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "CWTN Mode";
        ["Properties"] = {
            ["all"] = "CWTN.Mode";
        };
    },
    {
        ["InZone"] = false;
        ["Name"] = "CWTN Paused";
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Properties"] = {
            ["all"] = "CWTN.Paused";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Favor";
        ["Properties"] = {
            ["all"] = "Me.CurrentFavor";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Tribute";
        ["Properties"] = {
            ["all"] = "Me.TributeActive";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "TributeTimer";
        ["Properties"] = {
            ["all"] = "Me.TributeTimer.TimeHMS";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Trophy";
        ["Properties"] = {
            ["all"] = "Me.TrophyActive";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "TrophyTimer";
        ["Properties"] = {
            ["all"] = "Me.TrophyTimer.TimeHMS";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Invis";
        ["Properties"] = {
            ["all"] = "Me.Invis[1]";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "IVU";
        ["Properties"] = {
            ["all"] = "Me.Invis[2]";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Raid Group";
        ["Properties"] = {
            ["all"] = "Raid.Member[${Me.CleanName}].Group";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Group Leader";
        ["Properties"] = {
            ["all"] = "Group.Leader.Name";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Zone";
        ["Properties"] = {
            ["all"] = "Zone.ShortName";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Subscription";
        ["Properties"] = {
            ["all"] = "Me.Subscription";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Sub Days";
        ["Thresholds"] = { 3, 7 };
        ["Properties"] = {
            ["all"] = "Me.SubscriptionDays";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "MGB Ready";
        ["Properties"] = {
            ["all"] = "Me.AltAbilityReady[Mass Group Buff]";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Dragon Glyph";
        ["Properties"] = {
            ["all"] = "Me.AltAbilityReady[Mythic Glyph of Dragon Scales VI]";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Power Glyph";
        ["Properties"] = {
            ["all"] = "Me.AltAbilityReady[Mythic Glyph of Ultimate Power VI]";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = true;
        ["Name"] = "Pet HP%";
        ["Thresholds"] = { 35, 70 };
        ["Properties"] = {
            ["all"] = "Me.Pet.PctHPs";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Class";
        ["Properties"] = {
            ["all"] = "Me.Class.ShortName";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = true;
        ["Name"] = "AA Exp%";
        ["Properties"] = {
            ["all"] = "Me.PctAAExp";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = true;
        ["Name"] = "Merc AA Exp%";
        ["Properties"] = {
            ["all"] = "Me.PctMercAAExp";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Merc AAs";
        ["Properties"] = {
            ["all"] = "Mercenary.AAPoints";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = true;
        ["Name"] = "Power%";
        ["Thresholds"] = { 10, 25 };
        ["Properties"] = {
            ["all"] = "Me.Inventory[powersource].PctPower";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Curse";
        ["Thresholds"] = { 1 };
        ["Properties"] = {
            ["all"] = "Me.CountersCurse";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Disease";
        ["Thresholds"] = { 1 };
        ["Properties"] = {
            ["all"] = "Me.CountersDisease";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Poison";
        ["Thresholds"] = { 1 };
        ["Properties"] = {
            ["all"] = "Me.CountersPoison";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = false;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Corruption";
        ["Thresholds"] = { 1 };
        ["Properties"] = {
            ["all"] = "Me.CountersCorruption";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = true;
        ["Name"] = "Air%";
        ["Thresholds"] = { 35, 70 };
        ["Properties"] = {
            ["all"] = "Me.PctAirSupply";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "Aura";
        ["Properties"] = {
            ["all"] = "Me.Aura";
        };
    },
    {
        ["InZone"] = false;
        ["Ascending"] = true;
        ["Type"] = "property";
        ["Percentage"] = false;
        ["Name"] = "LDoN Points";
        ["Properties"] = {
            ["all"] = "Me.LDoNPoints";
        };
    }
}

return library