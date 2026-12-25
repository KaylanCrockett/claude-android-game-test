# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Now
**The road home.** The moths cross a dark valley, and every finished garden is a light they can fly to. The road leads from place to place. Each place has ground of its own, so it asks for a different garden, and the map keeps what you grew there. It should be worth following for its own sake: seeing what the next place is, choosing the way, and bringing something along.

- [x] **1. The first stretch** (version 10): the map, seven places with a fork, stones and ponds.
- [x] **2. Something comes along** (version 11): one plant from the last garden travels in the pot. While it lives, each plant of its kind glows 2 more, so the best choice depends on the ground ahead.
- [x] **3. The second stretch** (version 12): seven more places past the Moon Well with another fork, mounds, old plants that can't be dug up, and a map that moves with the thumb.
- [ ] **4. Forks that matter.** Now you can light both ways, so a fork only decides the order. Maybe each way gives something different for the rest of the road. The plant that comes along is a good hook: one way could make its gift stronger, or let a second plant come. It could also remember the places it has helped to light. The second fork is already uneven: Old Bells leads on to both the Mirror Court and The Causeway, Hermit Hill only to The Causeway.
- [ ] **5. Home.** The road ends somewhere worth reaching, and there is a reason to travel again. It leads through the Lantern Gate now, which was made to be the way out of the valley.

New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady, with every kind of plant coming along in turn.

## Later
- Candlecaps are the weakest plant to take along almost everywhere. Hermit Lilies have the mounds now, but no place asks for Candlecaps yet.
- More ground, not tried yet: shade where plants glow half (a place for the ones that only help others), and brambles that give way once two plants grow beside them.
- Moths with tastes, that only come to certain plants.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

## Done
Nothing yet.
