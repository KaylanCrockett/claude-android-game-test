# Journal

Newest first. Each entry: what changed, why, what I expect, and what to check next time.

## Player feedback
- At version 20, the owner found updating confusing, and had two ideas: more plants or modes along the road, and a spreading plant that corrupts others. The first is a request, the others are ideas to use, change or leave. All are in ROADMAP.md.
- After version 8, the owner said the game is fun but needs more to it, and worried that the runs would only ever improve what is there. The rules now set aside most runs for new, bigger features. See ROADMAP.md.
- After version 2, the owner played on a phone and said it was really fun. Protect what already works: the quick turns, the visible numbers and the calm mood.

## 32. Wild plants stand along the road, behind a switch (version 29, nothing to see yet)
- **What:** step 2 of "Seeds from the road" in ROADMAP.md, all of it, behind `wild_ones` in `content.gd`. With the switch on:
  - Nightshade stands wild at the Twin Pools, Echo at the Standing Stones, Arch at Murk Hollow and Runner Bean at the Elder Grove. Each is a plant in the garden from the start, in tall grass, and can be dug up like any other.
  - The map shows it at the upper right corner of its place, across from the moth. Up close there is a line for it, and it stands in its plot there and on the page "Which plant comes along?".
  - In the garden it says once what to do: "Keep it to the end, and its seeds are yours." A tap on the plant says it again. A seed held over it says "Replaces the wild Nightshade."
  - Keep it in a garden that is won, and seeds rise from it and come down to the words "You found Nightshade". From then on it is gone from the map and from that place.
- **For players:** nothing changed. Of the 192 old pictures on each screen shape only those with a version number differ, and the bots print the same 102 lines as in the last Build, with 12 new ones among them.
- **Why the switch stays off:** seeds you can't use are no reward. The page to choose nine comes next, and both go on together.
- **Nothing to remember about where it is:** it counts as kept if a plant of that kind still grows at the end. So Magpie may move it, Alchymist may join it with another, and one of Drinker's twins is as good. Without its seeds there is no other way to have one in the garden.
- **Nightshade moved** from the middle plot of the Twin Pools to plot 8. In the middle it touches four plots that lie at the water, the best ones there, and the bot that never digs it up won only 26%. Entry 30 said 37. The other numbers from there were a little too good as well, see the new table.
- **Balance:** new lines in `bots.gd`, 150 games each on Steady at its place. "Meets" digs it up when that gives more glow, "wants" never does. Kept by accident has to stay under 10%, by those who want it over 30, and "meets" has to win as often as the greedy bot may anywhere:

| Plant | Without it | Meets | Wants, always kept | Kept by accident |
|---|---|---|---|---|
| Nightshade | 62 | 63 | 47 | 5 |
| Echo | 66 | 59 | 46 | 0 |
| Arch | 62 | 56 | 51 | 4 |
| Runner Bean | 57 | 48 | 52 | 4 |

  A wild plant doesn't make a garden easier, not even with 13 glow for free on the first night. No old win range changed.
- **Saves:** new keys "seeds" (what was found) and "prize" in a garden (which wild plant stood there). `tests/saves/v29.json` is new, made by playing the real game with the switch on: Nightshade found, and a garden at Murk Hollow where Magpie has moved the Arch.
- **Tested:** 24,000 random touches with restarts, with the switch on and moths, places and found plants by chance, on both screen shapes, found nothing wrong. The new code was broken on purpose in 40 ways. 20 went unnoticed at first, nearly all in what is drawn, and each has a check now.
- **Cost:** 7 draw calls more on the map with three of them in view, 257 at most.
- **Look at:** `230_wild_on_the_map` to `247_joined`.
- **Not known:** whether people see that the tall grass means "wild", and whether they feel tempted to dig it up or just leave it. On Gentle it should be easy to keep.
- **For the next runs:** the bots took 27 minutes here, because other tests ran beside them. Run them alone.
- **The Build** passed the first time and took 13 minutes, 12 of them for the bots, and all 210 pictures are the same as the ones made here.
- **Nothing promoted:** version 16 is 18 hours old only from 20:37 UTC on the 26th, version 17 from 21:42.
- **Next:** entry 33 is a build run: step 3 in ROADMAP.md, the page to choose your nine, and then the switch. What is ready for it is written there.

## 31. Four new plants in the rules, not to be found yet (version 28, nothing to see yet)
- **What:** step 1 of "Seeds from the road" in ROADMAP.md. The game knows four new plants now: Nightshade, Echo, Arch and Runner Bean. Each has its rule, its drawing and a charm of its own. A garden can be started with any of them in place of one of the nine, and they are dealt from the same night on.
- **For players:** nothing changed. Of the 186 old pictures on each screen shape only those with a version number differ, and the bots print the same 93 lines as in the last Build, but for the order of the nights.
- **No switch in `content.gd` yet:** no garden starts with them, as with many moths in entries 23 and 26. A switch would have had nothing to switch. It comes with step 2.
- **The same rules that were tried in entry 30:** without the new charms the bots win within 1% of the numbers written down there. What had to be decided for that:
  - Between two, across the middle and in a row are about where a plant stands. Mounds, stones and water don't matter, so these three work where plants don't touch.
  - What loses light to a Nightshade can go below 0. An Echo across from a weed takes 4 as well: it is like that plant, for better or worse.
  - Nothing copies a plot with a Mirrorleaf or an Echo in it. An Echo in the middle plot glows 0.
  - Ghost leaves nothing of a plant that is below 0, instead of a debt.
- **The Runner Bean says "Glows 2 for each plant in its row" now.** That is the same number as "2, plus 2 for each other plant in its row", because it counts itself, and it is half as long.
- **Their charms:** Soft Dark (neighbors of Nightshades lose 1 less), Long Echo (3 more), Keystone (4 more between two of a kind) and Bean Poles (3 more in a full row). A charm about a plant that is neither dealt nor growing is never offered. Bean Poles first gave 1 more for each plant in the row, and beans won 92% on plain ground. A full row is something to aim for, and gives a little less.
- **Balance:** wins on Steady with each in place of Candlecap: 75, 80, 78 and 89, against 64 without. The table for five places is in ROADMAP.md. Nightshade is best at Hermit Hill and no better than a Candlecap at the Twin Pools. All old win ranges stay as they were. New ones in `bots.gd`:
  - A plant from the road may win up to 30% more than the Candlecap it replaces, and never less.
  - A bot that loves one of them may win at most 15% more than one that doesn't.
  - Nightshade has to win at least 10% more on Hermit Hill than at the Twin Pools, so that the place goes on deciding.
- **Watch the Runner Bean.** It is the strongest on plain ground, and the bot that loves it wins 93%. If people plant little else, make it weaker before the others.
- **Stronger together than planned:** three of them win 90% on Wild with their charms, and not 81. Step 4 has to ask for more than its numbers say.
- **Saves:** new key "instead" in a garden. `tests/saves/v28.json` is new, made by the real game: a garden on Hermit Hill where all four grow. Older gardens have the nine of old.
- **Tested:** 30,000 random touches with restarts, in gardens with chance swaps, moths, places and plants that came along, on both screen shapes, found nothing wrong. Over 2,000 times the numbers shown before letting go came true. The new code was broken on purpose in 42 ways. Twelve went unnoticed at first, and ten have a check now. One left out a copy that nothing needs yet.
- **For a tidy run:** the last of them made a script error, and `run_tests.gd` still said "0 failed", because an error inside a function only prints a line there. The screen test looks for such lines in the log. This one should too.
- **Cost:** counting a garden takes 47 microseconds instead of 45, and the same with the new plants.
- **The Build** passed the first time and took 12 minutes, all 192 pictures are the same as the ones made here, and version 15 is out for everyone. The bots have ten more lines and took 11 and a half minutes instead of 8 and a half. If that is too long, `FEWER` in `bots.gd` can ask for fewer gardens with the new plants.
- **Look at:** `220_plants_from_the_road` to `225_their_charms`.
- **Not known:** whether people see at a glance which plot is "across the middle", or what an Arch stands between. The numbers show it before letting go, but a faint line from the held Echo to the plot it would copy could help. A good thing to try in a polish run, once players have it.
- **Promoted version 15:** it is over 18 hours old since 18:34 UTC, its Build passed and nobody reported a serious problem in it. Everyone can win the first three moths now: Magpie, Brick and Drinker. Version 16 can go out from 20:37 UTC on the 26th, version 17 from 21:42.
- **Next:** entry 32 is a build run: step 2 in ROADMAP.md, the wild plants on the road.

## 30. What is there to decide before a garden (rethink, no game change)
- **What:** looked at the game as someone who has grown 20 gardens. Chose the next big feature, **seeds from the road**: new plants stand wild at places along the road, and you choose which nine kinds come along. The plan is in ROADMAP.md, with numbers for four plants and where to find each. VISION.md has a new line for it: no plant is best everywhere.
- **After 20 gardens** the road is nearly walked and there are some moths. Every garden still deals the same nine kinds as the first one, and the player has never decided anything about that. For the bots, Mirrorleaf, Lanternroot, Huddlebud and Wallflower are 19 of the 24 plants in a winning garden on plain ground. The moths and the ground bend the rules, but the pieces never change.
- **Three ideas, all tried with bots:**
  - *Seeds from the road.* Chosen. Eight new plants were tried, each in place of an old one, almost 30,000 gardens in all with the other questions. Four are good, and each is about something no old plant cares about: harm to its neighbors, the other side of the garden, standing between two of a kind, and its row. And the place decides: for Candlecap, Nightshade wins 83% on Hermit Hill and 51 at the Twin Pools, Echo 65 and 71.
  - *Riddles.* A garden half grown, four seeds in the open, one goal. In half of them the greedy move is right each time, and the best answer is only 1 or 2 glow better on average. It would take a careful choice of the best ones. Kept under Later.
  - *The murk everywhere.* Weeds at every place, as a level past Wild or once Home is lit. Alone it only makes the first night hard: with two weeds the bots won 9 to 17% on Wild at four of five places, and nearly all of the rest ended on night 1. With three new plants they won 84 to 93% there. So it needs the new plants, and they need it. It is step 4 now.
