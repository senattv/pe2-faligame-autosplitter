# Parasite Eve 2 HD Remaster Autosplitter

![PE2 HD Remaster autosplitter settings](https://raw.githubusercontent.com/senattv/pe2-faligame-autosplitter/main/pe2-autosplitter-screenshot.png)

A scriptable autosplitter for [LiveSplit](https://livesplit.org) to be used on the [Parasite Eve 2 HD Remaster](https://github.com/faligame/Parasite-Eve-2-HD-Remaster),
maintained by faligame.

# How to use it

 * Download the `pe2-autosplitter.asl` file.
 * On LiveSplit, right click, select `Edit Layout`.
 * Click the `+` icon > `Control` > `Scriptable Auto Splitter`.
 * Under `Script Path`, navigate to the `pe2-autosplitter.asl` file you just downloaded.
 * Activate the options for `start`, `split` and `reset`.

# How it works

1. Timer starts when you either click "New Game" or select the mode
(replay/bounty/scavenger/nightmare)

2. Game can be timed in either Real Time Attack (RTA), In-Game Time (IGT) or Load Removal Time (LRT)
  - RTA never stops the clock regardless of game state
  - IGT reads the game's time, which stops in the pause menu, battle triggers
    and battle results
  - LRT pauses the time while the game is loading camera and door transitions

3. You can split at the following checkpoints, and many can be on at the same
    time:
  - Door transitions
  - Individual key-item splits, selectable in the autosplitter settings
  - End of battles (useful for 100% runs)
  - Defeating specific bosses

# Variables you can visualize

You can keep multiple variables visible by using the [ASL Var
Viewer](https://github.com/hawkerm/LiveSplit.ASLVarViewer) plug-in. Examples
include:
 - The in-game timer (IGT), to check side-by-side with your current timing
   method
 - The number of battles won, which has special logic for horned strangers
 - The exterminated number and %. If you are running 100%, you can monitor if
   you are on track or if you missed a battle.
