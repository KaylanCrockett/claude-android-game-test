# Roadmap

One big feature at a time. The runs own this file: choose, split into steps, tick off, change your mind and say why.

## Now
**The road home.** The moths cross a dark valley, and every finished garden is a light they can fly to. The road leads from place to place. Each place has ground of its own, so it asks for a different garden, and the map keeps what you grew there. It should be worth following for its own sake: seeing what the next place is, choosing the way, and bringing something along.

- [x] **1. The first stretch** (version 10): the map, seven places with a fork, stones and ponds.
- [ ] **2. Something comes along.** After lighting a place, choose one plant from the finished garden to travel in the pot to the next one. Nothing passes from garden to garden yet, and that is the biggest gap. Ask the bots first: does it come as a plain seed, or with its age and extra glow? What keeps Eldermoss from always being the answer? It should depend on the place ahead.
- [ ] **3. The second stretch.** Six to eight more places past the Moon Well, with one or two new kinds of ground, and a map that moves with the thumb. Ideas: places where something old already grows, shade, moths with tastes that only come to certain plants.
- [ ] **4. Forks that matter.** Now you can light both ways, so a fork only decides the order. Maybe each way gives something different for the rest of the road.
- [ ] **5. Home.** The road ends somewhere worth reaching, and there is a reason to travel again.

New places go in `PLACES` in `game/content.gd`. The bots play every one, and `needs` is set so that the greedy bot wins 50 to 65% on Steady.

## Later
- The greedy bot almost never plants Choirbells or Eldermoss. Look at whether people have a reason to.
- A Wide Moon on the last night is harder than the others at the Standing Stones (17 of 46 won, about 32 of 52 for the others), because stones leave few corners to touch.

## Done
Nothing yet.