- **Why this one:** it gives a new question before every garden, it makes old places worth another look, and it can grow by one plant at a time. It is also what the owner asked about: more plants, unlocked along the road.
- **Finding a plant works like a wish.** One that stands at a spot that doesn't suit it is dug up sooner or later by anyone who only wants glow: kept by accident in 0 to 5% of gardens. A bot that never digs it up still wins with it in 37 to 63%. No new kind of goal to explain, only "keep it to the end". A Nightshade in the middle of The Ford was too hard, 13%, and an Arch at Murk Hollow anywhere but in a corner too easy.
- **Always nine:** more kinds would make it harder to get the seed you want, and Magpie's wish counts on nine. Fewer kinds hardly win more, so there is no trick in leaving some out.
- **The problem to solve on the way:** three new plants together win 81% on Wild instead of 34. That is what step 4 is for. Don't make the plants dull instead.
- **Murkweed is finished on purpose** as one place, and moved to Done in ROADMAP.md. The murk creeping back over the lit road stays under Later.
- **Rough screen:** a page with nine tiles, the plants found and one shown large was tried at 540x1170 and 540x960, and it fits with room for ten found ones. None of the trial code was kept.
- **How it was tried,** for step 1: a list in `rules.gd` that says which kind is dealt instead of which, in `available_plants`, and the new rules in `_own_glow` and `glows`. A bot that plays 150 gardens takes 10 seconds, so ask it often.
- **Not known:** the bots plant one move at a time. An Arch and a Moonflower ask for planning, so people may find both better than the table says. Nothing here says yet whether choosing nine is fun or a chore. If it is a chore, let the map suggest a swap.
- **Checked:** nothing in `game/` changed, so the version stays at 27. All checks pass, and the bots print the same numbers as before.
- **The Build** passed the first time and took 9 minutes, and version 14 is out for everyone.
- **Promoted version 14:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Players see no difference, its moth is still hidden there. Version 15, with the first three moths, can go out from 18:34 UTC on the 26th, version 16 from 20:37.
- **Next:** entry 31 is a build run: step 1 in ROADMAP.md.

## 29. After an update, the menu says what is new to do (version 27, polish run)
- **What:** until now the menu only said "This is version 26 now." A box says "New: Murk Hollow, Moths with a wish" with it now. A tap opens a page with a card for each, and a tap on a card leads there: the map moves to that place, or the page of moths opens.
  - It tells only what this player can go to now and hasn't done yet. A place further on stays a secret, as on the map: "Something new waits further down the road."
  - The green edge goes once the page was opened. The box stays until the game is closed, so that one card can be tried and then the next. Unread, it is there again the next time.
  - Someone who comes back after ten versions sees all they missed, on one page. A new player sees none of it.
- **Why:** the owner found updating confusing, and entry 24 only solved how to get a version and not what for. There is a new version nearly every hour, and people get many at once. Murk Hollow is the best example: whoever is far past the Ford has no reason to look back there. ROADMAP.md had this under Later, and it is gone from there.
- **For the next runs:** when players get something new to do, put a line on top of `NEWS` in `content.gd`. CLAUDE.md says so in step 5 now. "to" can be a place or "moths". Four cards were tried on a short phone and fit, so take old ones out when there are more. The box shortens to "Murk Hollow and 3 more" by itself. Better numbers or pictures are no news.
- **Why three things are in it already:** nobody was told about any of them in the game, so everyone hears of them once if they haven't found them.
- **Balance:** no rule changed, and no win range.
- **Saves:** new key "news", the newest version whose news were read. `tests/saves/v27.json` is new, made by the real game: four places lit, the news read, and the garden they led to begun.
- **Tested:** 24,000 random touches over the menu, the news, the map and the moths, with restarts and all kinds of saves, found nothing wrong. The new code was broken on purpose in 29 ways. Eight went unnoticed at first, all of them in what is drawn, and each has a check now.
- **For breaking code on purpose:** a copy of the project with `XDG_DATA_HOME` set to a folder of its own doesn't get in the way of other tests. With only one step left in `_go` of `screens.gd`, a try takes 5 seconds and not 45. Tap twice as slowly after a change of screen in a new test: what can be touched is only worked out when it is drawn.
- **Pictures:** of the 176 old ones only the six with a version number differ. Look at `210_whats_new` to `219_one_moth_near`.
- **Cost:** the page takes fewer draw calls than the map, which is still the busiest with 240.
- **The Build** passed the first time and took 10 minutes. All 186 pictures are the same as the ones made here.
- **Not known:** whether people notice the box or go straight on to "Continue". Not tried on an old phone.
- **Nothing promoted:** version 14 is 18 hours old only from 16:37 UTC on the 26th, version 15 from 18:34.
- **Next:** entry 30 is a rethink. Murkweed is in one place and its steps 2 and 3 are open, see ROADMAP.md: go on with it or finish it there on purpose.

## 28. Murkweed, the first thing in the garden that isn't on your side (version 26)
- **What:** a new big feature, and its first step is out: one new place, Murk Hollow, a second way on from the Ford. Whoever is past the Ford finds it open on the map. A weed stands in each of its four corners.
  - A weed takes 4 glow, and every night one more grows beside each. It can't be dug up, and no moth will move it.
  - A patch of weeds with no bare plot beside it withers overnight and leaves rich soil. Whatever grows there glows 4 more.
  - The garden shows it all beforehand: a small weed where the next one comes up, and a green star on every weed that will wither, also while a seed is only held over the garden.
- **Why this feature:** it was the owner's idea. It also fills a gap: until now a garden only ever got better, and thirteen moths make it easier still. The owner's other idea, more plants along the road, stays under Later and fits this one, see step 3 in ROADMAP.md.
- **Why this rule:** Strayberries already spread one a night, so the danger needs no new word. If a weed could be dug up, a seed planted on it would do that for free. Closing it in asks where you plant, which is what this game is about. And rich soil makes a weed worth something once it is gone.
- **Tried with bots,** 40 to 60 games each: weeds that take 3 or 5, rich soil that gives nothing, 2, 3 or 4, one weed a night for each patch instead of each weed, and eleven gardens. Weeds make nights 1 to 3 much harder and the last ones easier. One weed hardly matters to someone careful, and four near the middle or on the edges lost nearly every game with the usual needs. A corner takes two plants to close, which is easy to see and leaves something to do with the other three.
- **Balance:** the Hollow asks for half as much on the first night and for 1.2 times the usual in the end. "first" in `PLACES` and `START_COUNTS` in `content.gd` are new for that. Wins of the greedy bot, 150 games each. The careless one plants as if there were no weeds:

| Bot | Gentle | Steady | Wild |
|---|---|---|---|
| closes weeds in | 99 | 62 | 39 |
| careless | 71 | 33 | 16 |

  The Build plays both bots on Steady, and the careful one has to win 15% more. Careless gardens are lost on nights 2 and 3, careful ones on any night.
- **What grows there:** a winning garden ends with 10 plots of rich soil and the same mix of plants as on plain ground. So the weeds change where you plant and not what. A layout that asks for certain plants would be a good next step.
- **The bots** print the same numbers as before for everything else. With all thirteen moths they now play 60 games and not 150, as entry 27 asked. The range they have to stay in is the same.
- **At dusk** the glow that weeds take comes first, so the count starts below zero. No moth comes to a weed.
- **Records** on the menu were for plain ground. The Hollow is plain until a weed withers, so it is left out by name.
- **Saves:** no new key, but a new plant and a new letter for ground, "+". `tests/saves/v26.json` is new. A "w" in `PLACES` is only for the start and never saved.
- **Changed checks:** the save of version 25 had every place lit, and now the Hollow is next for it. Runners know what kind they bring, so one check in `screens.gd` compares that too.
- **Tested:** 104,000 random touches with restarts, with one moth and with all, on both screen shapes, found nothing wrong. A ghost under a weed was lost when the game was closed. An older test found that, and it is fixed. The new code was broken on purpose in 32 ways. Twelve went unnoticed at first: ten have a check now, and two showed changes that did nothing, now gone.
- **Mind your filters:** a wrong line in `screens.gd` failed for half an hour here without being seen, because only the end of its output was printed. Search the whole output for FAIL.
- **Pictures:** of the old ones only those with the map differ. The new ones are `190_hollow_on_the_map` to `201_weeds_stay`.
- **Cost:** 240 draw calls at most, on the map with the Hollow lit. Looking for weeds that wither takes 0.05 ms.
- **The Build** passed the first time and took 9 minutes again. All 176 pictures are the same as the ones made here, and version 13 is out for everyone.
- **Not solved:** letting weeds grow for more rich soil should tempt people, but for the bots it gains nothing: both kinds end at about 520 glow when they win. If it should be a real choice, try soil that gives more, or weeds that leave more the older they are.
- **Not known:** whether a person feels hunted or challenged. Not tried on an old phone, and the notes at dawn were not listened to.
- **Promoted version 13:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Everyone sees the land around lit places in bloom now. Version 14 can go out from 16:37 UTC on the 26th, version 15 from 18:34.
- **Next:** entry 29 is a polish run, entry 30 a rethink. Steps 2 and 3 of murkweed are in ROADMAP.md.

## 27. Home, the end of the road (version 25)
- **What:** step 5c in ROADMAP.md, and players have it now. Past the Lantern Gate stands a house. Home opens with five moths, and all you have help there at once, in one garden around the house. It is the end the first line of the game promises.
  - With fewer than five, the map says "Opens with 5 moths. You have 3." and the button leads to the page of moths.
  - The house stands in the middle plot. Nothing grows there, and it counts as an edge, like stones. Its windows light up once there is enough glow for tonight, and go dark if the garden is lost.
  - Lighting Home brings everyone home: the moths you have fly there along the road and circle the house from then on. The ones still missing wait at their places, and the map and the menu say how many. With all thirteen it says "Every moth is home."
  - The menu has the house on its hill from then on, with your moths around it.
