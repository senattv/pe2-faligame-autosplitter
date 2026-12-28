# Parasite Eve 2 HD Remaster Autosplitter

A scriptable autosplitter for [LiveSplit](https://livesplit.org) to be used on the [Parasite Eve 2 HD Remaster](https://github.com/faligame/Parasite-Eve-2-HD-Remaster),
maintained by faligame.

# How to use it

 * Download the `pe2-autosplitter.asl` file.
 * On LiveSplit, right click, select `Edit Layout`.
 * Click the `+` icon > `Control` > `Scriptable Auto Splitter`.
 * Under `Script Path`, navigate to the `pe2-autosplitter.asl` file you just downloaded.
 * Activate the options for `start`, `split` and `reset`.

# How it works
 1. Timer starts when you either click "New Game" or select the mode (replay/bounty/scavenger/nightmare)
 2. Game can be timed in either Real Time Attack (RTA), In-Game Time (IGT) or Load Removal Time (LRT)
  - RTA never stops the clock regardless of game state
  - IGT reads the game's time, which stops in the pause menu, battle triggers and battle results
  - LRT pauses the time while the game is loading camera and door transitions
 3. You can split at the following checkpoints, and many can be on at the same time:
  - Door transitions
  - Key items
  - End of battles (useful for 100% runs)
  - Defeating specific bosses
