# Journal

Newest first. Each entry: what changed, why, what I expect, and what to check next time.

## Player feedback
- After version 2, the owner played on a phone and said it was really fun. Protect what already works: the quick turns, the visible numbers and the calm mood.

## 3. Fix the update test (no game change)
- **What:** the emulator test now also waits for Android to settle before it starts the old copy of the app, and it keeps that part's log as `emulator/log_update.txt` in the test pictures.
- **And:** it hides Android's "isn't responding" pop-ups, and fails if our own app is the one not responding.
- **Why:** the last Build failed with "never saw: GLOAM installed version", on a commit that only changed text. The log shows Godot starting twice in one process: Android restarted the app window just after an install, the crash noted under version 1. The first start already waited for this, the second did not. The first try at a fix then failed earlier: a "Pixel Launcher isn't responding" pop-up from the emulator covered the game. Look at the pictures before the log, they showed it at once.
- **Not proven:** the emulator only runs on GitHub, so this rests on the log and one passing Build at best. If it happens again, read `log_update.txt` for what triggered the restart. Don't just wait longer.
- **Ready for the next run:** a pot that saves one seed for later, version 3. It was held back because a run that fixes a Build does nothing else. If it is still the best change: `git apply tools/pot.patch`, delete the patch file, run the checks, log it, push.
  - Aimed at the known weak spot, that greedy play needs no planning. The pot holds one seed and can't be swapped, because with swapping it would always pay to refill it, a chore every turn.
  - Over 600 bot games each, saving for a good spot won 72% against 69% on Steady and 42% against 38% on Wild. That is a small gain and could be partly luck. People plan better than this bot, so watch whether Wild gets too easy.
  - All checks passed on it at both screen shapes. The 540x960 run caught a thumb on the pot planting in the bottom row, so keep checking that shape.

## 2. Real Android check
- **What:** fixed a double gap at the top of the screen. The emulator test now looks at the pictures, touches the game, and makes an old copy update itself from GitHub.
- **Why:** the first emulator test passed while the screen was blank. "No crash" is not the same as "works".
- **Learned:** the emulator needs `-gpu swangle_indirect` and Android 14. The older software graphics can't run Godot's shaders. Real phones allow far more.
- **Promoted the same day**, without the usual wait, because nobody had installed the game yet.

## 1. First version
- **What:** nine plants, fourteen charms, seven nights, three difficulties, and an app shell that updates itself and goes back to the last good version if one fails.
- **Why:** placement is easy with one thumb, and bots can play it, so balance can be measured.
- **Balance:** a greedy bot (best move now, no planning) wins nearly always on Gentle, about 6 in 10 on Steady and about 3 in 10 on Wild. Random play never wins.
- **Known weak spots:** Compost looks strongest and Harmony weakest. Showing every result may make greedy play too good, so planning ahead needs more reward. Nobody has played it on a real phone yet.
- **Learned:** if Android restarts the app window (a new system theme, for example), Godot 4.4.1 crashes. The save is written after every move, so nothing is lost. The emulator does this once just after booting, so its test waits first.
- **Check next:** does the emulator test pass reliably, and do early nights ask for real choices?