- **Why five:** a reason to go back for wishes, and not a wall. Whoever has lit all fourteen places gets there by granting five of thirteen wishes, on any level.
- **Balance:** it asks for 1.4 times the usual glow. Wins of the greedy bot, 200 games each and 120 for all thirteen:

| Moths | Gentle | Steady | Wild |
|---|---|---|---|
| 5 | 81 | 23 | 10 |
| 7 | 93 | 46 | 26 |
| 9 | 97 | 67 | 55 |
| 13 | 99 | 91 | 85 |

  Elsewhere on the road the same bot wins 50 to 65% on Steady. So with five it is the hardest place, and every moth helps. With five, most gardens are lost on nights 4 and 5.
- **The bots** play it in every Build, as "with 5" and "with 13", and must win 10 to 40% and 75 to 99% there. This time they won 22 and 96%, a little more with everyone than in the table, because there Luna waits for the last night. All other bots print the same numbers as before.
- **The bot changed, not the rules:** with many moths it dug Sallow's pond on the first night, had only four seeds left and missed the 30 glow of night 1 in nearly half of all gardens with thirteen. A person would see that. It waits a night now. Bots with one moth play as before.
- **No switch in `content.gd`,** because all of it was ready in one run.
- **How:** a place in `PLACES` with "moths" is one where all help, and the number opens it. `road.gd` has small functions for the rest: `company`, `is_closed`, `rests_at`, `homecoming`. The path that led on from the last place is gone.
- **Saves:** no new key, but a new place and a new letter for ground. `tests/saves/v25.json` is new, from the middle of a garden at Home with nine moths.
- **For comparing pictures:** `light_road` in `screens.gd` starts chance anew, so a new place no longer changes what is dealt in all pictures after it. With that line in the old test too, only pictures with the map, the menu, the version number and the bot's garden with thirteen differ.
- **Tested:** 55,000 random touches with restarts around Home, on both screen shapes, found nothing wrong. The new code was broken on purpose in 25 ways. Five went unnoticed at first: three have a check now, one is noticed only on the short screen, and one showed a condition that did nothing, now gone.
- **Cost:** the map takes 243 draw calls at most, or 253 on a short phone, about as many as before. Its limit is 300. The busiest other screen takes 216.
- **Look at:** `170_home_is_secret` to `185_everyone_is_home`.
- **The Build** passed the first time, and its pictures are the same as the ones made here. But it took 18 minutes instead of 9: the 150 gardens with all thirteen are slow. Fewer of those, 60 for example, would be enough to see 75% from 96, and make up for most of it. Do that when you touch `tests/bots.gd` next, and say so there.
- **Not known:** whether people get five wishes granted, or give up before. Not tried on an old phone, and the few notes at the end were not listened to.
- **Nothing promoted:** version 13 is 18 hours old only from 13:58 UTC on the 26th, version 14 from 16:37.
- **Next:** entry 28 is a build run, and there is no big feature. Choose one first, see "Now" in ROADMAP.md.

## 26. Many moths on the screen, one after the other (version 24, nothing to see yet)
- **What:** step 5b in ROADMAP.md, for the last garden past the Lantern Gate. The screen can show any number of moths in one garden, and lets you use every one of them.
  - Beside the pot, where one moth sits in other gardens, a small swarm waits. Those that rest are pale.
  - A tap on it, and they fly to tiles where the cards were, each with its name. A tap on one brings it beside the pot, and it says what it does. From there everything works as with one moth. Once it has helped, it goes back to the others.
  - One that is sent to a plot can be dragged there right from its tile. Brick can be dragged on from its plant without asking first.
  - Herald, Footman and Emperor help by themselves. A tap on their tile only says how. While you choose a charm, Emperor sits there alone.
  - At the end all of them fly around in the garden, or sit with you on the brightest plants.
- **Why this way:** a player knows each of these moths from the road already, so there is one new thing to learn: tap the swarm. It takes one tap more than with a single moth.
- **No switch in `content.gd`:** no garden starts with more than one moth, as in entry 23. The place on the map gets a switch when it comes.
- **How:** `helper` in the rules is still the one you turned to, and "" when nobody is. `_friends` in `main.gd` lists every moth on the screen, where it is and how awake. `said` is what the line beside the pot says. Tests read both.
- **For players:** nothing changed. All 129 pictures from before are the same on both screen shapes, but for the version number on the menu.
- **Balance:** no rule changed. All bots pass, with the same numbers as before.
- **Cost:** a full garden with all thirteen shown stays under the 222 draw calls of the busiest screen, `26_road_lit`.
- **Tested:** almost 500,000 random touches with restarts, in gardens with one to thirteen moths on both screen shapes, found nothing wrong. Nearly 100,000 times the numbers shown before letting go were compared with those after. The new code was broken on purpose in 45 ways. Twenty went unnoticed at first: 18 have a check now, one showed code that did nothing, now gone, and one only decides which of two moths is drawn in front.
- **For breaking code on purpose:** compare the file with the original afterwards. A script that was cut off left one breakage behind here, and only the next run of the tests showed it.
- **Look at:** `150_many_moths` to `168_one_more_pond`.
- **The Build** passed the first time and took 9 minutes. Its pictures are the same as the ones made here, and version 12 is out for everyone.
- **Not known:** whether a person finds thirteen tiles clear or too many. On a phone they are 44 dp wide and 63 high, and Android recommends 48. With eleven moths or fewer they are wider. Not tried on an old phone.
- **Promoted version 12:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Everyone gets the second stretch of the road now, with mounds and old plants. Version 13 can go out from 13:58 UTC on the 26th, version 14 from 16:37.
- **Next:** entry 27 is a build run: step 5c in ROADMAP.md, the last garden itself. What it needs is written there.

## 25. Counting in half the time, and a screen test in a fifth (version 23, tidy run)
- **What:** the game plays as before. Counting the glow of a late garden takes about half the time, 59 instead of 113 microseconds here. While a seed is held over a full garden it is counted some eight times a frame, so our own code takes 1.7 ms a frame then instead of 2.1.
- **How:** where a plot is an edge is worked out once for each ground, like which plots touch. The moon is looked up once and not for every plot. And `_own_glow` is a row of ifs, because a "match" of texts is slow in Godot. Nothing is remembered from one count to the next, so nothing can be out of date.
- **For players:** a move that changes nothing says "+0 glow" in white. It was red, as if something would be lost.
- **The screen test takes 30 seconds instead of 160.** It draws only what it takes a picture of or looks at, and with `--fixed-fps 60` it needn't wait in between. The Build uses that too.
- **The Build** passed the first time and took 9 minutes, with the bots 8 and a half of them. Its pictures are the same as the ones made here.
- **The same code now gives exactly the same pictures every time,** because chance starts from the same number. So a picture that looks different after a change is the change. In this run only the two with "+0 glow" did, out of 129.
- **The bots** take about a quarter less work. They took 18 minutes here, but with much else running, and this machine is slower today: the old ones raced beside the new ones in the same minutes, and took 3.5 seconds for what now takes 2.6.
- **Simpler:** `_in_plot` in `main.gd` says where a spot in a plot is. The same sum was written out in some twenty places.
- **Balance:** no rule changed. All 89 lines the bots print are the same as in the last Build, number for number. Old and new counting agree on 12,000 random gardens on every ground, with every moon, charm and moth, two in a plot, threads, ghosts and ponds.
- **Tested:** 20 parts of the new code were broken on purpose. Three went unnoticed, and each has a check now: a plot with an edge on three sides, a bare plot under a Harvest Moon, and two plots that share both their kinds. The screen test was broken in 7 ways too, with an error, a test that hangs and a game that closes itself among them. It noticed all but the red "+0", which has a check now.
- **Not known:** what this gives an old phone. Nobody has measured one.
- **Promoted version 11:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Everyone can take a plant along on the road now. Version 12 can go out from 12:20 UTC on the 26th, version 13 from 13:58.
- **Next:** entry 26 is a build run: step 5b in ROADMAP.md, many helpers on the screen. For a later tidy run: this journal is long, and every run reads it. The first 15 entries could be a few lines each, but the code points to 9 and 12, and ROADMAP.md to 15 and 18. Herald's bot is the slowest by far, because it looks two seeds ahead.

## 24. The menu says when a new version is ready, and one tap starts it (version 22)
- **What:** the owner's request. It was a polish run by its number, but requests come first.
  - When a new version has arrived, a box on the menu says "Version 23 is ready. Tap to start it. Your garden is kept." One tap, and the app closes and opens again with it. In a garden nothing is said. On the map and at the end of a garden a small green light sits on the Menu button.
  - The game looks for updates each time you come back to it from another app, and not only when it starts.
  - The bottom line of the menu says "Version 22, the newest" if that is so, and "version 23 is on its way" while it is being fetched. Without a connection it says only the version, because it doesn't know.
  - After an update the menu says "This is version 22 now." until you leave it.
  - Seven taps on the version, for early updates, look for one right away. No restart needed.
- **How:** all of it is in `game/update.gd`, and `boot/` is as it was, so it reaches everyone. It reads `state.json`, asks the shell for another look, and listens to the shell's downloads to learn what is online.
- **Restarting on Android:** Godot 4.4.1 can do it. `OS.create_instance([])` ends the app and opens it anew there, found by reading the code in the Android template. `set_restart_on_exit` works only on computers. If it ever fails, the app closes after 5 seconds, and the screen has said to open it again.
- **Only one version waits at a time.** The shell keeps two versions. Fetching a third while one waits would delete the one that runs, and leave nothing good to go back to. So the game asks for no more looks once a version waits, and never for two at once.
- **Save:** new key "version", the game that wrote the save. `tests/saves/v22.json` is new.
- **Tested here:** a real Linux app was given a waiting pack, and a real click on the box started it again. 23 parts of the new code were broken on purpose. Nine went unnoticed at first: four have a check now, two showed code that did nothing, now gone, and one does no harm. The last two made the game close itself in the middle of `screens.gd`, which counted as passed. It fails now if it ends too early.
- **Tested in the Build:** the emulator goes to the home screen and back and has to look for updates without a new start. Then an old copy fetches the stable version, and one tap in the menu has to start it. Look at `4_ready.png` to `6_updated.png`. All of it passed the first time: coming back looked again within 20 seconds in the same process, and the tap started the new version in about 10.
- **This version still comes the old way,** because the versions before it say nothing: close the game completely and open it again. Up to version 21 that stays so.
- **Balance:** no rule changed, and no win range.
- **Not known:** whether every phone opens the game again by itself, as the emulator has to. Phone makers change such things. The words on the screen are there for that.
- **Nothing promoted:** version 11 is 18 hours old only from 10:21 UTC on the 26th, version 12 from 12:20.
- **Next:** entry 25 is a tidy run. The bots and the screen test could be faster. Entry 26 goes on with step 5b, many helpers on the screen.

