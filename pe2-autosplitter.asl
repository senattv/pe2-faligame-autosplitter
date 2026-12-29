/*
 * Parasite Eve II HD Remaster — native pe2.exe autosplitter.
 *
 * This targets the native Windows build in this folder, not a PS1 emulator.
 * The RAM pointer is the pe2.exe global at RVA 0x5D99410 in the included
 * executable; the remaining offsets are addresses in the game's 2 MB PS1 RAM.
 * Updating pe2.exe may change that RVA.
 */

state("pe2")
{
    string10 GameCode : "pe2.exe", 0x5D99410, 0x60DDA;
    long RamBase      : "pe2.exe", 0x5D99410;
    ushort Room          : "pe2.exe", 0x5D99410, 0x714C6;
    byte Warp            : "pe2.exe", 0x5D99410, 0x714C8;
    byte PendingPlayerPos : "pe2.exe", 0x5D99410, 0x71069;
    byte GameRunning     : "pe2.exe", 0x5D99410, 0x71096;
    ushort PausePlayClock : "pe2.exe", 0x5D99410, 0x691C2;
    ushort PlayTime      : "pe2.exe", 0x5D99410, 0x72174;
    byte ClearCount      : "pe2.exe", 0x5D99410, 0x72176;
    // McSaveState::battlesWon at gMcSaveData + 0x6CC.
    ushort BattlesWon    : "pe2.exe", 0x5D99410, 0x72834;
    int PlayClockTicks   : "pe2.exe", 0x5D99410, 0x5ED68;
    // Live packed flag bytes: 0x167 occupies the low nibble; 0x168 the high.
    byte RoamerKillsPoolB : "pe2.exe", 0x5D99410, 0x73A37;
    byte RoamerKillsPoolA : "pe2.exe", 0x5D99410, 0x73A38;
    short EveHP        : "pe2.exe", 0x5D99410, 0x91CF8;
    byte KeyItem0      : "pe2.exe", 0x5D99410, 0x72714;
    byte KeyItem1      : "pe2.exe", 0x5D99410, 0x72715;
    byte KeyItem2      : "pe2.exe", 0x5D99410, 0x72716;
    byte KeyItem3      : "pe2.exe", 0x5D99410, 0x72717;
    byte KeyItem4      : "pe2.exe", 0x5D99410, 0x72718;
    byte BattlePhase   : "pe2.exe", 0x5D99410, 0x1153F0;
    byte CurrentObjective    : "pe2.exe", 0x5D99410, 0x739D5;
    byte BurnerFlagPair      : "pe2.exe", 0x5D99410, 0x739BD;
    byte GeneratorFlagPair   : "pe2.exe", 0x5D99410, 0x739F3;
    byte MineCavernEventPair : "pe2.exe", 0x5D99410, 0x739F7;
    byte BrahmanScenePair    : "pe2.exe", 0x5D99410, 0x73A19;
}

startup
{
    vars.LastRoom = 0;
    vars.DoorSplit = false;
    vars.IgnoreFirstDoor = false;
    vars.StartEventSeen = false;
    vars.RunStarted = false;
    vars.GluttonPhaseKnown = false;
    vars.GluttonPreviousPhase = -1;
    vars.GluttonPhase1Split = false;
    vars.GluttonPhase2Split = false;
    vars.RTA = TimeSpan.Zero;
    vars.IGT = TimeSpan.Zero;
    vars.ExterminatedCount = 0;
    vars.ExterminatedPercent = "0.00%";

    settings.Add("doors", true, "Split on every room transition (doors)");
    settings.Add("keyItems", true, "Split when key items are obtained");
    settings.Add("battles", true, "Split when Exterminated count increases");

    // Keep boss splits opt-in so existing default behavior remains unchanged.
    // The parent enables boss splits globally; each checkpoint stays independent.
    settings.Add("bossSplits", false, "Split at the end of boss battles");
    settings.Add("bossNo9Akropolis", false, "No. 9 (Akropolis)", "bossSplits");
    settings.Add("bossNo9Dryfield", false, "No. 9 (Dryfield)", "bossSplits");
    settings.Add("bossBurner", false, "Burner", "bossSplits");
    settings.Add("bossBlizzardPhase1", false, "Blizzard Chaser - Phase 1", "bossSplits");
    settings.Add("bossBlizzardPhase2", false, "Blizzard Chaser - Phase 2", "bossSplits");
    settings.Add("bossGluttonPhase1", false, "Glutton - Phase 1", "bossSplits");
    settings.Add("bossGluttonPhase2", false, "Glutton - Phase 2", "bossSplits");
    settings.Add("bossProtoGenerator", false, "Proto Generator", "bossSplits");
    settings.Add("bossBetaGenerator", false, "Beta Generator", "bossSplits");
    settings.Add("bossPuppetStinger", false, "Puppet Stinger", "bossSplits");
    settings.Add("bossBrahman", false, "Brahman", "bossSplits");
}

