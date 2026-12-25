# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Now
**Moths with a wish.** At every place on the road waits one moth that wants a certain garden: seven Choirbells, or all nine kinds, or no two of a kind side by side. Finish a garden there that grants it, and the moth flies along from then on. One moth at a time helps you, and each gives you something new to do. So there is a reason to go back to every lit place, the two ways at a fork lead to different helpers, and gardens stop looking alike. Chosen in entry 15 of JOURNAL.md, where the numbers are.

It takes the place of steps 4 and 5 of the road.

- [x] **1. The first moth.** Magpie at the Old Meadow wishes for all nine kinds, and can then trade two plants once a night. The whole loop is there, behind `moths_fly` in `content.gd` (version 14).
- [ ] **2. The fork.** Fallen Wall and Still Pond get theirs. A page behind a button on the map shows who flies with you, what each can do and where the others wait. Tap one to take it along. It stays until you choose another, so there is no extra step before a garden. Turn it on for players. A new moth is an entry in `MOTHS`, a way to count its wish (`wished` and `is_wished` in `rules.gd`), its help, a drawing in `art.gd`, and the bots test it by themselves. Real moths have good names: the Brick, the Drinker, the Lackey, the Footman.
- [ ] **3. The rest of the road.** A wish for every place, and a new helper for as many as deserve one.
- [ ] **4. Home.** Past the Lantern Gate, once enough moths fly with you. One long garden with all your moths helping at once, that asks for more than any other. More moths make it easier. This is the end the first line of the game promises.

**What fits on the screen** (tried at both sizes): the counter, a moth, a plant and "5/7", fits between the glow and what the night needs. The moth that helps sits left of the pot, as large as the pot is high. The button for the page fits at the top right of the map. The closer look at a place has to be about 36 higher, or the wish covers the second line about the ground.

**Wishes that work.** The first number is how often a bot that wants it wins the garden with the wish granted, on Steady. The second is how often it happens by accident. Only 24 and 50 games each, so check a wish again when it goes in. Good ones are at 30 to 80 and under 10. A wish below that is only for someone who likes it hard.

| Place | Wish |
|---|---|
| Old Meadow | all nine kinds 79/2, 7 Choirbells 58/0 |
| Fallen Wall | no two of a kind side by side 58/0, 6 Gossipvines 41/2 |
| Still Pond | 6 Choirbells 37/2, 7 Huddlebuds 41/8 |
| Standing Stones | 5 Gossipvines 37/0, no two of a kind side by side 54/0 |
| Twin Pools | 7 Huddlebuds 41/4, all nine kinds 50/0 |
| The Ford | 7 Lanternroots 50/8, 6 Huddlebuds 41/6 |
| Moon Well | 6 Huddlebuds 41/6 |
| Green Barrows | 7 Eldermosses 37/2, 7 Choirbells 50/2 |
| Old Bells | all nine kinds 33/0, 6 Lanternroots 33/8 |
| Hermit Hill | 7 Wallflowers 45/6, 5 Candlecaps 25/6 |
| Mirror Court | four corners of one kind 45/4 |
| The Causeway | 6 Huddlebuds 41/0, 5 Gossipvines 45/4 |
| Elder Grove | all nine kinds 45/0, a full row or column of one kind 29/2 |
| Lantern Gate | a full row or column of one kind 41/2, 6 Huddlebuds 41/6 |

**Helpers that work.** Wins of the greedy bot on Steady, 100 games each, and on Wild, 80 each. Alone it wins 57 and 31.

| Help | Steady | Wild |
|---|---|---|
| Once a night, two plants trade places | 79 | 45 |
| Rests on one plant, which glows 8 more, and can be moved any time | 73 | 46 |
| Once a night, three new seeds | 65 | 31 |
| One night may fall short | 63 | 36 |
| Too strong: once a night, plant a seed twice for one turn | 90 | |
| Too strong: rests on one plant, which glows double | 90 | |

What nights ask for stays as it is. A helper is what makes Wild and the far places friendlier.

## Later
- Another valley after Home, with its places and roads laid out anew.
- Mirrorleaves are what the bots plant most, about 7 in a winning garden nearly everywhere. Wishes pull away from that. If people do the same, look at the plant itself.
- Candlecaps are the weakest plant to take along almost everywhere, and with Hermit Lilies the hardest wish. Hermit Hill suits them best.
- More ground, not tried yet: shade where plants glow half (a place for the ones that only help others), and brambles that give way once two plants grow beside them.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

## Done
**The road home** (versions 10 to 13). A map through a dark valley with fourteen places, each with ground of its own: stones, ponds, mounds and old plants. One plant comes along from garden to garden, and what grew at a place spreads into the land around it. New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady, with every kind of plant coming along in turn.