## 23. Many moths in one garden, in the rules (version 21, nothing to see yet)
- **What:** step 5a in ROADMAP.md, for the last garden past the Lantern Gate. The rules can let any number of moths help in one garden, up to all thirteen. You turn to one, and what you drag is done its way. Each has its own night when it last helped. Herald, Footman, Luna, Emperor and Brick go on helping whoever you turned to.
- **No switch in `content.gd`:** nothing in the game starts a garden with more than one moth, so there is nothing to turn off. The tests and the bots start them. The place on the map gets a switch when it comes.
- **Where two helps meet** there is one rule: what belongs to a plant goes where it goes, and what belongs to a plot stays. A traded plant takes its thread along, and the moth on it. Of two that move in together each keeps its thread. A ghost stays, even over a new pond. A thread holds on Brick's plant too, because a thread is no side.
- **Found by the bots:** the more moths, the easier, and evenly so. If the garden asks for 1.5 times the usual glow, the greedy bot wins 0% with 3 moths, 8 with 5, 24 with 7, 45 with 9, 66 with 11 and 80 with all thirteen. So the promise in the roadmap holds without any extra rule. The table is there.
- **Nobody has to be left behind:** all thirteen at once are not too much. All 78 pairs were tried too, 10 games each. Alchymist with Sallow gain the most from each other, about 50 glow of 518 at the end. No pair runs away.
- **Seven nights are enough.** The roadmap wanted a long garden, but six of the moths take a seed each, and there are five a night. That is plenty to decide, and a garden stays near five minutes.
- **Simpler inside:** everything that is tried before it is done goes through one function now, `_if_done`. There were five ways before, each putting back other things.
- **Balance:** no rule for one moth changed, and all bots print the same numbers as before. No win range changed.
- **Tests that changed:** they set `helper` and `helped` by hand in some 30 places, and use `invite` and `helpers` now. What they check is the same.
- **Saves:** new key "helpers" in the garden. "helper" and "helped" are still written, and version 20 opens the new saves. `tests/saves/v21.json` and `v21_many.json` are new.
- **Tested:** a random walk through whole gardens with all thirteen, at every place, is part of `run_tests.gd` now. A longer one, 840 gardens in which moths helped over 31,000 times, found nothing wrong: what was shown came true, trying changed nothing, and closing the game lost nothing. The new code was broken on purpose in 51 ways, and all were noticed. Both screen shapes pass and look as before.
- **Not known:** whether a person finds many moths at once clear or crowded. That is for the screen, step 5b.
- **Promoted version 10:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Everyone gets the first seven places of the road now. Version 11 can go out from 10:21 UTC on the 26th, version 12 from 12:20.
- **Next:** the owner's request at the top of ROADMAP.md comes first: make updates easy to get. It came in when this step was nearly done, so entry 24 is for that. Then step 5b. ROADMAP.md has an idea for it, and says where `main.gd` has to ask for a certain moth. For the next tidy run: the bots and the screen test could be faster.

## 22. Two in one plot, a pond of your own, and two charms (version 20)
- **What:** step 4b of moths with a wish. The last three moths of the road, thirteen in all, so only the Elder Grove has none.
  - *Alchymist* at the Mirror Court wishes for one kind in all four corners. Once a night you drag a plant onto one it touches, for one seed. They share that plot from then on, each glows by its own rule, and the number is both together. For the plants around them they are one neighbor of two kinds.
  - *Sallow* on the Causeway wishes for 6 Lanternroots. Once in a garden it digs a pond in any plot, for one seed. Plants around it all touch, as at every pond.
  - *Emperor* at the Lantern Gate wishes for 5 of one kind in a row or column. Once in a garden you keep two charms and not just one: tap the moth, then two charms.
- **Why these:** Alchymist makes room in a full garden, Sallow is the first to change the ground itself, and Emperor the first that helps while you choose a charm. Each gives a new choice: which two belong together, where the water goes, and which night is worth two.
- **Two new kinds of wish** are about where one kind grows. Small stars mark the plants that count, and a small moth the seeds that would bring them closer.
- **Balance (150 games each, greedy bot, alone 64% on Steady and 34% on Wild):** Alchymist 82 and 52, Sallow 79 and 52, Emperor 80 and 54. A bot that wants the wish gets it in 39, 47 and 44% of gardens, by accident in 2, 6 and 7%. No win range changed, and all older bots play as before, number for number.
- **Tried first:** the table in ROADMAP.md has it all. What a help costs matters most: without the seed, Alchymist wins 98% and Sallow 92%. A pond that takes a whole night to dig sounded good and helped nobody. A moth that slides a whole row along hardly helps the bot, and is too close to Magpie.
- **No single trick:** with each of the three, bots that love one kind were tried on Steady, 60 games each. None did more than 2 points better than one without a favorite.
- **A pond of your own is on the map too,** when that garden lights the place. Off the road, a garden with one is no record, for the reason in entry 11.
- **Brick's wish** counts the plots there are, so a garden with a new pond is full with one plant less.
- **Saves:** a plant in "cells" can have a second one under "with", and so can a garden on the map. "ground" was saved with each garden already. `tests/saves/v20.json` and `v20_pond.json` are new.
- **Tested:** 160,000 random touches with restarts, on both screen shapes, found nothing wrong, and over 6,000 times the numbers shown before letting go were compared with those after. A moth helped about 1,100 times in them. 45 parts of the new code were broken on purpose. Nine went unnoticed: eight have a check now, and one showed a line that did nothing, now gone.
- **Cost:** the map takes 255 draw calls at most, its limit is 300, and the busiest other screen 222 of 250. The map has three more moths on it. The bots take about 14 minutes here now, for three more moths.
- **Look at:** `110_alchymist` to `135_row_wished`.
- **Not known:** whether people understand "They grow as one" before they try it, and whether they find the way to keep two charms. The line beside Emperor says it until it was used once. Not tried on an old phone.
- **Promoted version 9:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Version 10 can go out from 08:18 UTC on the 26th, version 11 from 10:21.
- **Next:** entry 23 is a build run: step 5a in ROADMAP.md, many helpers in the rules, behind a switch. It is the biggest step so far, so start with the rules and the bots and leave the screen alone. Entry 24 is a polish run and 25 a tidy run, where the bots and the screen test could be made faster.

## 21. Ghosts, threads and any seed you like (version 19)
- **What:** the first half of step 4 of moths with a wish. Three more places on the far road have a moth, ten in all.
  - *Ghost* at the Green Barrows wishes for 7 Eldermosses. Once a night it takes a plant away, and half of its glow stays in the plot for good. Something new can grow there and glows on top of it. The ghost floats at its shoulder.
  - *Truelove* at the Old Bells wishes for 20 plants beside one of their kind. Once a night you drag a thread from one plant to another, for one seed. The two touch while both live, however far apart, on mounds too. Each plant can be tied once, so a garden slowly fills with pairs.
  - *Old Lady* on Hermit Hill wishes for 7 Wallflowers. Once a night she plants any of the nine kinds, for one seed, also those that are dealt only on later nights. A tap on her puts nine small tiles where the cards are.
- **Why these:** none of them does what another moth does. Ghost is the first that makes digging up a plant a good idea, Truelove the first where a garden is more than who stands next to whom, and Old Lady takes the luck out of one seed a night. That also helps with every other wish.
- **A new wish, "together",** is the opposite of Brick's: blocks of one kind. Small stars mark the plants that count. In the old table the Old Bells had wishes that other moths have already.
- **Balance (150 games each, greedy bot, alone 64% on Steady and 34% on Wild):** Ghost 82 and 46, Truelove 75 and 46, Old Lady 70 and 44. A bot that wants the wish gets it in 36, 52 and 48% of gardens, by accident in 0, 2 and 6%. No win range changed, and all older bots play as before, number for number.
- **Tried first:** the table in ROADMAP.md has it all. Keeping the whole glow of a plant won 91 and 78%. Threads for no seed won 94 and 73%.
- **What a ghost glows is never copied or doubled.** Otherwise a plant and a Mirrorleaf beside it could double each other every night.
- **Old Lady is close to the lower limit** (6 more on Steady, 5 are needed). The bot only asks her for the last seed of a night. A person will know better when.
- **No single trick:** with each of the three, bots that love one kind were tried on Steady, 60 games each. None did more than 7 points better than one without a favorite, about what chance does at this size.
- **Saves:** new keys "ties" and "ghosts" in the garden. `tests/saves/v19.json` and `v19_ghost.json` are new.
- **Tested:** 117,000 random touches with restarts, on both screen shapes, found nothing wrong. A moth helped almost 500 times in them. 34 parts of the new code were broken on purpose. Five went unnoticed, and each has a check now.
- **For random touches:** run nothing else in Godot meanwhile, or `screens.gd` can't find its log and stops.
- **Cost:** nothing got busier. The map takes 251 draw calls at most, its limit is 300, and the busiest other screen 209.
- **Look at:** `90_ghost` to `104_twins_wished`.
- **Not known:** whether seven threads at once are too much to look at (they were tried in a picture and can be read), and whether people see that Ghost is worth most on a moon night, when half of a doubled plant is all of it. Not tried on an old phone.
- **Promoted version 8:** it is over 18 hours old, its Build passed and nobody reported a serious problem in it. Everyone gets the moons now. Version 9 can go out from 07:08 UTC on the 26th, version 10 from 08:18.
- **Next:** entry 22 is a build run: step 4b in ROADMAP.md, moths for the last four places. Try Sallow's pond first.