init
{
    // Options > Extras > All modes is persisted as modos=0/1.
    // If the file cannot be read, keep the already-validated all-modes behavior.
    vars.OptionsPath = System.IO.Path.Combine(
        System.IO.Path.GetDirectoryName(modules.First().FileName),
        "opciones_pe2.ini");
    vars.NextOptionsPoll = DateTime.MinValue;
    vars.AllModes = true;
}

update
{
    current.ValidGame = current.GameCode == "SLUS-01042";
    TimeSpan rta = timer.CurrentTime.RealTime ?? TimeSpan.Zero;
    vars.RTA = TimeSpan.FromSeconds(Math.Floor(rta.TotalSeconds));
    vars.IGT = current.ValidGame
        ? TimeSpan.FromSeconds(Math.Floor(
            current.PlayTime * 60.0 + current.PlayClockTicks / 60.0))
        : TimeSpan.Zero;
    // Match Play Data: battlesWon plus both Neo Ark roamer nibbles, out of 326.
    int exterminatedCount = current.ValidGame
        ? current.BattlesWon
            + (current.RoamerKillsPoolB & 0x0F)
            + ((current.RoamerKillsPoolA >> 4) & 0x0F)
        : 0;
    int exterminatedPercentHundredths = exterminatedCount * 10000 / 326;
    current.ExterminatedCount = exterminatedCount;
    vars.ExterminatedCount = exterminatedCount;
    vars.ExterminatedPercent = (exterminatedPercentHundredths / 100).ToString()
        + "." + (exterminatedPercentHundredths % 100).ToString("00") + "%";
    vars.StartingNow = false;

    if (DateTime.UtcNow >= vars.NextOptionsPoll)
    {
        vars.NextOptionsPoll = DateTime.UtcNow.AddMilliseconds(500);
        try
        {
            if (System.IO.File.Exists(vars.OptionsPath))
            {
                foreach (string optionLine in System.IO.File.ReadAllLines(vars.OptionsPath))
                {
                    string option = optionLine.Trim();
                    if (option.StartsWith("modos=", StringComparison.OrdinalIgnoreCase))
                    {
                        string value = option.Substring("modos=".Length).Trim();
                        if (value == "0")
                            vars.AllModes = false;
                        else if (value == "1")
                            vars.AllModes = true;
                        break;
                    }
                }
            }
        }
        catch
        {
            // Preserve the last known value if the options file is unavailable.
        }
    }

    if (!current.ValidGame)
    {
        vars.StartEventSeen = false;
    }
    else if (current.RamBase > 0 && vars.AllModes)
    {
        // The selector task is on gDisplayTaskList (guest RAM 0x8007A110).
        // State 1 waits for the choice; state 2 is entered only after confirmation.
        // This same state transition covers fresh New Game and NG+ and does not
        // start while a save slot is merely being selected or loaded.
        uint node = unchecked((uint)memory.ReadValue<int>(
            new IntPtr(current.RamBase + 0x7A110)));
        var visited = new System.Collections.Generic.HashSet<uint>();

        for (int taskIndex = 0;
             taskIndex < 256 && node >= 0x80000000u && node < 0x80200000u;
             taskIndex++)
        {
            if (!visited.Add(node))
                break;

            long taskOffset = (long)node - 0x80000000L;
            IntPtr taskAddress = new IntPtr(current.RamBase + taskOffset);
            uint callback = unchecked((uint)memory.ReadValue<int>(
                IntPtr.Add(taskAddress, 0x14)));

            if (callback == 0x8017F6C8u)
            {
                int taskState = memory.ReadValue<int>(
                    IntPtr.Add(taskAddress, 0x30));

                if (current.Room == 276
                    && current.Warp == 7
                    && taskState == 1)
                {
                    // Re-arm for the next run when a new selector opens.
                    vars.StartEventSeen = false;
                }
                else if (current.Room == 276
                    && current.Warp == 7
                    && taskState == 2
                    && !vars.StartEventSeen)
                {
                    vars.StartEventSeen = true;
                    vars.StartingNow = true;
                }
            }

            node = unchecked((uint)memory.ReadValue<int>(taskAddress));
        }
    }
    else if (current.RamBase > 0)
    {
        // Without All modes, a New Game menu choice is the run start. The
        // launch task may be missed between polls, so also recognize its
        // session-start handoff. If LiveSplit attaches after that handoff,
        // use the mode selector's confirmed state as a fallback. Save loads
        // retain pendingPlayerPos=1.
        uint node = unchecked((uint)memory.ReadValue<int>(
            new IntPtr(current.RamBase + 0x716E0)));
        var visited = new System.Collections.Generic.HashSet<uint>();
        bool startSequenceTaskFound = false;

        for (int taskIndex = 0;
             taskIndex < 256 && node >= 0x80000000u && node < 0x80200000u;
             taskIndex++)
        {
            if (!visited.Add(node))
                break;

            long taskOffset = (long)node - 0x80000000L;
            IntPtr taskAddress = new IntPtr(current.RamBase + taskOffset);
            uint callback = unchecked((uint)memory.ReadValue<int>(
                IntPtr.Add(taskAddress, 0x14)));

            bool newGameLaunch =
                callback == 0x8002B834u
                && memory.ReadValue<int>(IntPtr.Add(taskAddress, 0x34)) == 0;

            int taskState = memory.ReadValue<int>(
                IntPtr.Add(taskAddress, 0x30));
            bool newGameSessionStartup =
                callback == 0x8002C028u
                && taskState >= 0
                && taskState <= 2
                && current.GameRunning != 0
                && current.PendingPlayerPos == 0
                && current.ClearCount == 0
                && current.Room == 276
                && current.Warp == 7;

            if (newGameLaunch || newGameSessionStartup)
            {
                startSequenceTaskFound = true;
                if (!vars.StartEventSeen)
                {
                    vars.StartEventSeen = true;
                    vars.StartingNow = true;
                }
            }

            node = unchecked((uint)memory.ReadValue<int>(taskAddress));
        }

        // When attaching after New Game, the mode selector is the next
        // persistent marker. State 2 is still confirmation-only.
        node = unchecked((uint)memory.ReadValue<int>(
            new IntPtr(current.RamBase + 0x7A110)));
        visited.Clear();

        for (int taskIndex = 0;
             taskIndex < 256 && node >= 0x80000000u && node < 0x80200000u;
             taskIndex++)
        {
            if (!visited.Add(node))
                break;

            long taskOffset = (long)node - 0x80000000L;
            IntPtr taskAddress = new IntPtr(current.RamBase + taskOffset);
            uint callback = unchecked((uint)memory.ReadValue<int>(
                IntPtr.Add(taskAddress, 0x14)));

            if (callback == 0x8017F6C8u)
            {
                int taskState = memory.ReadValue<int>(
                    IntPtr.Add(taskAddress, 0x30));

                if (current.Room == 276
                    && current.Warp == 7
                    && (taskState == 1 || taskState == 2))
                {
                    startSequenceTaskFound = true;

                    if (taskState == 2 && !vars.StartEventSeen)
                    {
                        vars.StartEventSeen = true;
                        vars.StartingNow = true;
                    }
                }
            }

            node = unchecked((uint)memory.ReadValue<int>(taskAddress));
        }

        // Clear the latch once the New Game/selector sequence is gone, so a
        // later run can start from its own New Game selection.
        if (!startSequenceTaskFound)
            vars.StartEventSeen = false;
    }

    vars.DoorSplit = false;
    if (!current.ValidGame)
    {
        vars.LastRoom = 0;
    }
    else if (current.Room != 0)
    {
        // Room 0 is a loading sentinel, not a room to split on.
        if (current.Room != vars.LastRoom)
        {
            if (!vars.IgnoreFirstDoor || vars.LastRoom == 276)
            {
                vars.DoorSplit = vars.LastRoom != 0;
            }
            vars.IgnoreFirstDoor = false;
        }
        vars.LastRoom = current.Room;
    }

    // Glutton's two arena checkpoints are its live phase field, rather than a
    // saved game flag. The host task is published by actor_403200 at guest
    // address 0x8015F8F0; Task::work is at +0x1C and GluttonWork::phase at +0xF08.
    vars.GluttonPhase1Split = false;
    vars.GluttonPhase2Split = false;
    if (current.ValidGame && current.RamBase > 0 && current.Room == 1063)
    {
        try
        {
            uint hostTask = unchecked((uint)memory.ReadValue<int>(
                new IntPtr(current.RamBase + 0x15F8F0)));
            if (hostTask >= 0x80000000u && hostTask < 0x80200000u)
            {
                IntPtr taskAddress = new IntPtr(
                    current.RamBase + (long)hostTask - 0x80000000L);
                uint callback = unchecked((uint)memory.ReadValue<int>(
                    IntPtr.Add(taskAddress, 0x14)));
                uint hostWork = unchecked((uint)memory.ReadValue<int>(
                    IntPtr.Add(taskAddress, 0x1C)));

                if (callback == 0x80140E6Cu
                    && hostWork >= 0x80000000u
                    && hostWork < 0x80200000u)
                {
                    IntPtr workAddress = new IntPtr(
                        current.RamBase + (long)hostWork - 0x80000000L);
                    short phase = memory.ReadValue<short>(
                        IntPtr.Add(workAddress, 0xF08));

                    if (phase >= 0 && phase <= 3)
                    {
                        if (vars.GluttonPhaseKnown)
                        {
                            vars.GluttonPhase1Split =
                                vars.GluttonPreviousPhase < 1 && phase >= 1;
                            vars.GluttonPhase2Split =
                                vars.GluttonPreviousPhase < 2 && phase >= 2;
                        }
                        vars.GluttonPreviousPhase = phase;
                        vars.GluttonPhaseKnown = true;
                    }
                    else
                    {
                        vars.GluttonPhaseKnown = false;
                        vars.GluttonPreviousPhase = -1;
                    }
                }
                else
                {
                    vars.GluttonPhaseKnown = false;
                    vars.GluttonPreviousPhase = -1;
                }
            }
            else
            {
                vars.GluttonPhaseKnown = false;
                vars.GluttonPreviousPhase = -1;
            }
        }
        catch
        {
            // A task can be torn down while the room is changing.
            vars.GluttonPhaseKnown = false;
            vars.GluttonPreviousPhase = -1;
        }
    }
    else
    {
        vars.GluttonPhaseKnown = false;
        vars.GluttonPreviousPhase = -1;
    }
}

