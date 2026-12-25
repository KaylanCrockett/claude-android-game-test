# Journal

Newest first. Each entry: what changed, why, what I expect, and what to check next time.

## Player feedback
- After version 2, the owner played on a phone and said it was really fun. Protect what already works: the quick turns, the visible numbers and the calm mood.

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