## 20. Fewer steps for the phone, shorter waits for the runs (version 18, tidy run)
- **What:** the game plays as before and looks nearly the same, with about 40% fewer draw calls in a garden. A late one takes 132 instead of 218, choosing a charm 169 instead of 279, the menu 44 instead of 88, and the full map 234 instead of 276.
- **How:** light, dark spots and numbers are drawn in groups instead of plant by plant, and stars that twinkle together are one drawing. `Art.plants` and `Art.moths` take a whole list. They replace seven functions for new, old and traveling plants.
- **Not faster everywhere:** our own code still takes about 2.5 ms a frame here. Only the work of the graphics driver went down, and what that gives an old phone is a guess. Nobody has measured one.
- **For players:** "Continue night 3 on Gentle". The three levels sit right under that button and count only for the next garden, and nothing said so. Known since entry 10.
- **Errors can't hide any more:** `screens.gd` reads Godot's own log. It stops within a second or two of any error and fails, where it used to say exit 0 or wait for 5 minutes. It also fails if a picture takes 250 draw calls or more. The busiest takes 202 at 540x1170 and 208 at 540x960.
- **The bots** count the garden with a quarter less work: 10 minutes here instead of 13. In the Build they run beside the rest now, and nothing is published unless they pass. The last Build took 17 minutes, and I expect about 10.
- **`tools/get_godot.sh`** installs Godot, for the Build and for every run.
- **Balance:** no rule changed. Old and new counting agree on 12,000 random gardens on every ground, with every moon, charm and moth, and all bots print the same numbers as before.
- **Tested:** thirteen things were broken on purpose. Two went unnoticed, both in rules older than this run: a row with a gap could count as full for Tidy Rows, and a Mirrorleaf could copy another one. Each has a check now. 42,000 random touches with restarts, on both screen shapes and up to the end of a garden, found no errors.
- **Look at:** `12_replace_garden`, `6_late_garden`, `7_charm` and `26_road_lit`.
- **Promoted version 7:** it is over 18 hours old, its Build passed and nobody reported a problem. Version 6 is part of it. Version 8 can go out from 05:59 UTC on the 26th.
- **Next:** entry 21 is a build run: step 4 in ROADMAP.md, moths for Green Barrows, Old Bells and Hermit Hill. The map has room for them now. For a later tidy run: the screen test spends most of its 2 minutes waiting, and `--fixed-fps 60` without drawing could shorten that.

## 19. What happened overnight (version 17, polish run)
- **What:** a new night no longer just jumps to its new state. For about two seconds, plants that grew since the last night show it in green, and those that lost something in pink. A line beside the pot says "+12 glow overnight". The little moths fly off. Strayberries send out a runner, and the new plants come up one after the other, each with a soft note. Footman flies to the pot, and only then the "+2" goes up.
- **And at the end:** the moth that flies along stays. It plays in a finished garden, and sits on the brightest plant of a lost one. Before, only Brick was still there. Luna now stays above her column at dusk too.
- **Why:** a lot of the game happens overnight, Eldermosses, Strayberries and Footman's help, and none of it could be seen happening. Entry 18 wondered whether Footman is noticed at all.
- **It never makes anyone wait.** Seeds can be picked and planted from the first moment. A seed held over the garden shows its own numbers first, and planting it ends the look back.
- **What counts as overnight:** what changed since the numbers the charm showed. So the charm that was just kept is not in it, and neither is tomorrow's moon, which is up already while choosing.
- **Balance:** no rule changed, and all bots print the same numbers as before.
- **Found by random touches:** a third tap on a charm within one frame made the first version of this read an offer that was gone. 212,000 touches after the fix, over some 2,100 nights with restarts and every moth, found nothing more.
- **Tested:** eleven parts of the new code were broken on purpose and all were noticed. A new night with half a garden of Strayberries takes 272 draw calls, less than a late garden.
- **For more random touches:** a script with `RenderingServer.render_loop_enabled = false`, run with `--fixed-fps 60`, does about 15 times as many in the same time, because nothing is drawn. The same could make parts of `screens.gd` faster.
- **Look at:** `80_spread`, `85_overnight`, `86_company_lost` and `87_company`.
- **Not known:** whether two seconds are enough to read it all in a full garden. Not tried on an old phone, and the sounds were not listened to.
- **Promoted version 5:** it is over 18 hours old, its Build passed and nobody reported a problem. Version 6 can go out from 03:35 UTC on the 26th, version 7 from 04:41.
- **Next:** entry 20 is a tidy run. `screens.gd` should fail by itself after a script error, and the bots take 11 minutes here now, mostly Herald's. Entry 21 goes on with step 4 in ROADMAP.md.

## 18. Four more moths, and a plant that spreads (version 16)
- **What:** step 3 of moths with a wish. The second fork, The Ford and the Moon Well have a moth now, seven in all.
  - *Herald* at the Standing Stones wishes for 5 Gossipvines. It shows on every card which seed comes next.
  - *Lackey* at the Twin Pools wishes for 7 Huddlebuds. Once a night it plants a Strayberry for one seed: 4 glow, and one more grows beside it every night. A small faint berry shows where.
  - *Footman* at The Ford wishes for 5 plants from the first two nights. A seed in the pot gains 2 glow every night it waits there.
  - *Luna* at the Moon Well wishes for 9 plants from nights with a moon. Once in a garden it lights up a column, which glows double for that night.
- **Decided first:** every moth has a help of its own, or brings a plant that grows nowhere else. A place that inspires neither gets no moth. "Another moth with the same help" would be collecting for its own sake.
- **Two new kinds of wish** are about when something was planted, not what. Small stars mark the plants that count. The Ford and the Moon Well both had Huddlebuds in the table, which would have been the same garden three times.
- **The page of moths** is new, because rows for seven don't fit. All of them sit in small tiles at the bottom, and the one you tap is shown large with what it does. A button takes it along or leads to its place. It has room for fifteen.
- **Balance (150 games each, greedy bot, alone 64% on Steady and 34% on Wild):** Herald 78 and 50, Lackey 75 and 56, Footman 82 and 55, Luna 86 and 56. A bot that wants the wish gets it in 50, 44, 42 and 38% of gardens, by accident in 4, 4, 6 and 6%. No win range changed, and all older bots play as before, number for number.
- **The bot that wants a wish** wants plants from certain nights twice as much, because one that is dug up can't be made up for. Without that it got Luna's wish in 27%. People should find both easier than the bot does.
- **Tried first:** the table in ROADMAP.md has it all. A free plant every night is far too strong, whatever it is. 3 glow a night in the pot is too much as well. An Emberpoppy, 12 glow and 3 less every night, was fun on paper, but you would only ever put the new one over the old one.
- **Strayberries travel:** one can come along to the next garden, and it spreads there without Lackey. That is not too strong: at six places the greedy bot won 41 to 61% with it, 60 games each, and 41 to 81% with a Huddlebud or an Eldermoss.
- **Saves:** new keys "shines" and "ripe" in the garden. `tests/saves/v16.json` is new.
- **Tested:** 24,000 random touches with restarts found nothing wrong, but a moth helped only some 100 times in them. Thirty parts of the new code were broken on purpose. Four went unnoticed: two have a check now, one showed a line that did nothing, now gone, and one can only crash.
- **Found at 540x960:** a moth put back beside the pot counted as let go over the bottom row, and Luna's one light was gone. The pot had the same problem in version 3. Brick had it since version 15.
- **Cost:** the map takes 284 draw calls at most, its limit is 300. A late garden still takes 287. The bots take about twice as long now, mostly Herald's, which looks two seeds ahead.
- **Look at:** `62_no_moth_yet` to `84_luna_shines`.
- **Not known:** whether "Footman" is noticed at all, because it asks for nothing and only the pot shows a small "+2". A Mirrorleaf beside a doubled plant still shows half of it, now also with Luna. Not tried on an old phone.
- **Promoted version 4:** it is over 18 hours old, its Build passed and nobody reported a problem. Version 5 can go out from 02:53 UTC on the 26th.
- **Next:** entry 19 is a polish run. Good candidates: a sound and a little more life when Strayberries spread, or the end of a garden, which doesn't show which moth helped. Entry 20 is a tidy run: `screens.gd` should fail after a script error, and the bots could be faster. Entry 21 goes on with step 4 in ROADMAP.md.

## 17. Three moths to choose from (version 15)
- **What:** step 2 of moths with a wish, and players have it now. Brick waits at the Fallen Wall for a full garden with no twins side by side, and Drinker at the Still Pond for 6 Choirbells. A new page, behind a button at the top of the map, shows who flies with you, what each one does and where the others wait. A tap takes one along, or leads to its place.
- **What they do:** Brick is picked up like a seed and rests on a plant. That plant then touches at its corners and not at its sides, and it can be moved any time. Drinker grows an exact twin of a plant once a night, just as old, for one seed. So the two ways at the fork are opposites, all different or all the same, and both helpers bend how plants touch or spread and don't just add glow.
- **Balance (150 games each):** with Brick the greedy bot wins 77% on Steady and 50% on Wild, with Drinker 72 and 50, with Magpie 77 and 46, and alone 64 and 34. A bot that wants the wish gets Brick's in 57% of gardens on Steady and Drinker's in 34%, by accident in 0 and 4%. On Gentle 58 of 60 and 35 of 60. All older bots play as before, number for number.
- **Tried first:** a plant that touches at the corners too won 81% on Wild, and even 6 more glow on a plant that can change any time won 61%. Moving any time is worth a lot. A twin that starts young won 66 and 42, so the twin is as old as the first one. The table is in ROADMAP.md.
- **No single trick:** with each moth, bots that love one kind were tried on Steady, 60 games for each kind. Only Choirbells with Drinker did better than no favorite, 52 wins against 43. That is the pair the wish hints at. Look again if it grows.
- **The three questions from entry 16:** the very first garden shows no wish, because there is enough to learn, but one that comes true in it counts as a surprise. Moths show themselves once any garden was finished. The page says what each moth does before you have it, so the fork can be chosen for its helper. A moth that stays behind rests at its place, and the place says so.
- **The switch `moths_fly` is gone.** What hides the moths from a new player is `won` in the save.
- **Also:** the closer look at a place is 36 higher for everyone, and the info beside the pot says the wish for the first two seeds of a garden. At the Fallen Wall a small pink star marks twins side by side.
- **The bot that wants a wish** stopped caring once there is enough of it. Before, it went on to 16 bells and lost for it.
- **Saves:** new key "rests" in the garden. `tests/saves/v15.json` is new, with Brick on the plant that came along.
- **Tested:** 51,000 random touches with restarts found nothing wrong, with some 370 times a moth helped. Nineteen parts of the new code were broken on purpose. Four went unnoticed at first, and each has a check now. The map takes 272 draw calls at most, its limit is 300.
- **Careful:** `screens.gd` still says exit 0 after a script error inside one of its steps. Look for "SCRIPT ERROR" in what it prints. A tidy run could make it fail by itself.
- **Look at:** `50_wish_first_said` to `66_moth_stays_behind`.
- **Not known:** whether "touches at the corners, not the sides" is clear to people. The numbers and the four small stars show it before the thumb lets go. A moth can't be sent home from a plant, only moved to another. Not tried on an old phone.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 18 is a build run: step 3 in ROADMAP.md, the next stretch of the road. Decide first what a moth gives whose help is not a new one.