start
{
    return vars.StartingNow;
}

onStart
{
    // Keep the first-door latch, but let the door tracker split when leaving 276.
    vars.IgnoreFirstDoor = current.Room == 0 || current.Room == 276;
    vars.RunStarted = true;
}

reset
{
    // Reset only after a started run returns to the title/menu session.
    return current.ValidGame
        && vars.RunStarted
        && old.GameRunning != 0
        && current.GameRunning == 0;
}

onReset
{
    vars.RunStarted = false;
    vars.StartEventSeen = false;
    vars.LastRoom = 0;
    vars.DoorSplit = false;
    vars.IgnoreFirstDoor = false;
    vars.GluttonPhaseKnown = false;
    vars.GluttonPreviousPhase = -1;
}

// Feed load pauses to LiveSplit's Game Time clock for LRT; no gameTime override
// is used, so the clock accumulates RTA minus these intervals rather than IGT.
// Room 0 is the transition sentinel; PausePlayClock is raised only during
// CD file loads, avoiding the broader CD-busy interval used by streamed movies.
isLoading
{
    return current.ValidGame
        && (current.Room == 0 || current.PausePlayClock != 0);
}

// End when Eve's HP reaches zero in the final room.
split
{
    return current.ValidGame && !vars.StartingNow && (
        (settings["doors"] && vars.DoorSplit)
        || (settings["keyItems"] && (
            (current.KeyItem0 & (~old.KeyItem0 & 0xFF)) != 0
            || (current.KeyItem1 & (~old.KeyItem1 & 0xFF)) != 0
            || (current.KeyItem2 & (~old.KeyItem2 & 0xFF)) != 0
            || (current.KeyItem3 & (~old.KeyItem3 & 0xFF)) != 0
            || (current.KeyItem4 & (~old.KeyItem4 & 0xFF)) != 0
        ))
        || (settings["battles"]
            && old.ValidGame
            && current.ExterminatedCount > old.ExterminatedCount)
        || (settings["bossSplits"] && settings["bossNo9Akropolis"]
            && current.Room == 272
            && current.CurrentObjective == 8
            && old.CurrentObjective != 8)
        || (settings["bossSplits"] && settings["bossNo9Dryfield"]
            && current.Room == 521
            && current.BattlePhase == 2
            && old.BattlePhase != 2)
        || (settings["bossSplits"] && settings["bossBurner"]
            && current.Room == 1064
            && ((current.BurnerFlagPair >> 4) & 0x0F) != 0
            && ((old.BurnerFlagPair >> 4) & 0x0F) == 0)
        || (settings["bossSplits"] && settings["bossBlizzardPhase1"]
            && current.Room == 1026
            && (current.MineCavernEventPair & 0x0F) == 1
            && (old.MineCavernEventPair & 0x0F) == 0)
        || (settings["bossSplits"] && settings["bossBlizzardPhase2"]
            && current.Room == 1026
            && (current.MineCavernEventPair & 0x0F) == 2
            && (old.MineCavernEventPair & 0x0F) == 1)
        || (settings["bossSplits"] && settings["bossGluttonPhase1"]
            && current.Room == 1063
            && vars.GluttonPhase1Split)
        || (settings["bossSplits"] && settings["bossGluttonPhase2"]
            && current.Room == 1063
            && vars.GluttonPhase2Split)
        || (settings["bossSplits"] && settings["bossProtoGenerator"]
            && current.Room == 1297
            && (current.GeneratorFlagPair & 0x0F) != 0
            && (old.GeneratorFlagPair & 0x0F) == 0)
        || (settings["bossSplits"] && settings["bossBetaGenerator"]
            && current.Room == 1296
            && ((current.GeneratorFlagPair >> 4) & 0x0F) != 0
            && ((old.GeneratorFlagPair >> 4) & 0x0F) == 0)
        || (settings["bossSplits"] && settings["bossPuppetStinger"]
            && current.Room == 1305
            && current.BattlePhase == 2
            && old.BattlePhase != 2)
        || (settings["bossSplits"] && settings["bossBrahman"]
            && current.Room == 1072
            && (current.BrahmanScenePair & 0x0F) == 3
            && (old.BrahmanScenePair & 0x0F) != 3)
        || (current.Room == 1046 && current.EveHP <= 0 && old.EveHP > 0)
    );
}