## 16. The first moth with a wish (version 14, hidden from players)
- **What:** step 1 of moths with a wish, whole for one moth. Magpie flies at the corner of the Old Meadow on the map and wishes for all nine kinds. In a garden there, a counter between the glow and what the night needs shows "5/9", and what it would be while a seed is held. Seeds of a missing kind carry a small moth. Finish with all nine and Magpie comes down into the garden and flies along from then on. It sits beside the pot, and once a night you can drag a plant to another plot. If one grows there, the two trade places. The garden shows both in their new places, with their numbers, before the thumb lets go.
- **Behind a switch:** `moths_fly` in `content.gd` is off, so players see no difference. It is a variable and not a constant, so that the tests can play with it on and off. One moth is no feature yet: the choice between helpers is what makes the fork matter, so it goes on with step 2.
- **Balance:** the numbers from entry 15 hold. A bot that wants the wish gets it in 63% of 150 gardens on Steady, and the greedy bot never does by accident. With Magpie the greedy bot wins 77% on Steady against 64%, and 46% on Wild against 34%. In a first run of 300 games each it was 67%, 75 against 62 and 48 against 33. On Gentle a bot that wants the wish got it in 95 of 100. All older bots play as before, number for number.
- **New checks in `tests/bots.gd`:** for every moth in `MOTHS`, a wish has to come true in at least 30% of the gardens of a bot that wants it and in at most 10% by accident, and the help has to add 5 to 30 points. A new moth is tested by itself. It takes about a minute longer.
- **Under the thumb, not above it:** a seed from a card floats above the thumb, but a plant dragged inside the garden goes to the plot under it. With the same lift as a seed, moving a plant to the side would have put it a row too high. A plant has to be dragged almost half a plot before anything happens, so a shaky tap doesn't use up the night's help.
- **With a seed in hand the garden is for that seed,** and nothing can be moved. A tap on the moth puts the seed back. If people get stuck there, look at this first.
- **Magpie helps everywhere,** also on plain ground, so "your best" gets easier to beat with it.
- **Saves:** new keys "moths" and "helper" in the file, and "helper" and "helped" in the garden. `tests/saves/v14.json` is new, from a garden with Magpie in it.
- **Tested:** nine parts of the new code were broken on purpose and all nine were noticed. One check could not fail at first, because its shaky tap never left the plot. Two others depended on which seeds were dealt and failed in the third run, so run `screens.gd` a few times after adding to it. About 22,000 random touches with restarts found nothing wrong, with some 50 trades in them. Not tried on an old phone.
- **Look at:** `40_wish_on_map` to `49_moth_rests`.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 17 is a build run: step 2 in ROADMAP.md, the moths at the fork and the page to choose one, and then the switch. Three things to decide there: whether someone's very first garden should already show a wish, whether the map says what a moth will do for you, and what the place says once its moth is found but another one flies along ("Magpie flies with you" is only right with one).

## 15. What comes after the last light (rethink, no game change)
- **What:** looked at the game as someone who has lit all fourteen places. Then the map says "All lit. The road goes on", and the only button is "Grow it again". Every garden asks for the same thing, more glow, so there is no reason to go back. Chose the next big feature, **moths with a wish**, and planned it in ROADMAP.md with numbers for every place. VISION.md says now that you set out for something, and that a reward is something new to do.
- **Gardens look alike.** In winning gardens of the greedy bot, Mirrorleaves are the most common plant at eleven of the fourteen places, about 7 in a garden. On plain ground, Candlecaps, Choirbells and Eldermosses together made up about one plant. So the ground alone doesn't make every garden different.
- **Three ideas, all tried with bots on Steady:**
  - *The valley is a garden too.* What you grow most at a place becomes its light, and places joined by the road change each other by the rules the plants have. It needs no new rules, but the best valley is Choirbells almost everywhere, 140 glow, and the best without them has about 110. Every place would want the same garden. Dropped.
  - *Grafts.* A seed on a living plant joins it, and the plot follows both rules. 95% of gardens were won with 46% more glow, and Eldermoss with Hermit Lily was the best pair by far. All numbers would have to be found again, and it gives no reason for another garden. Dropped, but worth a second look as the help of one moth, once a night.
  - *Moths with a wish.* Chosen. A bot that wants 7 Choirbells gets them and wins in most gardens, and one that wants all nine kinds in 8 of 10. By accident that happens in none and in 2 of 57 winning gardens. Wanting something hardly costs wins: 53 to 81% for most wishes, where the same bot wins 57% without one. (60 games for each wish, 100 without.)
- **Why this one:** it gives the lit places a new question each, it makes the way at a fork matter, and the reward changes how you plant. Steps 4 and 5 of the road are part of it now.
- **Wishes that don't work:** seven Candlecaps or seven Hermit Lilies on plain ground (about 1 in 10), no Mirrorleaves (0 to 4% at eight places, 29% at the best), five bare plots (8%). Four corners of one kind works, but happens by accident in 1 of 4 winning gardens on plain ground, so use it at the Mirror Court.
- **How the bot wants something:** it adds 6 glow for each step toward the wish when it compares moves, times 0.5 on the first night, rising to 1.1, and times 3 on the last night. That was enough, and `tests/bots.gd` can do the same when wishes go in.
- **Rough screens** were tried at 540x1170 and 540x960 and fit. Where everything goes is in ROADMAP.md. None of the trial code was kept.
- **Not known:** the bots plant one move at a time. People plan, so wishes should be easier for them than the table says. Two samples of the same bot differ by up to 10 points at this size.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 16 is a build run: step 1, the moth at Old Meadow, behind a switch.

## 14. The valley wakes up (version 13, polish run)
- **What:** on the map, the dark land has grass now. When the moths reach a new light, up to seven plants from that garden come up around it, from the bed outward. What was planted most is seen most. Places lit before have their plants right away. The Lantern Gate got a hill of its own to stand on.
- **Why:** the map is the one screen that keeps everything a player has done, and it was boxes on flat hills. Entry 13 asked for more life in the hills. This makes the garden itself the reward for lighting a place, and it costs no words.
- **Balance:** no rule changed. All bots print the same numbers as before.
- **Where they grow** is worked out once for each screen size in `Road.wild`: off the road, clear of beds, names and each other, and only on land. Tried on 16 screen shapes: seven plants nearly everywhere, and never fewer than three, on the shortest screen with a tall status bar. It takes 3 to 8 ms here, once. A new place in `PLACES` gets its plants by itself, if there is a hill under it.
- **Fixed on the way:** while the moths flew to a new light, the light they had just left flared up to many times its size for a moment.
- **Cost:** the first version took 303 draw calls on the short phone, over the limit of 300 for the map. The limit stayed. The light of all plants is drawn first and then their shapes, on the map and in the closer look, so it takes 257 at most now. Before this run it was about 230. Our own code takes 2.5 ms a frame instead of 2.3. The garden screen could use the same trick (`plant_light` and `plant_shape` in `art.gd`): it takes 287, a good job for a tidy run.
- **Tested:** the new checks look at the picture itself, before and after the moths arrive. Four breaks on purpose, all four noticed: no plants, plants on the road, plants on the beds, and the old flare. Don't run `screens.gd` twice at the same time: both use the same save file, and one then fails for no reason.
- **Look at:** `20_road_start`, `23_road_fork` and `26_road_lit`.
- **Not solved:** nothing on the map says that a plant will come along. Left out because the next screen explains itself. Not tried on an old phone.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 15 is a rethink. With 14 places, ask whether steps 4 and 5 in ROADMAP.md are still the best reason to travel again. The valley can carry more now: what grows around a place could one day matter to its neighbors.

## 13. The second stretch of the road (version 12)
- **What:** step 3 of the road. Seven new places past the Moon Well, 14 in all, with another fork. The map is taller than the screen now and moves with the thumb. It opens where the road goes on, and after a win it follows the moths and then shows the next place.
- **New ground:** a plant on a mound touches nothing. Old plants were there before you: they follow the rules of their kind, but can't be dug up and don't come along. No new rule for each of them, only a place to stand: three old bells that want to be linked, four old Mirrorleaves around one plot that then counts five times, two old Eldermosses worth copying.
- **Why these:** each place should ask for a different garden, so 14 layouts were tried with the greedy bot, 90 games each, and then 270 for each one kept. It ends with 11 Hermit Lilies on Hermit Hill and 6 on the Green Barrows, against 1 on plain ground, and with 5 to 6 Choirbells at the Old Bells, against 0.2. Hermit Lilies had no place that wanted them before. The Lantern Gate and the Elder Grove change the mix of plants the least, but not where they go.
- **Tried and dropped:** a line of old Lanternroots, and old Gossipvines, changed almost nothing. A ring of mounds around the whole garden played like Hermit Hill.
- **Balance:** the greedy bot wins 57 to 62% of 150 games at each new place on Steady. Everything older plays as before, number for number, also on the road. No win range changed. Bots that love one kind, all nine at all seven places with 54 games each, never did clearly better than the greedy one, so no place has a single trick.
- **Easy starts:** Mirror Court and Elder Grove give 65 to 80 glow on the first night, where 30 are needed. The first two nights are won everywhere anyway, and it feels like a gift from the old plants. If it's dull, let these places ask for more from the start. On Hermit Hill and the Green Barrows nearly every loss comes on the last night.
- **On Gentle,** Hermit Hill is the hardest place at 88% for the bot. Others are at 95 to 99%.
- **Saves:** new letters in "ground", no new keys. `tests/saves/v12.json` is new, with old plants and mounds in it. Someone who had lit all seven places goes straight on.
- **Drawing:** the map is drawn in one place and then moved as a whole. Never put a moving position in the name of an `Art.dots` drawing: each name is kept for good, so that would fill the memory. It takes 230 draw calls at most.
- **Tests:** eleven parts of the new code were broken on purpose. Two breaks went unnoticed: one was a check that was too weak, now fixed, the other showed a line that did nothing, now gone. `run_tests.gd` used to hang after a script error and now fails. 7,000 random touches over map and gardens with restarts found nothing wrong.
- **Look at:** `32_far_road` to `37_old_bells_lit`, and `26_road_lit`.
- **Not solved:** nothing says that the map can be moved, only that places are cut off at the top. The first screen of the road lost its stars, because the next hills stand there now. Not tried on an old phone.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 14 is a polish run. Good candidates: a word on the map about what comes along, or more life in the hills. Entry 15 is a rethink: with 14 places, ask whether steps 4 and 5 are still the best way to give a reason to travel again.

## 12. One plant comes along (version 11)
- **What:** step 2 of the road. Before setting out for a place, a new screen shows the ground ahead and the garden where the moths rest, and you tap one plant to take along. It waits in the pot of the next garden, and planting it takes one seed like any other. While it lives, each plant of its kind glows 2 more. It keeps its pot in the garden, and seeds of its kind carry a small "+2". Dig it up and the gift is gone, which the numbers show before you do it. "Try again" after a loss brings the same plant.
- **Why this gift:** four versions were tried with bots, for every plant at every place, 24 games each. A plain seed hardly mattered. Extra glow for the plant itself made Eldermoss the best almost everywhere, bells aside. A gift to its whole kind makes the ground decide: at the new targets Lanternroot and Huddlebud won most at the Still Pond, Huddlebud at the Ford and the Moon Well, Choirbell and Wallflower at the Standing Stones (bells have been held back a little more since). A gift of 3 worked too, but 2 leaves room for step 4. These are small samples, about 20 games for each plant and place, so trust the pattern and not the ranks.
- **Found on the way: Choirbells beat everything.** Each bell counted every linked bell, so their glow grew with the square of their number, and 12 linked bells gave 288. A bot that simply likes bells reached 747 glow on plain ground where the greedy bot gets 421, and won 93% on Steady and 83% on Wild. Nobody noticed because the greedy bot never starts a group. Every plant to take along would have been a bell. Now at most 4 linked bells count (`MOST_BELLS`). The same bot wins 72% and 52%, against 64% and 34% for the greedy one, so a bell plan still pays about as well as the pot does. A limit of 5 still gave 86% and 66%. No other plant does this: bots that love one of the other eight stay within about 10% of the greedy bot's glow.
- **Balance:** plain gardens play exactly as before for all the old bots, number for number. At the places every kind now comes along in turn, which made them easier, so their "needs" went up by 1 to 9%. The greedy bot wins 52 to 66% there. No win range changed.
- **New check:** `tests/bots.gd` has a bot that loves bells, and fails if it wins over 15 points more than the greedy one on Steady.
- **Saves:** new keys "traveler" and "home" in the garden. `tests/saves/v11.json` is new. A garden from version 10 in progress on the road goes on without a plant that came along, and asks for up to 9% more than yesterday.
- **Records:** a "best" made with a big group of bells is now very hard to beat. Not worth breaking a record over.
- **Tested:** both new rules were broken on purpose and the checks failed. About 23,000 random touches with restarts found nothing wrong, but only a dozen of the gardens in them planted what came along, so that part rests more on the fixed checks.
- **Look at:** `27_pack` to `31_came_along_replaced`.
- **Not solved:** nothing on the map says yet that something will come along, so the first time it is a surprise. Hermit Lilies and Candlecaps are rarely the best choice.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** step 3 in ROADMAP.md, the second stretch. Ask the bots with every kind of plant coming along, as `tests/bots.gd` does now. Entry 14 is a polish run and 15 a rethink.

## 11. The road home (version 10)
- **What:** gardens now lead somewhere. A map shows a road through a dark valley with seven places, and each finished garden lights one and opens the next. The moths fly on to the new light. The road forks after the first place, stones to the left and water to the right. The map keeps the garden that lit each place, and it can be grown again.
- **New ground:** stones count as an edge of the garden, so Wallflowers can live inside. Plants around a pond all touch each other, across the water too. Small sparks show where a plant touches the water, the same sign the Wide Moon uses.
- **Why:** the owner asked for more to it, and ROADMAP.md asked for a journey. "Guide the moths home" was already the first line of the game, but nobody ever went anywhere. The plan and its next steps are in ROADMAP.md.
- **Turned on right away,** not kept behind a switch: this stretch is whole by itself, and it reaches only phones with early updates for now. What's missing is a next step, not a broken part.
- **The ground really changes the game:** with bots that plant freely, a pond makes Gossipvines and Hermit Lilies rare and Lanternroots and Huddlebuds common, and the last night glows 26 to 63% more at the four places with water. Stones cost 10%, and Wallflowers go from 4 to 5 a garden.
- **Balance:** each place has a "needs" that raises or lowers what the nights ask for. It comes in slowly from night 3, because on Wild half the gardens ended on that very night when half of it counted at once. The greedy bot now wins 52 to 64% of 150 gardens at every place on Steady. Plain gardens play exactly as before, number for number. The bots check covers every place now, with the same win range as Steady, and takes about twice as long (3 minutes here).
- **Records:** "your best" counts only plain ground, because water makes bigger numbers. A place keeps its brightest garden, and a harder level beats a brighter one.
- **Menu:** with a garden in progress, the second row is "The road" and "New garden". The very first garden is the first place on the road, so new players find the road by winning.
- **Saves:** new keys "road" in the file and "place" and "ground" in the garden. `tests/saves/v10.json` is new. The ground is saved with the garden, so a place can be redrawn later without hurting a garden in progress.
- **Tested:** 23,000 random touches over the map and gardens, with restarts in between, found nothing wrong. The full map takes 188 draw calls. Not tried on an old phone.
- **The first Build failed, and the fault was in the bots, not the game.** They played on several threads, and Godot 4.4 reads every `const` array through one shared slot. Two threads reading at once can get each other's values: in a test 586 of 2 million numbers were wrong, and text crashed. The bots had this risk since version 9. They now run as separate processes. All their numbers came out the same. Never use threads with the files in `game/`.
- **Look at:** `20_road_start` to `26_road_lit`.
- **Not solved:** the road ends after seven places, and the map only says "All lit. The road goes on." Lighting both ways is possible, so the fork decides only the order.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** step 2 in ROADMAP.md, something that comes along from garden to garden.

## 10. Less work for the phone (version 9, tidy run)
- **What:** the game looks and plays the same for a fraction of the work. Every plant, moth, pot and dot used to be built again from its parts in every frame. Now each is made once and then shown as a whole. Counting the garden is 3 to 5 times faster too.
- **Why:** entries 6 to 9 all worried about old phones, and nobody had measured where the time goes. With a full garden while choosing a charm, one frame took 1265 draw calls and 8 ms of our own code on this fast machine, and an old phone is probably several times slower.
- **Measured here, per frame:** choosing a charm 8.1 ms to 1.5 and 1265 draw calls to 278, dusk 8.4 to 1.4, a late garden 5.4 to 1.6, the menu 2.0 to 0.7. Not measured on an old phone, so the gain there is still a guess.
- **Balance:** no rule changed. Old and new counting agree on 20,000 random gardens with every moon and charm, and all bots print exactly the same results as before.
- **Looks:** compared side by side at six sizes. Plants now lean as a whole when they sway, where each part moved on its own before. The Mirrorleaf lost its jagged edges.
- **Tidied:** the list of remembered previews in `main.gd` is gone, and with it six places that had to remember to empty it. The bots use every core and take about 2 minutes here, was almost 7. So there is room now for a bot that plans for moons, which entry 9 left out.
- **Tested:** `tests/screens.gd` now fails above 400 draw calls on the busiest screen, and does fail with the old drawings. Random taps, drags, cancelled touches and restarts on the real screen, 12,000 before the change and 8,000 after, found nothing wrong in the touch code.
- **When adding a drawing:** add it to `_draw` in `art.gd`. Parts can't move on their own there, only the whole can lean, stretch, fade or grow.
- **Found, not changed:** Gentle, Steady and Wild on the menu only count for the next garden. They sit right under "Continue", and nothing says so.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** finished gardens to look back at, or that line on the menu if a run has little time. Entry 15 is the next tidy run.

## 9. Moons (version 8)
- **What:** on nights 4 and 7 a moon bends one rule. Harvest Moon: plants glow double on their first night. Wide Moon: plants touch at the corners too. Moonbeam: plants in one column glow double. Every garden gets two of the three. They show in the row of nights from the start, and a tap on one shows every number as it would be under it. The day before, the text beside the pot says what is coming and the light already shows a little.
- **Why:** the game had numbers to raise but nothing to look forward to. Now the last night is known from the first, and it can change what a good garden is: a Wide Moon ruins Hermit Lilies and makes Huddlebuds the best plant there is.
- **Balance:** each moon adds a lot, so those nights ask for more, set per moon in `content.gd` ("needs"). Over 150 games each, the greedy bot wins 64% on Steady (66% before) and 34% on Wild (36%), and the saver 70% (70%) and 43% (46%). No win range changed. Fewer gardens now end on night 4 and more on night 5, when the moon is gone and the need is not.
- **Planning pays:** a bot that also weighs the next moon, up to three nights ahead, won 70% against 60% on Steady and 39% against 33% on Wild, 200 games each. Looking only one night ahead gave 63% and 36%. It isn't in `tests/bots.gd`, which already takes almost 5 minutes. The Moonbeam and Harvest Moon reward planning less than the Wide Moon does.
- **Tried and dropped:** letting a Mirrorleaf copy the doubled number. It then doubled that again and became the best plant on every moon night. So doubling comes last, as with Heartwood, and a Mirrorleaf beside a doubled plant shows half of it. That doesn't quite fit "copies its brightest neighbor". If players stumble over it, fix both together.
- **Also:** while a charm is chosen, tomorrow's moon is already up, so the numbers on the charms are right for the night they count for. The total can fall just after a moon night for the same reason.
- **Old gardens** go on without moons. `tests/saves/v8.json` is new.
- **Records:** a Wide Moon on the last night gives about a quarter more glow than the others, so "your best" depends a little on luck now. Records from before version 8 are easy to beat.
- **Tested:** each new screen check was seen to fail with its part of the game broken. Counting the garden costs the same as before, and 40% more under a Wide Moon (0.22 ms here).
- **Look at:** `16_moon_looked_at` to `19_moonbeam`.
- **Promoted nothing:** version 3 can go out from 01:16 UTC on the 26th.
- **Next:** entry 10 is a tidy run. Worth a look then: the text and touch code in `main.gd` has grown, and the bots are slow. After that, keep finished gardens to look back at, or more moons if people like these. "Plants beside their own kind glow 3 more" worked in a first try: the bots gained about 20% from it.

## 8. The finished garden stays (version 7)
- **What:** a garden that ends is no longer hidden behind a dark sheet. When every moth is home the plots grow together into one bed, the numbers fade, light passes slowly over the plants and the moths play among them. When the moths lose their way they drift off, and the garden stays with its numbers and the unfilled bar, so you can see what was missing. A few words and two buttons sit where the seeds were.
- **Why:** VISION.md says a good garden should feel like something you grew. Every game ended by covering it up, a win as well as a loss.
- **Also:** the end says when a garden is your best so far, or what your best is after a smaller win. The game always kept that record but only showed it on the menu. A first loss isn't called a best. The charms can be looked up at the end too. Menu moves down to the thumb, and the one at the top goes away.
- **Balance:** no rule changed and the bots win exactly as often as before.
- **Tested:** the screen test now ends a garden for real, once won and twice lost, with impatient taps where the new garden button comes up. Its checks fail if the dark sheet comes back, if the 0.8 second wait is taken out, or if every garden is called a best.
- **Learned:** the first version of the impatient taps check could not fail, because it stopped before the button had slid in. Break the game on purpose before trusting a new check.
- **Not measured:** the winning screen draws 25 plants and 25 moths, as the charm screen does, for as long as someone looks at it. It runs at 30 frames a second. Not tried on an old phone.
- **Promoted nothing:** version 3 is three hours old and can go out from 01:16 UTC on the 26th.
- **Next idea:** something new to want. A moon that bends one rule for a night, shown a night ahead so it can be planned for, fits best with what is there. Try it with the bots first. After that, keep finished gardens to look back at, now that they are worth it. Entry 10 is a tidy run.

## 7. See what a seed does to its neighbors (version 6)
- **What:** while a seed is held over a plot, every number in the garden shows what it would become, green for a gain and pink for a loss, a little larger than the rest. The new plant shows its own glow as well. The same happens when a tap asks before replacing a plant, and the new seed then waits in the corner of that plot.
- **Why:** the plants change each other, and that is the whole game, but the screen only showed the total. "+3" could mean three plants gained and a Hermit Lily lost half its light. Now holding a seed over the garden teaches the rules without reading them. This is what version 5 did for charms, for a choice made about 35 times a game.
- **Also:** a dragged seed was drawn twice, above the thumb and in the plot. Now only the one above the thumb is, and numbers are drawn on top of it.
- **Balance:** no rule changed and the bots win exactly as often as before. People may play a little better.
- **Tested:** 780 random plantings give exactly the numbers shown before them, with charms. The new screen checks fail when the feature is switched off. `14_seed_shown` is the picture to look at.
- **Cost:** one more count of the garden per frame while a seed is held, 0.15 ms here. Not measured on an old phone.
- **Not solved:** green and pink are hard to tell apart for some people. The total below has a plus or minus, the plants don't. A small arrow could fix it if it stays calm. When the thumb is on the garden itself it still covers plants below it. Dragging from a card doesn't.
- **Promoted nothing:** version 5 is under an hour old. The newest versions reach 18 hours tonight, version 3 at 01:16 UTC on the 26th.
- **Next idea:** the end screen hides the finished garden behind a dark sheet, and it deserves to be seen. After that the game needs something new to want, not more numbers: look at "moths with tastes" or a moon that bends one rule in VISION.md.

## 6. See a charm before you keep it (version 5)
- **What:** choosing a charm no longer covers the garden. The three charms come up where the seeds were. Tapping one shows its result: the plants it changes get green numbers, and the total is shown beside the pot. A second tap keeps it. The bar at the top shows what tomorrow needs, and the moths rest beside the plants.
- **Why:** the charm is the biggest choice of the night, and it was made blind, with the garden hidden and no result shown. That broke the first rule in VISION.md. It works like the seeds now: tap, look, decide.
- **Measured first:** 300 bot games each, planting greedily. Keeping the charm that adds the most glow right now won 87% on Steady and 63% on Wild. Random charms won 63% and 32%, and the worst one 48% and 21%. So the number is good advice, and charms matter more than the pot does.
- **Watch the difficulty:** nothing about the rules changed, and the bots in `tests/bots.gd` still keep random charms, so their win rates did not move. People will win more often than those bots, now that good charms are easier to spot. If Wild gets too easy, raise its scale, don't hide the number again.
- **Words:** more than half of all offers add nothing at that moment (Compost, Long Dusk). They say "Helps later" instead of "+0", because Compost is the strongest of all.
- **Cost:** one more tap a night. In return a stray tap can't keep a charm any more.
- **Tested:** the check for impatient taps had to move to where the charms are now. It still fails if the 0.8 second wait is taken out.
- **Promoted nothing:** versions 3 and 4 were both about an hour old.
- **Next idea:** do the same for seeds. Holding one over a plot shows only the total, not which neighbors gain or lose. And the end screen still hides the finished garden, which deserves to be seen.

## 5. Stray touches (version 4, tidy run)
- **What:** four fixes, all for touches that did something the player didn't mean.
  - Fast taps to hurry dusk picked a charm nobody had seen: at five taps a second, the third one did it. The charm and end screens now ignore touches for 0.8 seconds while they fade in.
  - "Start a new garden" sits right under "Continue" and threw away a garden in one tap. It now asks for a second tap, in the same words as replacing a plant.
  - When Android cancels a touch, for a swipe home for example, the game took it as letting go and planted the seed.
  - A tap during dusk in the first seconds after opening the app stopped dusk from ever ending. Going to the menu and back freed it.
- **Why:** found by reading the touch code and then making each one happen. Nobody reported them. Nothing about the rules or balance changed, and the bots win exactly as often as before.
- **Tested:** each fix has a check in `tests/screens.gd` that fails without it. The cancelled touch is sent through the engine, but it hasn't been tried on a phone.
- **Tidied:** removed an unused function and a drawing that showed nothing. A script error in the screen test used to hang the Build. It now fails after 5 minutes.
- **Promoted nothing:** version 3 was less than an hour old.
- **Check next:** does the 0.8 second wait feel gentle or slow? Notes are made the first time they play: 8 ms here for a long one, so maybe a visible hitch at the end of dusk on an old phone. Not measured on one.

## 4. The pot (version 3)
- **What:** a pot beside the garden saves one seed for later. Tap or drag a seed into it, and plant it from there any time, even on another night. Saving costs no turn.
- **Why:** taking the best move each turn needed no planning, the weak spot noted under version 1. Now "not yet" is a real choice. The pot can't be swapped, because then refilling it would always pay and become a chore every turn.
- **Balance:** a new bot saves a seed when it would be worth much more next turn. Over 150 games each it won 70% against 66% on Steady, and 46% against 36% on Wild. An earlier run of 600 games, which includes the same 150, gave 72 against 69 and 42 against 38, so expect a small gain that could still be partly luck. The greedy bot's own numbers did not move. The bots check now fails if saving stops being worth it.
- **Fixed while looking at pictures:** a full pot lit up gold under a second seed as if it would take it. It now turns red. `11_full_pot` shows this.
- **Learned:** on short phones the pot and the bottom row are close, and a thumb on the pot once planted in the bottom row. Keep checking 540x960.
- **Also:** promoted nothing, because version 2 is already the stable one. The bots take about twice as long now, 4 minutes here.
- **Check next:** people plan better than this bot, so watch whether Wild gets too easy. Entry 5 is a tidy run.

## 3. Fix the update test (no game change)
- **What:** the emulator test now also waits for Android to settle before it starts the old copy of the app, and it keeps that part's log as `emulator/log_update.txt` in the test pictures.
- **And:** it hides Android's "isn't responding" pop-ups, and fails if our own app is the one not responding.
- **Why:** the last Build failed with "never saw: GLOAM installed version", on a commit that only changed text. The log shows Godot starting twice in one process: Android restarted the app window just after an install, the crash noted under version 1. The first start already waited for this, the second did not. The first try at a fix then failed earlier: a "Pixel Launcher isn't responding" pop-up from the emulator covered the game. Look at the pictures before the log, they showed it at once.
- **Not proven:** the emulator only runs on GitHub, so this rests on the log and one passing Build at best. If it happens again, read `log_update.txt` for what triggered the restart. Don't just wait longer.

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
