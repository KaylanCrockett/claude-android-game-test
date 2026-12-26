extends SceneTree
## Usage: godot --headless -s tests/run_tests.gd
const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
const Save := preload("res://game/save.gd")
const Road := preload("res://game/road.gd")
const Packs := preload("res://boot/packs.gd")
const Update := preload("res://game/update.gd")
var bad := 0

func check(got, want, what: String) -> void:
	var ok: bool = typeof(got) == typeof(want) and got == want
	print(("ok   " if ok else "FAIL ") + what + ("" if ok else ": got %s, wanted %s" % [got, want]))
	if not ok: bad += 1

## Letters are plants. "#" is a stone and "~" is water. Add mounds and old plants with bed().
func garden(rows: Array, charms := []) -> Object:
	var key := {"c": "candle", "h": "huddle", "e": "hermit", "w": "wall", "b": "choir", "l": "lantern", "g": "gossip", "m": "mirror", "o": "elder",
		"n": "shade", "x": "echo", "a": "arch", "r": "bean"}
	var r := Rules.new()
	r.start(1)
	r.charms = charms
	var all := "".join(rows.map(func(row): return row.rpad(5))).rpad(25)
	r._lay("".join(Array(all.split("")).map(func(c): return {"#": Rules.STONE, "~": Rules.POND}.get(c, Rules.SOIL))))
	for y in rows.size():
		for x in rows[y].length():
			if key.has(rows[y][x]): r.cells[y * 5 + x] = {"k": key[rows[y][x]], "age": 0, "bonus": 0}
	return r

## The same garden on other ground, with its old plants.
func bed(rows: Array, ground: Array, charms := []) -> Object:
	var r := garden(rows, charms)
	r._lay("".join(ground.map(func(row): return row.rpad(5, "."))).rpad(25, "."))
	for i in 25:
		if r.is_old(i): r.cells[i] = r.old_plant(i)
	return r

## What the menu tells after an update.
func _news() -> void:
	var now := FileAccess.get_file_as_string("res://game/version.txt").to_int()
	var d := Save.blank()
	d.won = 1
	var told := func(): return Road.news(d, now).map(func(n): return n.to)
	var all := C.NEWS.map(func(n): return n.version)
	var down := all.duplicate()
	down.sort()
	down.reverse()
	check([all, all[0] <= now], [down, true], "news come newest first, and never before their version")
	check(C.NEWS.all(func(n): return Road.news_name(n) != "" and n.text.length() < 95 and (n.to == "moths" or C.PLACES.has(n.to))), true, "each has a name, leads somewhere and is short")
	check([told.call(), Road.news(d, 25).size()], [["hollow", "home", "moths"], 2], "an older version knows nothing of later ones")
	check(C.NEWS.filter(Road.can_go.bind(d)).map(func(n): return n.to), ["moths"], "only the first places are open at the start")
	d.news = 25
	check(told.call(), ["hollow"], "what was read is not told again")
	d.news = 0
	d.road = {"ford": {}, "home": {}}
	d.moths = ["magpie"]
	check([told.call(), Road.can_go(C.NEWS[0], d)], [["hollow"], true], "and neither is what was done already")
	d.won = 0
	d.moths = []
	check(Road.can_go(C.NEWS[-1], d), false, "moths show themselves after the first finished garden")

## Weeds: what they take, where they spread, how they go, and what they leave.
func _weeds() -> void:
	var weed := {"k": C.WEED, "age": 0, "bonus": 0}
	var r := Rules.new()
	r.start(3, "steady", "hollow")
	check([r.ground, range(25).filter(r.is_weed), r.total(), r.phase], [Rules.PLAIN, [0, 4, 20, 24], 4 * C.WEED_GLOW, "plant"], "a garden can start with weeds")
	check([r.target(1), r.target(2), r.target(3), r.target(5)], [15, 36, int(round(98 * 1.03 * 0.775)), 228], "it asks for less in the first nights, and for more later")
	check([r.can_grow(0), r.plant(0, 0), r.can_grow(1), r.seeds_left], [false, false, true, C.SEEDS_PER_NIGHT], "a weed can't be dug up")
	check([r.runners(), r.sent_by(0), r.withering()], [[[0, 1], [4, 3], [20, 15], [24, 19]], C.WEED, []], "each spreads to one plot beside it")
	# Two that touch are one patch, and it stays as long as one of them has room.
	r = garden(["", " h", "", "   c"])
	r.cells[0] = weed.duplicate()
	r.cells[1] = weed.duplicate()
	check([r.weeds(), r.room_for([0, 1]), r.withering(), r.runners()], [[[0, 1]], [2, 5], [], [[0, 5], [1, 2]]], "a patch has the room of all its weeds")
	check([r.glows()[6], r.glows()[0]], [3, C.WEED_GLOW], "a weed is a neighbor")
	r.cells[5] = {"k": "lantern", "age": 0, "bonus": 0}
	check([r.glows()[0], r.withering(), r.runners()], [C.WEED_GLOW + 2, [], [[1, 2]]], "light falls on it too")
	r.cells[2] = {"k": "gossip", "age": 0, "bonus": 0}
	r.night = C.NIGHTS
	check(r.withering(), [], "on the last night there is no tomorrow to wither in")
	r.night = 1
	check([r.withering(), r.runners(), r.glows()[2]], [[0, 1], [], 3], "without a bare plot beside it the whole patch will wither, and until then it is a kind like any other")
	var before: Dictionary = r.to_dict()
	check([r.if_put("mirror", 7, false, r.withering), r.to_dict()], [[0, 1], before], "trying a seed changes nothing")
	r.phase = "charm"
	r.charm_offer = ["compost"]
	r.pick_charm(0)
	check([r.night, r.cells[0], r.cells[1], r.ground, r.weeds(), r.can_grow(0)], [2, null, null, "++" + ".".repeat(23), [], true], "overnight they are gone, and the soil there is rich")
	check([r.if_put("candle", 0, false, r.glows)[0], r.if_put("candle", 20, false, r.glows)[20], r.if_put("mirror", 0, false, r.glows)[0]], [4 + 2 + C.RICH_GLOW, 4, 1 + 2 + C.RICH_GLOW], "whatever grows there glows more")
	check([r.if_put("huddle", 1, false, r.glows)[1], r.glows()[0]], [1 + 2 * 2 + C.RICH_GLOW, 0], "it touches like other soil, and by itself gives nothing")
	check(bed(["cm"], ["+"]).glows().slice(0, 2), [4 + C.RICH_GLOW, 4 + C.RICH_GLOW], "a Mirrorleaf copies that as well")
	r.cells[0] = weed.duplicate()
	check([r.glows()[0], r.runners()], [C.WEED_GLOW + 2 + C.RICH_GLOW, [[0, 1]]], "a weed can come back there")
	var later := Rules.new()
	later.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	check([later.to_dict(), later.total(), later.runners()], [r.to_dict(), r.total(), r.runners()], "closing the game keeps weeds and soil")
	r.night = C.NIGHTS
	check(r.runners(), [], "after the last night nothing spreads")
	# Whatever isn't bare soil closes them in: stones, the edge, mounds, old plants. Water leads on to the other shore.
	r = bed(["", "", "  c"], ["..#..", "..^", "", ".B", "o"])
	r.cells[1] = weed.duplicate()
	r.cells[0] = {"k": "candle", "age": 0, "bonus": 0}
	r.cells[7] = weed.duplicate()
	r.cells[16] = r.old_plant(16)
	r.cells[15] = weed.duplicate()
	check([r.room_for([1]), r.room_for([7]), r.room_for([15])], [[6], [], [10, 21]], "it doesn't leave a mound or grow on one, and it crosses water")
	check([r.withering(), r.runners()], [[7], [[1, 6], [15, 10]]], "one on a mound is closed in by itself")
	r.phase = "charm"
	r.charm_offer = ["compost"]
	r.pick_charm(0)
	check([r.ground[7], r.cells[7], r.cells[6], r.cells[10]], [Rules.MOUND, null, weed, weed], "a mound stays a mound")
	# Strayberries want the same plots. The one that comes first gets it, and they close each other in.
	r = garden(["", " c"])
	r.cells[0] = {"k": "stray", "age": 0, "bonus": 0}
	r.cells[2] = weed.duplicate()
	check([r.runners(), r.sent_by(0), r.sent_by(2)], [[[0, 1], [2, 3]], "stray", C.WEED], "a Strayberry and a weed take a plot each")
	r.phase = "charm"
	r.charm_offer = ["compost"]
	r.pick_charm(0)
	check([r.cells[1].k, r.cells[3].k, r.cells[2].age, r.cells[3].age], ["stray", C.WEED, 1, 0], "and each grows its own kind")
	# Moths. Only one that rests can have to do with weeds.
	r = garden(["c", "cc"])
	r.cells[1] = weed.duplicate()
	for who in C.MOTHS:
		r.invite([who])
		var can: bool = range(25).any(func(i): return i != 1 and (r.can_carry(1, i) or r.can_carry(i, 1))) or (r.can_send(1) and r.help() != "shine")
		check(can, who == "brick", "no moth can do anything with a weed but rest on it: " + who)
	r.invite(["brick"])
	r.send(1)
	r.cells[2] = {"k": "candle", "age": 0, "bonus": 0}
	r.phase = "charm"
	r.charm_offer = ["compost"]
	check([r.withering(), r.pick_charm(0), r.rests], [[1], true, Rules.NOWHERE], "a moth on one that withers needs another plant")
	r = garden(["c"])
	r.cells[1] = weed.duplicate()
	r.ghosts = [[1, "candle", 5]]
	later.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	check([r.glows()[1], later.ghosts], [C.WEED_GLOW + 5, [[1, "candle", 5]]], "a ghost stays where a weed grew over it")
	# On the map.
	var kept := {"cells": [C.WEED, "candle", "", C.WEED]}
	check([Road.planted(kept), Road.behind({"meadow": {"cells": [C.WEED]}}), Road.grown("w"), Road.grown("B"), Road.grown("+")], [["candle"], {}, C.WEED, "choir", ""], "a weed never comes along")
	var lit := {}
	for p in ["meadow", "pond", "pools"]: lit[p] = {"n": lit.size()}
	check(Road.is_open("hollow", lit), false, "the Hollow is past the Ford")
	lit["ford"] = {"n": 3}
	check([Road.is_open("hollow", lit), Road.next(lit)], [true, "well"], "and one of two ways from there")
	lit["well"] = {"n": 4}
	check([Road.is_open("hollow", lit), Road.next(lit)], [true, "barrows"], "nobody has to go there")

## Plants from the road: what each one does, and how they take the place of others.
func _found() -> void:
	check([garden(["ncn"]).glows().slice(0, 3), garden(["nn"]).total()], [[13, 4 - 6, 13], 2 * (13 - 3)], "a Nightshade takes 3 from each neighbor, also from its own kind and also below 0")
	check([garden(["nm"]).glows()[1], garden(["nl"]).glows().slice(0, 2), bed(["nc"], [".^"]).total()], [13 - 3, [13 + 2, 1 - 3], 13 + 4], "that comes before a Mirrorleaf looks, and it needs to touch")
	check([garden(["ncn"], ["soft_dark"]).glows().slice(0, 3), garden(["n#c", "n"], ["soft_dark"]).total()], [[13, 4 - 4, 13], 2 * (13 - 2) + 4], "Soft Dark spares them 1 each")
	var r := garden(["x l", "", "", "", "   hc"])
	check([r.glows()[0], r.glows()[2], r.glows()[24]], [4, 1, 4], "an Echo glows like the plant across the middle")
	check([r.if_put("wall", 24, false, r.glows)[0], r.if_put("echo", 24, false, r.glows)[0], r.if_put("mirror", 24, false, r.glows).slice(23)], [7, 0, [3, 3]], "like none of its kind, and like no Mirrorleaf")
	check([garden(["", "", "  x"]).total(), garden(["x"]).total(), garden(["", "", "x   c"]).total()], [0, 0, 8], "in the middle or across from nothing it doesn't glow")
	check([garden(["xm", " c", "", "", "    w"]).glows().slice(0, 2), garden(["xl", "", "", "", "    w"]).glows()[0]], [[7, 4], 7 + 2], "no Mirrorleaf copies it, and light on it counts")
	check([garden(["x", "", "", "", "    c"], ["long_echo", "cornerstone"]).total(), bed(["x", "", "", "", "    c"], ["^"]).total()], [(4 + 4) * 2 + 3 + 4, 8], "charms add up on it, and it needs to touch nothing")
	check([garden(["xm"], ["long_echo"]).total(), garden(["x", "", "", "", "    x"], ["long_echo"]).total(), garden(["", "", "  x"], ["long_echo"]).total()], [3, 3 + 3, 3], "but even then nothing copies an Echo, not even itself")
	r = garden(["x", "", "", "", "    c"])
	r.moons = ["beam"]
	r.beam = 4
	r.ghosts = [[24, "candle", 5]]
	check([r.glows()[0], r.glows()[24]], [4, 8 + 5], "it copies neither moonlight nor ghosts")
	r.cells[24] = {"k": C.WEED, "age": 0, "bonus": 0}
	check(r.glows()[0], C.WEED_GLOW, "but it copies a weed as well")
	r.cells[24] = {"k": "candle", "age": 0, "bonus": 1, "with": {"k": "mirror", "age": 0, "bonus": 0}}
	check(r.glows()[0], 0, "and nothing where a Mirrorleaf has moved in")
	check([garden(["cac", "", " w", " a", " w"]).glows()[1], garden(["cac", "", " w", " a", " w"]).glows()[16], garden(["cae"]).glows()[1], garden(["ca"]).glows()[1]], [12, 12, 2, 2], "an Arch wants two of a kind left and right, or above and below")
	check([garden(["c c", " a", "c c"]).glows()[6], garden(["    c", "acc"]).glows()[5], garden(["  c", " a", "c"]).glows()[6], garden(["   ca", "c"]).glows()[4], garden(["", "", "", " c", " a"]).glows()[21]], [2, 2, 2, 2, 2], "not at its corners, and not around the edge")
	check([garden(["aaa"]).glows().slice(0, 3), bed(["cac"], [".^"]).glows()[1], garden(["c#c", " a"]).glows()[6]], [[2, 12, 2], 12, 2], "Arches are a kind too, and it needs to touch neither")
	check(garden(["cac", "ca"], ["keystone"]).glows().slice(0, 7), [4, 16, 4, 0, 0, 4, 2], "Keystone only counts between two")
	r = garden(["hac"])
	r.cells[0]["with"] = {"k": "candle", "age": 0, "bonus": 0}
	check([r.glows()[1], r.if_put("wall", 2, false, r.glows)[1]], [12, 2], "one of two that share a plot is enough")
	check([garden(["r"]).total(), garden(["rcwrh", "c"]).glows()[0], garden(["r#c c"]).glows()[0], bed(["r c"], ["^.."]).glows()[0]], [2, 2 * 5, 2 * 3, 2 * 2], "a Runner Bean counts its row and itself, wherever that is")
	r = garden(["rc"])
	r.cells[1]["with"] = {"k": "candle", "age": 0, "bonus": 0}
	check(r.glows()[0], 2 * 2, "and two that share a plot once")
	check([garden(["rcccc"], ["bean_poles"]).glows()[0], garden(["rccc"], ["bean_poles"]).glows()[0], garden(["r#c~c"], ["bean_poles"]).glows()[0]], [2 * 5 + 3, 2 * 4, 2 * 3 + 3], "Bean Poles need a full row, but not on stones or water")
	r = garden(["n", "c"])
	r.cells[6] = {"k": "shade", "age": 0, "bonus": 0}
	r.invite(["ghost"])
	r.send(5)
	check([r.ghosts, r.total()], [[[5, "candle", 0]], 26], "what is below 0 leaves nothing behind, and no debt")
	# Which nine are dealt.
	var nine: Array = C.PLANTS.keys().slice(0, 9)
	r.start(5)
	check([r.choices(), range(1, 8).map(func(n): return r.choices(n).size()), r.instead], [nine, [4, 7, 9, 9, 9, 9, 9], {}], "without anything from the road they are the nine of old")
	check(C.FOUND.keys().all(func(k): return C.PLANTS[k].night == C.NEVER) and C.FOUND.keys().all(func(k): return C.CHARM_NEEDS.values().has(k)), true, "what is found isn't dealt by itself, and brings a charm")
	r.start(5, "steady", "", "", [], {"candle": "shade", "mirror": "echo", "elder": "bean"})
	check([r.choices(1), r.choices(2), r.choices()], [["shade", "huddle", "hermit", "wall"], ["shade", "huddle", "hermit", "wall", "choir", "lantern", "bean"], ["shade", "huddle", "hermit", "wall", "choir", "lantern", "gossip", "echo", "bean"]], "each comes on the night of the one that stayed behind")
	r.start(5, "steady", "", "", [], {"candle": "shade", "wall": "shade", "stray": "arch", "elder": "choir", "choir": "murk", "bean": "echo", "nobody": "arch", "hermit": "nobody"})
	check([r.instead, r.choices().size()], [{"candle": "shade"}, 9], "a swap that isn't fair is left out")
	r.start(5)
	check(r.instead, {}, "and the next garden starts anew")
	r.start(5, "steady", "", "", [], {"choir": "echo", "mirror": "arch"})
	check([r._may_be_there("echo"), r._may_be_there("arch")], [true, false], "a charm can come the evening before its plant, but not sooner")
	# Whole gardens with others dealt: always three different ones out of the nine, never one that stayed behind,
	# every one of them sooner or later, and charms only about what can be there.
	var wrong := 0
	var dealt := {}
	var charms := {}
	var later := Rules.new()
	for seed_value in 60:
		var s := Rules.new()
		var swaps: Dictionary = [{"candle": "shade", "choir": "echo", "elder": "arch"}, {"huddle": "bean", "lantern": "arch"}, {"hermit": "echo", "wall": "bean", "mirror": "shade", "gossip": "arch"}][seed_value % 3]
		s.start(seed_value, "gentle", "", "", ["oldlady"], swaps)
		while s.phase != "won":
			if s.phase == "plant":
				wrong += int(s.offer.size() < 3 or s.offer.any(func(k): return s.offer.count(k) > 1 or not k in s.choices(s.night)))
				for k in s.offer: dealt[k] = true
				var kind: String = s.choices()[s.rng.randi_range(0, 8)]
				var plot := s.rng.randi_range(0, 24)
				var said: Array = s.if_sent(plot, s.glows, kind) if s.can_help() else s.glows_after(s.offer[0], plot)
				if not (s.can_help() and s.send(plot, kind)): s.plant(0, plot)
				wrong += int(said != s.glows())
				for k in swaps: wrong += int(s.brought(k) != "" or s.cells.any(func(c): return c != null and c.k == k))
				later.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
				wrong += int(later.to_dict() != s.to_dict() or later.choices() != s.choices())
			elif s.phase == "charm":
				wrong += int(s.charm_offer.size() != 3)
				for c in s.charm_offer:
					charms[c] = true
					if C.CHARM_NEEDS.has(c): wrong += int(not C.CHARM_NEEDS[c] in s.choices(s.night + 1))
				s.pick_charm(0)
			else:
				s.phase = "dusk"
				s.resolve_dusk()
				if s.phase == "lost":
					# Go on anyway, as if it had been enough.
					s.phase = "dusk"
					s.cells[0] = {"k": "huddle" if not swaps.has("huddle") else "wall", "age": 0, "bonus": 500}
	check([wrong, dealt.size(), charms.size()], [0, 13, C.CHARMS.size()], "gardens with plants from the road keep every promise")
	wrong = 0
	for seed_value in 60:
		r.start(seed_value, "steady", "", "", [], {"candle": "shade"} if seed_value % 2 == 1 else {})
		r.phase = "dusk"
		r.cells[0] = {"k": "wall", "age": 0, "bonus": 99}
		if seed_value % 4 == 3: r.cells[1] = {"k": "candle", "age": 0, "bonus": 0}
		r.resolve_dusk()
		wrong += int("soft_dark" in r.charm_offer and seed_value % 2 == 0) + int("warm_soil" in r.charm_offer and seed_value % 4 == 1) + int(["long_echo", "keystone", "bean_poles"].any(r.charm_offer.has))
		dealt["warm"] = dealt.get("warm", 0) + int("warm_soil" in r.charm_offer and seed_value % 4 == 3)
	check([wrong, dealt.warm > 0], [0, true], "a charm is about a plant that is dealt or grows here already, and about no other")
	r.start(5, "steady", "wall", "candle", [], {"candle": "shade"})
	check([r.seed_in(Rules.POT), r._may_be_there("candle"), r._may_be_there("echo"), r.plant(Rules.POT, 0), r.saved, r._may_be_there("candle")], ["candle", true, false, true, "", true], "one that stayed behind can still come along by itself")
	r = garden(["nxar", "chewl"])
	check([r.wished("magpie"), r.grants("magpie"), r.is_wished("magpie", "echo"), r.is_wished("magpie", "mirror")], [9, true, false, true], "any nine kinds are nine kinds")

## Wild plants: where they stand, how one is lost, and when its seeds are yours.
func _wild() -> void:
	var d := Save.blank()
	check([C.wild_ones, C.FOUND.keys().map(func(k): return Road.prize_at(C.FOUND[k].place, d))], [false, ["", "", "", ""]], "players find no wild plants until the switch is on")
	C.wild_ones = true
	check(C.FOUND.keys().map(func(k): return Road.prize_at(C.FOUND[k].place, d)), C.FOUND.keys(), "then each stands at a place of its own")
	check(C.PLACES.keys().filter(func(p): return Road.prize_at(p, d) != "").size(), C.FOUND.size(), "and at no other")
	d.road = {"pools": {}}
	d.seeds = ["echo"]
	check([Road.prize_at("pools", d), Road.prize_at("pillars", d), Road.prize_at("", d)], ["shade", "", ""], "also where it is lit already, but not once you have its seeds")
	C.wild_ones = false
	var r := Rules.new()
	for k in C.FOUND:
		var at: int = C.FOUND[k].at
		r.start(7, "steady", C.FOUND[k].place, "candle", [], {}, k)
		check([r.prize, r.cells[at], r.can_grow(at), r.has_prize(), r.cells.filter(func(c): return c != null and c.k == k).size()], [k, {"k": k, "age": 0, "bonus": 0}, true, true, 1], "a wild plant stands in its plot and can be dug up: " + k)
		r.offer = ["wall"]
		check([r.if_planted(0, at, r.has_prize), r.has_prize(), r.if_planted(0, (at + 1) % 25, r.has_prize)], [false, true, true], "it shows beforehand that it would be lost: " + k)
		var later := Rules.new()
		later.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
		check([later.prize, later.to_dict() == r.to_dict()], [k, true], "and is saved: " + k)
		r.plant(0, at)
		check([r.has_prize(), r.prize], [false, k], "dug up it is gone: " + k)
		r.cells[at] = {"k": k, "age": 0, "bonus": 999}
		var ends := []
		for n in [6, 7]:
			r.night = n
			r.phase = "dusk"
			r.resolve_dusk()
			ends.append_array([r.phase, r.found()])
		check(ends, ["charm", "", "won", k], "its seeds are yours at the end and not before: " + k)
		r.phase = "lost"
		check(r.found(), "", "and not if the garden is lost: " + k)
		r.phase = "won"
		r.cells[at] = null
		check(r.found(), "", "nor if it was dug up: " + k)
	r.start(7, "steady", "hollow", "", [], {}, "arch")
	check([r.weeds().size(), r.cells[4].k], [3, "arch"], "in the Hollow it takes the place of a weed")
	check(range(25).filter(func(i): return i != 4 and r.if_put("candle", i, false, func(): return r._between(4))), [], "where it is never between two")
	r.start(7, "steady", "hollow", "", [], {}, "shade")
	check([r.prize, r.weeds().size(), r.has_prize()], ["", 4, false], "it stands nowhere else")
	r.start(7, "steady", "pools", "", [], {}, "candle")
	check([r.prize, r.cells[8]], ["", null], "only what is to be found can be wild")
	r.start(7, "steady", "pools", "", [], {}, "shade")
	r.start(7, "steady", "pools")
	check([r.prize, r.cells[8]], ["", null], "and the next garden has none")
	var broken: Dictionary = r.to_dict()
	broken.prize = "nobody"
	r.from_dict(broken)
	check(r.prize, "", "nor does a save with one that can't be")
	# What moths do with it.
	var with := func(moth: String) -> void:
		r.start(7, "steady", "pools", "", [moth], {}, "shade")
		r.cells[7] = {"k": "candle", "age": 0, "bonus": 0}
	with.call("magpie")
	r.carry(8, 20)
	check([r.cells[20].k, r.cells[8], r.has_prize()], ["shade", null, true], "Magpie can move it, and it is still the wild one")
	with.call("drinker")
	r.carry(8, 20)
	r.cells[8] = null
	check([r.cells[20].k, r.has_prize()], ["shade", true], "a twin of it is as good")
	for way in [[8, 7], [7, 8]]:
		with.call("alchymist")
		r.carry(way[0], way[1])
		check([r.cells[way[0]], r.has_prize()], [null, true], "it can share a plot: %s" % [way])
	for moth in ["ghost", "sallow"]:
		with.call(moth)
		check([r.if_sent(8, r.has_prize), r.has_prize(), r.if_sent(7, r.has_prize)], [false, true, true], "%s would take it" % moth)
		r.send(8)
		check(r.has_prize(), false, "%s took it" % moth)

## What the game sees of the shell's work, and when it asks for more. The shell here only counts and pretends to download.
func _updates(body: PackedByteArray, sum: String) -> void:
	var script := GDScript.new()
	script.source_code = "extends Node\nvar looks := 0\nfunc _look_for_update():\n\tlooks += 1\n\tadd_child(HTTPRequest.new())"
	script.reload()
	var shell: Node = script.new()
	var u: Node = Update.new()
	u.shell = shell
	u.version = 7
	Packs.install(7, body, sum)
	Packs.choose(1)
	Packs.healthy()
	u._process(1.0)
	check([u.waiting, u.status()], [0, "Version 7"], "the version that runs is no news")
	u.look()
	u._process(1.0)
	check(shell.looks, 0, "just after opening the app only the shell looks for updates")
	u._process(1.0)
	u.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(shell.looks, 0, "coming back is not the moment for it yet")
	u._process(1.0)
	check([shell.looks, u.looking()], [1, true], "but soon after, the game asks the shell to look")
	u._process(1.0)
	check(shell.looks, 1, "once is enough")
	u.look()
	for i in 3: u._process(1.0)
	check(shell.looks, 1, "it never looks twice at the same time")
	var web: HTTPRequest = shell.get_child(0)
	u._listen(web)
	web.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), '{"version": 9, "shell": 1}'.to_utf8_buffer())
	check(u.status(), "Version 7, version 9 is on its way", "the menu says what is being fetched")
	web.free()
	for i in 3: u._process(1.0)
	check(shell.looks, 2, "but it does once more after that, for who came back meanwhile")
	shell.get_child(0).free()
	for i in 3: u._process(1.0)
	check([u.status(), shell.looks], ["Version 7", 2], "then it is quiet until the next time")
	Packs.install(9, body, sum)
	u.look()
	for i in 3: u._process(1.0)
	check([u.waiting, u.status(), shell.looks], [9, "Version 7", 2], "a version that was fetched waits, and nothing newer is fetched meanwhile")
	check(FileAccess.file_exists(Packs.path(7)), true, "so the one that runs stays, to go back to")
	check(Packs.choose(1), 9, "what waits is what starts next")
	u.version = 9
	u.waiting = 0
	u._process(1.0)
	check([u.waiting, shell.looks], [0, 3], "after that nothing waits")
	web = shell.get_child(0)
	u._listen(web)
	web.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), '{"version": 9, "shell": 1}'.to_utf8_buffer())
	check(u.status(), "Version 9, the newest", "the menu says that there is nothing newer")
	web.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray(range(256).map(func(i): return i % 7 + 1)) + "x".repeat(3000).to_utf8_buffer())
	check(u.offered, 9, "a whole version is not read as words about one")
	web.request_completed.emit(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	check(u.status(), "Version 9", "without a connection it claims nothing")
	DirAccess.remove_absolute(Packs.path(9))
	u.version = 7
	u._process(1.0)
	check(u.waiting, 0, "a version whose file is gone is not offered")
	FileAccess.open(Packs.STATE, FileAccess.WRITE).store_string("[1]")
	u._process(1.0)
	check(u.waiting, 0, "and a strange list of versions breaks nothing")
	u.free()
	shell.free()
	for f in DirAccess.get_files_at(Packs.DIR): DirAccess.remove_absolute(Packs.DIR + f)

func _init() -> void:
	quit(1)  # Holds if an error stops this function before its end. Otherwise it would hang.
	check(garden(["c"]).total(), 4, "candlecap")
	check(garden(["", " c", "chc", " c"]).glows()[11], 9, "huddlebud with 4 neighbors")
	check(garden(["ec"]).glows()[0], 6, "hermit lily beside one")
	check(garden(["", " c", "cec", " c"]).glows()[11], 0, "hermit lily never goes below 0")
	check(garden(["ww", " w"]).total(), 7 + 5 + 1, "wallflower corner, edge, inside")
	check(garden(["bbb", "  b", "b"]).total(), 4 * 8 + 2, "choirbells count only linked bells")
	check([garden(["bbbbb"]).total(), garden(["bbbbb", "bb"]).total()], [5 * 10, 7 * 10], "and at most four of them")
	check(garden(["lc"]).total(), 1 + 6, "lanternroot lifts a neighbor")
	check(garden(["cgw"]).glows()[1], 6, "gossipvine counts kinds")
	check(garden(["cgc"]).glows()[1], 3, "gossipvine ignores repeats")
	check(garden(["cm", " w"]).glows()[1], 4, "mirrorleaf copies the brightest")
	check(garden(["lmm"]).glows().slice(0, 3), [1, 3, 0], "mirrorleaf ignores mirrors")
	check(garden(["mlc"]).glows()[0], 3, "a mirror gets the lantern's lift too")
	check(garden(["", "", "  c"], ["heartwood"]).total(), 8, "heartwood")
	check([garden(["ccccc"], ["tidy_rows"]).total(), garden(["cccc"], ["tidy_rows"]).total()], [25, 16], "tidy rows, and only full ones")
	check(garden(["cw"], ["wild_mix"]).total(), 4 + 5 + 4, "wild mix")
	check(garden(["c"], ["cornerstone", "warm_soil"]).total(), 11, "charms add up")

	var look := garden(["", "", " wc"], ["cornerstone"])
	check([look.total_with("heartwood"), look.glows_with("heartwood")[12]], [1 + 8, 8], "a charm can be tried on the garden")
	check(look.total_with("wild_mix"), look.total() + 4, "also one that lifts the whole garden")
	check([look.charms, look.total()], [["cornerstone"], 5], "trying a charm changes nothing")

	var r := Rules.new()
	r.start(42)
	r.offer = ["candle"]
	r.plant(0, 0)
	r.charms = ["compost"]
	r.offer = ["candle"]
	check(r.preview("candle", 0), 8, "preview shows compost")
	check(r.total(), 4, "preview changes nothing")
	check([r.glows_after("candle", 0)[0], r.glows()[0]], [8, 4], "so does each plant's number, and it changes nothing")
	r.plant(0, 0)
	check(r.total(), 8, "compost")
	check(r.plant(0, 99), false, "bad plots are refused")
	r.cells[7] = {"k": "elder", "age": 0, "bonus": 0}
	r.phase = "charm"
	r.charm_offer = ["harmony"]
	r.pick_charm(0)
	check(r.glows()[7], 5, "eldermoss grows overnight")

	# What a seed would do to every plant must be exactly what it then does.
	var wrong := 0
	for seed_value in 20:
		var s := Rules.new()
		s.start(seed_value)
		s.night = 3
		s.seeds_left = 40
		s.charms = ["compost", "heartwood", "harmony", "long_wick"]
		s.moons[2] = (C.MOONS.keys() + [""])[seed_value % 4]
		s._deal()
		for i in 39:
			var at := s.rng.randi_range(0, 24)
			var said := s.glows_after(s.offer[0], at)
			s.plant(0, at)
			wrong += int(said != s.glows())
	check(wrong, 0, "the numbers shown before planting come true")

	# Moons. The same garden with and without each one.
	var m := garden(["ch", "ec"])
	m.night = 4
	m.moons = ["", "", "", "wide", "", "", "harvest"]
	check(m.glows().slice(0, 7), [4, 7, 0, 0, 0, 0, 4], "under a wide moon plants touch at the corners")
	check(garden(["b", " b", "b"]).total(), 6, "bells don't link at the corners")
	m.cells = garden(["b   c", " b", "b"]).cells
	check([m.total(), m.glows()[4]], [6 * 3 + 4, 4], "but they do under a wide moon, and nothing links around the edge")
	m.cells = garden(["ch"]).cells
	m.moons[3] = "beam"
	m.beam = 1
	check(m.glows().slice(0, 2), [4, 6], "plants in the moonbeam glow double")
	m.moons[3] = "harvest"
	m.cells[1].age = 1
	check(m.glows().slice(0, 2), [8, 3], "a harvest moon doubles only what was planted tonight")
	check(m.glows_after("candle", 1).slice(0, 2), [8, 8], "and that shows before planting")
	m.moons = ["", "", "", "", "", "", "beam"]
	check([m.total(), m.total_on(7), m.glows_on(7)[1], m.total()], [7, 10, 6, 7], "a later moon can be tried and changes nothing")
	m.moons[4] = "wide"
	m.phase = "charm"
	check([m.moon(), m.moon_night()], ["wide", 5], "once a night is counted, tomorrow's moon comes up")
	m.moons[4] = "harvest"
	check(m.total(), 7, "tonight's plants are not new tomorrow")
	check(m.target(5), int(round(C.TARGETS[4] * C.MOONS.harvest.needs[0])), "a moon night asks for more")
	check([m.target(6), m.target(7)], [C.TARGETS[5], int(round(C.TARGETS[6] * C.MOONS.beam.needs[1]))], "other nights don't")
	var seen := {}
	var odd := 0
	for seed_value in 60:
		var s := Rules.new()
		s.start(seed_value)
		for n in range(1, C.NIGHTS + 1): odd += int((s.moon_on(n) != "") != (n in C.MOON_NIGHTS))
		odd += int(s.moon_on(4) == s.moon_on(7))
		seen[s.moon_on(4)] = true
		var back := Rules.new()
		back.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		odd += int(back.moons != s.moons or back.beam != s.beam)
	check([odd, seen.size()], [0, C.MOONS.size()], "every garden gets two different moons, and saving keeps them")

	# Ground.
	check(garden(["", " #w", "", "  w"]).glows()[7], 5, "a stone makes an edge")
	check([garden(["#w"]).glows()[1], garden(["", " #w#"]).glows()[7]], [7, 7], "two edges make a corner")
	check(garden(["#w#"], ["cornerstone"]).glows()[1], 7 + 4, "and so do three")
	check(garden(["~w", "", " ~w"]).glows().slice(0, 13).filter(func(v): return v > 0), [5, 1], "water is no edge")
	check(garden(["", "  h", " h~h", "  h"]).total(), 4 * (1 + 2 * 3), "plants around a pond all touch")
	check(garden(["", " b~", "  ~b"]).total(), 2 * (2 + 2), "a pond can be longer, and bells link across it")
	check(garden(["", " h~", "", "  ~h"]).total(), 2, "two ponds are not one")
	check(garden(["", "h~", " h~h"]).total(), 3 + 5 + 3, "a plant can be on two shores")
	check(garden(["", "h#h"]).total(), 2, "nothing touches through a stone")
	var w := garden(["", " h", "  ~", "   h"])
	check(w.total(), 2, "a shore doesn't go around the corner")
	w.moons = ["wide"]
	check(w.total(), 2 * 3, "but it does under a wide moon")
	check([w.plant(0, 12), w.cells[12], w.seeds_left], [false, null, C.SEEDS_PER_NIGHT], "nothing can be planted in water")
	check([garden(["cc#cc"], ["tidy_rows"]).total(), garden(["#####"], ["tidy_rows"]).total()], [16 + 5, 0], "a row is full without its stones, but not if it is only stones")
	var asked := 0
	for seed_value in 40:
		var s := Rules.new()
		s.start(seed_value, "gentle", "well")
		s.cells[1] = {"k": "candle", "age": 0, "bonus": 99}
		s.phase = "dusk"
		s.resolve_dusk()
		asked += int(s.charm_offer.has("heartwood")) + int(s.charm_offer.size() != 3)
	check(asked, 0, "no charm for the middle plot when nothing grows there")
	# Mounds and old plants.
	check(bed(["", " h", "hhh", " h"], ["", "", ".^"]).glows().slice(0, 13).filter(func(v): return v > 0), [1, 1, 1, 1], "a plant on a mound touches nothing, and nothing touches it")
	check(bed(["", " e", "ewe", " e"], ["", "", ".^"]).total(), 4 * 9 + 1, "so lilies glow in full beside it")
	check(bed(["eee"], ["^^^"]).total(), 27, "mounds don't touch each other either")
	check(bed(["wl"], ["^^"]).total(), 7 + 1, "a mound at the edge is still at the edge")
	check(bed(["", " h", "h h", " h"], ["", "", ".o^"]).total(), 3 * (1 + 2 * 2) + 1, "a mound at the shore touches nobody across the water")
	var alone := bed(["ee"], ["^^"])
	alone.moons = ["wide"]
	check(alone.total(), 18, "nor does it under a wide moon")
	check([alone.can_touch(0, 1), alone.can_touch(1, 2), alone.can_touch(2, 3)], [false, false, true], "and no sparks show there")
	check(bed([" b"], ["B.B"]).total(), 3 * (2 + 2 * 2), "a bell links old bells")
	check([bed([" m"], ["E"]).total(), bed([" c"], ["L"]).total()], [2 * (3 + 2 * 4), 1 + 6], "old plants follow the rules of their kind")
	check(bed(["", "", " c"], ["", "..M", "...M"]).total(), 0 + 4, "an old mirror copies only what is beside it")
	check(bed(["", "", "  c"], ["", "..M", ".M.M", "..M"]).total(), 4 * 5, "four of them make one plant count five times")
	var old := bed([""], ["E"])
	old.offer = ["candle"]
	check([old.can_grow(0), old.plant(0, 0), old.cells[0].k], [false, false, "elder"], "an old plant can't be dug up")
	old.charms = ["compost"]
	old.phase = "charm"
	old.charm_offer = ["harmony"]
	old.pick_charm(0)
	check(old.total(), 3 + 2 * 5, "it lives on through the nights")
	check(bed(["cc cc"], ["..L"], ["tidy_rows"]).total(), 4 * 4 + 2 * 2 + 1 + 5, "it helps to fill a row")
	old.start(3, "steady", "bells")
	check([old.total(), old.cells.filter(func(c): return c != null).size()], [3 * 2, 3], "a garden starts with its old plants")
	var once := Rules.new()
	once.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check([once.total(), once.is_old(6), once.can_grow(6)], [6, true, false], "closing the game keeps them")
	var gone: Dictionary = old.to_dict()
	gone.cells[6] = null
	once.from_dict(gone)
	check(once.cells[6].k, "choir", "a save that lost one gets it back")
	# At every place, what a seed would do is what it does, and closing the game keeps the ground.
	wrong = 0
	for p in C.PLACES:
		var s := Rules.new()
		s.start(5, "steady", p, "huddle")
		s.night = 4
		s.seeds_left = 60
		s.moons[3] = "wide"
		for i in 40:
			var at := s.rng.randi_range(0, 24)
			if not s.can_grow(at):
				wrong += int(s.plant(0, at))
				continue
			var slot: int = Rules.POT if i > 3 and s.saved != "" else 0
			var said := s.glows_after(s.seed_in(slot), at, s.comes_along(slot))
			s.plant(slot, at)
			wrong += int(said != s.glows())
		var back := Rules.new()
		back.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		wrong += int(back.total() != s.total() or back.target() != s.target() or back.place != p or back.ground != s.ground or back.home != s.home)
		s.start(5)
		wrong += int(s.ground != Rules.PLAIN or s.place != "")
	check(wrong, 0, "numbers and saves are right at every place")
	var t := Rules.new()
	t.start(5, "steady", "pond")
	t.moons = []
	check([t.target(1), t.target(2), t.target(5)], [C.TARGETS[0], C.TARGETS[1], int(round(C.TARGETS[4] * C.PLACES.pond.needs))], "a place asks for more only once its ground matters")

	# The road.
	var lit := {}
	check([Road.next(lit), Road.newest(lit), Road.is_open("meadow", lit), Road.is_open("pond", lit)], ["meadow", "", true, false], "the road starts at one place")
	var home := Rules.new()
	home.start(1, "gentle", "meadow")
	home.plant(0, 3)
	home.last_glow = 300
	check([Road.remember(lit, home), Road.is_open("wall", lit), Road.is_open("pond", lit), Road.is_open("ford", lit)], [true, true, true, false], "a lit place opens the ones it leads to")
	check([lit.meadow.cells.size(), C.PLANTS.has(lit.meadow.cells[3]), lit.meadow.cells[4]], [25, true, ""], "and keeps its garden")
	home.last_glow = 290
	check([Road.remember(lit, home), int(lit.meadow.glow)], [false, 300], "a darker garden doesn't replace it")
	home.difficulty = "wild"
	check([Road.remember(lit, home), int(lit.meadow.glow), lit.meadow.level], [true, 290, "wild"], "one on a harder level does")
	home.start(1, "gentle", "pond")
	Road.remember(lit, home)
	home.start(1, "gentle", "meadow")
	home.difficulty = "wild"
	home.last_glow = 400
	Road.remember(lit, home)
	lit = JSON.parse_string(JSON.stringify(lit))
	check([Road.newest(lit), Road.next(lit)], ["pond", "pools"], "growing a place again doesn't call the moths back")
	var order := []
	lit = {}
	while Road.next(lit) != "" and order.size() < 99:
		order.append(Road.next(lit))
		lit[order[-1]] = {"n": lit.size()}
	check([order.size(), Road.next(lit)], [C.PLACES.size(), ""], "following the road lights every place")
	check(C.PLACES.keys().filter(func(p): return Road.about(p).count("\n") > 1), [], "what a place is about fits in two lines")
	lit = {}
	for p in C.PLACES.keys().slice(0, 7): lit[p] = {"n": lit.size()}
	check([Road.newest(lit), Road.next(lit)], ["well", "barrows"], "whoever had lit the first seven places goes on past them")
	check([Road.behind({}), Road.behind({"meadow": {"n": 0, "cells": ["", "gone"]}})], [{}, {}], "nothing comes along without a garden behind you")
	check(Road.behind({"meadow": {"n": 0, "cells": ["elder"]}, "wall": {"n": 1, "cells": ["wall"]}}), {"n": 1, "cells": ["wall"]}, "plants come from where the moths rest")
	check([Road.planted({}), Road.planted({"cells": ["", "elder", "gone", "wall", "elder"]})], [[], ["elder", "wall", "elder"]], "only plants this version knows spread around a place")
	for p in C.PLACES:
		var g := "".join(C.PLACES[p].ground)
		var odd_ground: bool = g.length() != 25 or C.PLACES[p].ground.size() != 5 or not Array(g.split("")).all(func(c): return c in [Rules.SOIL, Rules.WEEDY] or C.GROUND.has(c) or C.OLD.has(c))
		check(not odd_ground and C.PLACES[p].to.all(func(q): return C.PLACES.has(q)), true, "place data: " + p)

	# The end of the road: a garden around a house, where all moths help.
	var cottage := Rules.new()
	cottage.start(5, "steady", Road.last(), "elder", ["magpie", "luna", "brick"])
	check([Road.last(), cottage.ground[12], cottage.can_grow(12), cottage.plant(0, 12), cottage.can_grow(7)], ["home", Rules.HOUSE, false, false, true], "nothing can be planted on the house")
	check([Road.about("meadow"), Road.about("home").get_slice("\n", 0)], ["A good place to begin.", "All your moths help here at once."], "what is special about a place is said before going there")
	check([cottage.helpers.keys(), cottage.helper, cottage.home], [["magpie", "brick", "luna"], "", Rules.IN_POT], "several moths and a plant come along")
	cottage.moons = []
	for i in [6, 7, 11, 13, 17]: cottage.cells[i] = {"k": "wall", "age": 0, "bonus": 0}
	check([6, 7, 11, 13, 17].map(func(i): return cottage.glows()[i]), [1, 5, 5, 5, 5], "the house is an edge for the plots beside it")
	for i in [7, 11, 13, 17]: cottage.cells[i] = {"k": "huddle", "age": 0, "bonus": 0}
	check([7, 11, 13, 17].map(func(i): return cottage.glows()[i]), [3, 3, 1, 1], "and nothing touches through it")
	var everyone := C.MOTHS.keys()
	var data := {"road": {}, "moths": everyone.slice(0, 4) + ["from version 99"], "helper": "luna"}
	var need: int = C.PLACES.home.moths
	check([need, Road.is_closed("home", data), Road.is_closed("gate", data)], [5, true, false], "four moths and an unknown one don't open the way home, and other places need none")
	check([Road.company("", data), Road.company("gate", data), Road.company("home", data)], [["luna"], ["luna"], everyone.slice(0, 4)], "elsewhere one moth helps, and at home all that were found")
	check([cottage.to_dict(), {"helper": "luna"}, {}].map(func(run): return Road.helps_in(run, "luna")), [true, true, false], "whoever helps in the garden in progress is known, in old saves too")
	data.moths = everyone.slice(0, need)
	check([Road.is_closed("home", data), Road.is_open("home", data.road), Road.is_open("home", {"gate": {}})], [false, false, true], "five do, once the road leads there")
	check([Road.rests_at("magpie", data), Road.rests_at("emperor", data)], ["meadow", "gate"], "until then every moth rests where it was found")
	data.road.home = {}
	check([Road.rests_at("magpie", data), Road.rests_at("emperor", data)], ["home", "gate"], "after that at home, but not the ones that still wait")
	check(range(11, 14).map(func(n): return Road.homecoming({"moths": everyone.slice(0, n)})), ["2 moths still wait on the road.", "1 moth still waits on the road.", "Every moth is home."], "how many are missing is said in words")

	# The pot.
	var q := Rules.new()
	q.start(7)
	q.offer = ["hermit", "candle", "wall"]
	check(q.save_seed(Rules.POT), false, "the pot can't be saved into itself")
	check(q.save_seed(0), true, "a seed goes in the pot")
	check([q.saved, q.offer, q.seeds_left], ["hermit", ["candle", "wall"], C.SEEDS_PER_NIGHT], "saving costs no turn")
	check(q.save_seed(0), false, "the pot holds only one")
	check(q.preview(q.seed_in(Rules.POT), 3), 9, "a saved seed can be previewed")
	q.plant(0, 0)
	check([q.saved, q.offer.size()], ["hermit", 3], "it stays while other seeds are planted")
	var q2 := Rules.new()
	q2.from_dict(JSON.parse_string(JSON.stringify(q.to_dict())))
	check(q2.saved, "hermit", "it survives closing the game")
	check(q.plant(Rules.POT, 24), true, "it can be planted")
	check([q.cells[24].k, q.saved, q.seeds_left], ["hermit", "", C.SEEDS_PER_NIGHT - 2], "then the pot is empty")
	check(q.plant(Rules.POT, 23), false, "an empty pot plants nothing")
	q.saved = "wall"
	q.seeds_left = 1
	q.plant(0, 1)
	q.phase = "charm"
	q.charm_offer = ["harmony"]
	q.pick_charm(0)
	check(q.saved, "wall", "it keeps overnight")
	q.start(8)
	check(q.saved, "", "a new garden starts with an empty pot")

	# A plant that came along from another garden.
	var more: int = C.TRAVELER.glow
	q.start(7, "steady", "wall", "candle")
	check([q.saved, q.comes_along(Rules.POT), q.comes_along(0)], ["candle", true, false], "a plant that comes along waits in the pot")
	q.offer = ["candle", "hermit", "wall"]
	q.plant(0, 0)
	check(q.total(), 4, "while it waits it does nothing")
	check([q.preview("candle", 1), q.preview("candle", 1, true)], [4 + 4, 2 * (4 + more)], "it is told apart from a seed of the same kind")
	check(q.home, Rules.IN_POT, "trying it changes nothing")
	q.plant(Rules.POT, 1)
	check([q.home, q.saved, q.glows()[0], q.glows()[1]], [1, "", 4 + more, 4 + more], "once planted, every plant of its kind glows more")
	q.cells[5] = {"k": "hermit", "age": 0, "bonus": 0}
	check(q.glows()[5], 9 - 3, "the other kinds don't")
	q2.from_dict(JSON.parse_string(JSON.stringify(q.to_dict())))
	check([q2.home, q2.traveler, q2.total()], [1, "candle", q.total()], "closing the game keeps it")
	check([q.preview("candle", 1), q.home], [4 + 4 + 9 - 3, 1], "a plan to replace it shows what is lost")
	q.offer = ["candle"]
	q.plant(0, 1)
	check([q.home, q.glows()[0]], [Rules.NOWHERE, 4], "and then it is gone, even if its own kind takes the plot")
	q.save_seed(0)
	check(q.comes_along(Rules.POT), false, "a seed saved later is an ordinary one")
	q.start(7, "steady", "wall", "candle")
	q2.from_dict(JSON.parse_string(JSON.stringify(q.to_dict())))
	check([q2.comes_along(Rules.POT), q2.saved], [true, "candle"], "it also keeps in the pot")
	q.start(7, "steady", "wall", "nothing")
	check([q.saved, q.traveler, q.home], ["", "", Rules.NOWHERE], "an unknown plant stays behind")
	var broken := q.to_dict()
	broken.merge({"traveler": "candle", "home": 3}, true)
	q2.from_dict(broken)
	check([q2.home, q2.total()], [Rules.NOWHERE, 0], "a save that says it grows in an empty plot is put right")

	# Moths with a wish.
	var fresh := {"won": 0, "moths": []}
	check([Road.waiting("meadow", fresh), Road.moth_of("meadow", fresh)], ["", ""], "no moth shows itself before a first garden is finished")
	fresh.won = 1
	check([Road.waiting("meadow", fresh), Road.waiting("wall", fresh), Road.waiting("grove", fresh), Road.waiting("", fresh)], ["magpie", "brick", "", ""], "then they wait at their places")
	fresh.moths = ["magpie"]
	check([Road.waiting("meadow", fresh), Road.moth_of("meadow", fresh)], ["", "magpie"], "until their wish came true")
	var all := garden(["chewb", "lgmc"])
	check([all.wished("magpie"), all.grants("magpie"), all.is_wished("magpie", "elder"), all.is_wished("magpie", "candle")], [8, false, true, false], "eight kinds are not nine")
	check([all.if_put("elder", 20, false, all.wished.bind("magpie")), all.if_put("elder", 1, false, all.wished.bind("magpie")), all.wished("magpie")], [9, 8, 8], "a seed that is tried counts, and changes nothing")
	all.cells[20] = {"k": "elder", "age": 0, "bonus": 0}
	check(all.grants("magpie"), true, "nine kinds grant the wish")
	all = garden(["bbb b", "bc"])
	check([all.wished("drinker"), all.is_wished("drinker", "choir"), all.is_wished("drinker", "candle"), all.grants("drinker")], [5, true, false, false], "some wish for many of a kind, wherever they grow")
	check(all.if_put("choir", 24, false, all.grants.bind("drinker")), true, "and six are enough")
	all = garden(["cwc c", "hhl c", "eec"])
	check([all.wished("brick"), all.twins()], [5, [[4, 9], [5, 6], [10, 11]]], "some wish for no twins side by side")
	all = garden(["cw", "wc"])
	all.moons = ["wide"]
	check([all.wished("brick"), all.is_wished("brick", "candle")], [4, false], "at the corners they may, even under a wide moon, and no seed is the right one by itself")
	all.start(1, "steady", "wall")
	for i in 25:
		if all.can_grow(i): all.cells[i] = {"k": ["candle", "wall"][(i % 5 + i / 5) % 2], "age": 0, "bonus": 0}
	check([all.grants("brick"), all.if_put("wall", 0, false, all.grants.bind("brick"))], [true, false], "a full garden like a chessboard is one, and a single twin spoils it")
	all.cells[0] = null
	check(all.grants("brick"), false, "so does a bare plot")
	all = garden(["ccccc", "hh"])
	all.night = 4
	for i in 7: all.cells[i].age = i
	check([all.wished("footman"), all.wished_plots("footman"), all.grants("footman")], [5, [2, 3, 4, 5, 6], true], "some wish for plants from the first two nights")
	check([all.if_put("candle", 6, false, all.wished.bind("footman")), all.is_wished("footman", "candle")], [4, false], "one that is dug up is lost, and no new seed makes up for it")
	all.moons = ["", "", "harvest", "wide", "", "", "beam"]
	check(all.wished_plots("luna"), [0, 1], "or for plants from nights with a moon")
	check([all.if_put("candle", 9, false, all.wished.bind("luna")), all.wished("luna")], [3, 2], "on such a night any seed is right")
	all.night = 5
	check([all.wished_plots("luna"), all.if_put("candle", 9, false, all.wished.bind("luna"))], [[1, 2], 2], "but not on others")
	check([all.wished_plots("drinker"), all.wished_plots("brick")], [[], []], "the other wishes mark no plants")
	all = garden(["cc w", "c  w", "  h", " h  b"])
	check([all.wished("truelove"), all.wished_plots("truelove"), all.wished("brick")], [5, [0, 1, 3, 5, 8], 3], "or for plants with a twin beside them, but not at the corner")
	check([all.if_put("huddle", 11, false, all.wished.bind("truelove")), all.if_put("wall", 0, false, all.wished.bind("truelove")), all.is_wished("truelove", "huddle")], [8, 2, false], "one seed can bring two of them, and another take three away")

	all = garden(["w c w", "", "", "", "wc  w"])
	check([all.wished("alchymist"), all.wished_plots("alchymist"), all.grants("alchymist"), all.is_wished("alchymist", "wall"), all.is_wished("alchymist", "candle")], [4, [0, 4, 20, 24], true, true, false], "one wants the same kind in all four corners")
	check([all.if_put("candle", 24, false, all.wished.bind("alchymist")), all.if_put("candle", 12, false, all.wished.bind("alchymist")), garden(["", " c"]).wished("alchymist")], [3, 4, 0], "what grows elsewhere doesn't matter")
	check(garden([""]).is_wished("alchymist", "wall"), false, "and before the first one any seed will do")
	all = garden(["cchcc", "h", "h", "hhh", "h"])
	check([all.wished("emperor"), all.wished_plots("emperor"), all.is_wished("emperor", "huddle"), all.is_wished("emperor", "candle")], [4, [0, 1, 3, 4], false, true], "one wants a row or column of one kind")
	check([all.if_put("huddle", 0, false, all.grants.bind("emperor")), all.if_put("candle", 2, false, all.grants.bind("emperor")), all.grants("emperor")], [true, true, false], "either will do, if it is full")
	all = bed(["cc cc", "  c"], ["..#..", "", "..L"])
	check([all.wished("emperor"), all.if_put("lantern", 12, false, all.wished.bind("emperor"))], [1, 1], "a line with a stone in it can't be full")
	all = bed(["", "", " lll"], ["", "", "L...L"])
	check(all.grants("emperor"), true, "but old plants count")

	# What they do once they fly along.
	var moved := garden(["eh", " c"])
	check([moved.can_help(), moved.help(), moved.can_carry(0, 24), moved.carry(0, 24), moved.can_send(0), moved.send(0)], [false, "", false, false, false, false], "without a moth nothing can be moved")
	moved.invite(["magpie"])
	moved.cells[0].age = 3
	moved.cells[0].bonus = 4
	moved.traveler = "hermit"
	moved.home = 0
	var before: Dictionary = moved.to_dict()
	var at_24: Array = moved.if_carried(0, 24, moved.glows)
	check([at_24[24], at_24[0], at_24[1]], [9 + 4 + more, 0, 1 + 2], "a move can be tried")
	check(moved.to_dict(), before, "and changes nothing")
	check([moved.can_carry(2, 0), moved.can_carry(0, 0), moved.can_carry(-1, 0), moved.can_carry(0, 25), moved.can_send(0)], [false, false, false, false, false], "a bare plot has nothing to move, and there is nowhere outside")
	check([moved.carry(0, 1), moved.cells[1].age, moved.cells[1].bonus, moved.cells[0].k, moved.home, moved.seeds_left], [true, 3, 4, "huddle", 1, C.SEEDS_PER_NIGHT], "two plants trade places with all they have, also one that came along, and it costs no seed")
	check([moved.can_help(), moved.carry(1, 24)], [false, false], "only once a night")
	var later := Rules.new()
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.helper, later.can_help(), later.home], ["magpie", false, 1], "closing the game doesn't give it back")
	later.phase = "charm"
	later.charm_offer = ["harmony"]
	check(later.can_help(), false, "nor can it help while a charm is chosen")
	later.pick_charm(0)
	check([later.can_help(), later.carry(1, 0), later.home], [true, true, 0], "but the next night does")
	moved = bed([" cc", "  c"], ["E.#", "^o"])
	moved.invite(["magpie"])
	check([moved.can_carry(1, 0), moved.can_carry(0, 1), moved.can_carry(1, 2), moved.can_carry(1, 6), moved.can_carry(1, 5), moved.can_carry(1, 7)], [false, false, false, false, true, true], "old plants stay where they are, and nothing is moved into stone or water")
	# A twin.
	moved.invite(["drinker"])
	moved.traveler = "candle"
	moved.home = 1
	check([moved.can_carry(0, 5), moved.can_carry(1, 0), moved.can_carry(1, 6), moved.can_carry(5, 1)], [true, false, false, false], "a twin can be grown of an old plant too, but not on one, or in water")
	before = moved.to_dict()
	check(moved.if_carried(0, 5, moved.glows)[5], 3 + 2 * 4, "it is just as old, and can be tried")
	check(moved.to_dict(), before, "which changes nothing")
	moved.charms = ["compost"]
	moved.cells[1].bonus = 4
	check([moved.carry(1, 7), moved.cells[7].bonus, moved.cells[1].k, moved.home, moved.seeds_left, moved.offer.size()], [true, 8, "candle", 1, C.SEEDS_PER_NIGHT - 1, 3], "it takes over what was gained and compost counts, the first one stays where it is, and it takes a seed")
	check([moved.cells[1].bonus, is_same(moved.cells[1], moved.cells[7])], [4, false], "from then on each has its own life")
	check(moved.carry(1, 5), false, "once a night as well")
	moved.helpers[moved.helper] = 0
	moved.seeds_left = 1
	check([moved.carry(0, 1), moved.home, moved.phase], [true, Rules.NOWHERE, "dusk"], "with the last seed the night ends, and what came along can be lost to it")
	# A moth on a plant.
	moved = garden(["", " heh", "  c", " h h", "h"])
	moved.invite(["brick"])
	check([moved.rests, moved.can_send(6), moved.can_send(0), moved.can_carry(6, 7), moved.glows()[6], moved.glows()[7]], [Rules.NOWHERE, true, false, false, 3, 0], "a moth can rest on a plant, and moves no plants")
	before = moved.to_dict()
	check([moved.if_sent(12, moved.glows).slice(6, 9), moved.if_sent(7, moved.glows)[7], moved.if_sent(7, moved.glows)[12]], [[5, 3, 5], 9, 4], "the plant under it touches at the corners and not the sides, and they touch it")
	check(moved.to_dict(), before, "trying it changes nothing")
	check([moved.send(12), moved.rests, moved.can_send(12), moved.can_carry(12, 7), moved.can_carry(7, 12)], [true, 12, false, true, false], "it rests there until it is moved, and only from there")
	check(moved.glows(), moved.if_sent(12, moved.glows), "and the numbers come true")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.rests, later.total()], [12, moved.total()], "closing the game keeps it there")
	check([moved.carry(12, 7), moved.rests, moved.can_help(), moved.carry(7, 20), moved.seeds_left], [true, 7, true, true, C.SEEDS_PER_NIGHT], "it can move any time, for nothing")
	moved.moons = ["wide"]
	moved.send(12)
	check(moved.glows()[7], 9 - 2 * 3, "under a wide moon it still leaves out the sides")
	moved.moons = []
	moved.plant(0, 12)
	check(moved.rests, 12, "a plant that replaces the one under it takes its place")
	before = moved.to_dict()
	before.cells[12] = null
	later.from_dict(before)
	check(later.rests, Rules.NOWHERE, "a save that says it rests on nothing is put right")
	before.merge({"helper": "magpie", "helpers": {"magpie": 0}, "cells": moved.to_dict().cells}, true)
	later.from_dict(before)
	check(later.rests, Rules.NOWHERE, "nor does another moth rest there")
	# At the water: a plant beside it no longer touches those across, one at its corner does.
	var shore := garden(["  h", " h~h", "h h"])
	shore.invite(["brick"])
	check(shore.glows().slice(0, 13).filter(func(v): return v > 0), [7, 7, 7, 1, 7], "four around a pond")
	check(shore.if_sent(6, shore.glows).slice(0, 13).filter(func(v): return v > 0), [7, 7, 5, 3, 7], "one with a moth on it touches what is at its corners")
	check(shore.if_sent(10, shore.glows).slice(0, 13).filter(func(v): return v > 0), [7, 9, 7, 3, 7], "one that isn't at the water gets no closer to it")
	shore.cells[1] = {"k": "huddle", "age": 0, "bonus": 0}
	check([shore.glows()[1], shore.if_sent(1, shore.glows)[1], shore.if_sent(1, shore.glows)[12]], [5, 9, 9], "but at its corner it touches everyone around it")
	# Nobody is touched by someone it doesn't touch, wherever the moth rests.
	wrong = 0
	for p in C.PLACES:
		for m2 in ["", "wide"]:
			var s := Rules.new()
			s.start(3, "steady", p, "", ["brick"])
			s.moons = [m2]
			for i in 25:
				if not s.can_grow(i) and not s.is_old(i): continue
				s.rests = i
				var near := s._near()
				for a in 25:
					for n in near[a]: wrong += int(not near[n].has(a) or n == a or near[a].count(n) > 1)
	check(wrong, 0, "touching always goes both ways")
	# One that tells which seeds come next.
	wrong = 0
	for seed_value in 30:
		var s := Rules.new()
		s.start(seed_value, "steady", "", "", ["herald"])
		s.night = 2 + seed_value % 3
		if seed_value % 2 == 1: s.charms = ["deep_pockets"]
		s._deal()
		while s.phase == "plant":
			var was: Dictionary = s.to_dict()
			var said := s.coming()
			wrong += int(s.to_dict() != was) + int(said.is_empty() != (s.seeds_left == 1))
			if seed_value % 3 == 0: s.save_seed(1)
			wrong += int(s.coming() != said)
			s.plant(Rules.POT if s.saved != "" and s.seeds_left == 3 else 0, (seed_value + s.seeds_left) % 25)
			if s.phase == "plant": wrong += int(s.offer != said or said.size() != 3 + seed_value % 2)
	check(wrong, 0, "the seeds a moth tells of are dealt next, whatever is planted or saved, and telling changes nothing")
	moved = garden(["c"])
	check(moved.coming(), [], "without that moth nobody knows")
	moved.invite(["herald"])
	check([moved.can_send(0), moved.can_carry(0, 1), moved.can_help(), moved.coming().size()], [false, false, true, 3], "it moves nothing, and never tires")
	# One that brings a plant which spreads.
	moved = garden(["c", "", " h"])
	moved.invite(["lackey"])
	before = moved.to_dict()
	check([moved.if_sent(12, moved.glows).slice(10, 13), moved.if_sent(12, moved.sprouts)], [[0, 3, 4], [7]], "a Strayberry can be tried, and so the plot it will spread to")
	check([moved.to_dict(), moved.sprouts()], [before, []], "which changes nothing")
	check([moved.can_send(25), moved.send(12), moved.cells[12].k, moved.seeds_left, moved.can_help(), moved.send(13)], [false, true, "stray", C.SEEDS_PER_NIGHT - 1, false, false], "planting it takes a seed, once a night")
	moved.cells[0] = {"k": "stray", "age": 2, "bonus": 0}
	moved.cells[1] = {"k": "stray", "age": 0, "bonus": 0}
	check(moved.sprouts(), [5, 2, 7], "each grows one more: above, left, right or below, wherever there is room first")
	var pair := garden([""])
	for i in [0, 6]: pair.cells[i] = {"k": "stray", "age": 0, "bonus": 0}
	check(pair.sprouts(), [1, 5], "two that would go to the same plot take one each")
	check(pair.runners().map(func(run): return run[1]), pair.sprouts(), "each runner leads to one of them")
	check(pair.runners().all(func(run): return pair.cells[run[0]].k == "stray" and run[1] in pair._near_lists[0][run[0]]), true, "from a Strayberry beside it")
	moved.phase = "charm"
	moved.charm_offer = ["harmony"]
	moved.pick_charm(0)
	check([moved.cells[2], moved.cells[5].k, moved.cells[7].k, moved.cells[1].age, moved.cells.filter(func(c): return c != null).size()], [{"k": "stray", "age": 0, "bonus": 0}, "stray", "stray", 1, 7], "they are there the next night, as new plants")
	check(moved.can_send(13), true, "and the moth can bring another")
	moved.night = C.NIGHTS
	check(moved.sprouts(), [], "after the last night nothing spreads any more")
	moved = bed(["", "", "  c"], ["#B#", ".^o", "..^"])
	for i in [6, 8, 13]: moved.cells[i] = {"k": "stray", "age": 0, "bonus": 0}
	check(moved.sprouts(), [3, 14], "it doesn't leave a mound, or grow on stones, water, mounds or old plants")
	moved.cells[3] = {"k": "candle", "age": 0, "bonus": 0}
	check(moved.sprouts(), [9, 14], "a plant in its way sends it elsewhere")
	moved = garden([" ~"])
	moved.cells[0] = {"k": "stray", "age": 0, "bonus": 0}
	moved.cells[5] = {"k": "candle", "age": 0, "bonus": 0}
	check(moved.sprouts(), [2], "at a pond it can cross the water")
	moved.start(2, "steady", "wall", "stray")
	moved.plant(Rules.POT, 6)
	check([moved.glows()[6], moved.sprouts()], [4 + more, [1]], "one can come along to another garden, and spreads there too")
	wrong = 0
	for seed_value in 200:
		moved.start(seed_value, "steady", "", "", ["lackey"])
		moved.night = C.NIGHTS
		moved._deal()
		wrong += int(moved.offer.has("stray"))
	check(wrong, 0, "it is never among the seeds that are dealt")
	moved.charms = ["compost"]
	moved.cells[3] = {"k": "candle", "age": 0, "bonus": 0}
	moved.seeds_left = 1
	check([moved.send(3), moved.cells[3].bonus, moved.phase], [true, 4, "dusk"], "compost counts for it, and with the last seed the night ends")
	# One that looks after the seed in the pot.
	for who in ["footman", ""]:
		moved.start(6, "steady", "wall", "candle", [who])
		check([moved.ripe, moved.can_help(), moved.can_send(3)], [0, who != "", false], "a seed has gained nothing at first, with " + (who if who != "" else "nobody"))
		for charm in ["harmony", "compost"]:
			moved.phase = "charm"
			moved.charm_offer = [charm]
			moved.pick_charm(0)
		var gain: int = 2 * C.MOTHS.footman.glow if who != "" else 0
		check([moved.ripe, moved.if_planted(Rules.POT, 12, moved.glows)[12], moved.if_planted(0, 12, func(): return moved.cells[12].bonus)], [gain, 4 + more + gain, 0], "after two nights in the pot, and only there, it has gained %d" % gain)
	moved.start(6, "steady", "wall", "candle", ["footman"])
	moved.ripe = 6
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.ripe, later.plant(Rules.POT, 12), later.cells[12].bonus, later.ripe], [6, true, 6, 0], "closing the game keeps it, and the plant has it for good")
	later.save_seed(0)
	later.ripe = 6
	later.plant(Rules.POT, 13)
	later.save_seed(0)
	check(later.ripe, 0, "the next seed starts from nothing")
	before = moved.to_dict()
	before.saved = ""
	later.from_dict(before)
	check(later.ripe, 0, "a save with an empty pot that gained something is put right")
	# One that lights up a column, once in a garden.
	moved = garden(["cc", "c"])
	moved.invite(["luna"])
	before = moved.to_dict()
	check([moved.if_sent(11, moved.glows).slice(0, 6), moved.if_sent(11, moved.shining), moved.if_sent(3, moved.total)], [[4, 8, 0, 0, 0, 4], 1, 12], "a column glows double, and can be tried from any of its plots")
	check([moved.to_dict(), moved.shining()], [before, Rules.NOWHERE], "which changes nothing")
	check([moved.send(11), moved.total(), moved.can_help(), moved.send(0), moved.seeds_left], [true, 16, false, false, C.SEEDS_PER_NIGHT], "it takes no seed, and works once")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.shining(), later.total()], [1, 16], "closing the game keeps the light on")
	moved.moons = ["beam"]
	moved.beam = 1
	check(moved.total(), 16, "a moonbeam on the same column adds nothing")
	moved.beam = 0
	check([moved.total(), moved.total_on(2)], [24, 12], "on another it does, and other nights are not lit")
	moved.phase = "charm"
	moved.charm_offer = ["harmony"]
	check(moved.total(), 12, "the numbers for tomorrow are without it")
	moved.pick_charm(0)
	check([moved.total(), moved.shining(), moved.can_help()], [12, Rules.NOWHERE, false], "the next night it is dark again, and it can't help twice")
	# One that ties plants together.
	moved = garden(["h  h", "", "m   o"])
	moved.invite(["truelove"])
	moved.cells[14].age = 5
	before = moved.to_dict()
	check([moved.if_carried(0, 3, moved.glows).slice(0, 4), moved.if_carried(14, 10, moved.glows)[10], moved.glows()[10]], [[3, 0, 0, 3], 13, 0], "two plants that are tied touch, however far apart, and it can be tried")
	check(moved.to_dict(), before, "which changes nothing")
	check([moved.can_carry(0, 1), moved.can_carry(0, 0), moved.can_send(0)], [false, false, false], "it takes two plants")
	moved.cells[1] = {"k": "candle", "age": 0, "bonus": 0}
	check([moved.can_carry(0, 1), moved.can_carry(1, 3)], [false, true], "and two that touch already can't be tied")
	check([moved.carry(0, 3), moved.ties, moved.seeds_left, moved.can_help(), moved.tied(3), moved.tied(1)], [true, [[0, 3]], C.SEEDS_PER_NIGHT - 1, false, 0, -1], "it takes a seed, once a night")
	check(moved.glows().slice(0, 4), [5, 4, 0, 3], "and the numbers come true")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.ties, later.total()], [[[0, 3]], moved.total()], "closing the game keeps them tied")
	moved.helpers[moved.helper] = 0
	check([moved.can_carry(0, 14), moved.can_carry(14, 3), moved.can_carry(14, 10)], [false, false, true], "a plant can be tied only once")
	moved.carry(14, 10)
	check([moved.if_planted(0, 3, func(): return moved.ties.duplicate()), moved.ties], [[[14, 10]], [[0, 3], [14, 10]]], "a plan to replace one shows that the thread would go")
	moved.offer = ["huddle"]
	moved.plant(0, 3)
	check([moved.ties, moved.glows().slice(0, 4)], [[[14, 10]], [3, 4, 0, 1]], "and then it is gone, even for another of its kind")
	moved = garden(["b   b", "    b"])
	moved.invite(["truelove"])
	check(moved.if_carried(0, 9, moved.glows).slice(0, 10), [6, 0, 0, 0, 6, 0, 0, 0, 0, 6], "bells link along a thread")
	moved = bed(["e", "", " h"], ["^", "", ".^B"])
	moved.invite(["truelove"])
	check([moved.if_carried(11, 0, moved.glows)[11], moved.if_carried(11, 0, moved.glows)[0], moved.can_carry(11, 12)], [3, 6, true], "it reaches plants on mounds, and old ones")
	moved.ties = [[11, 12]]
	moved.moons = ["wide"]
	check(moved.glows()[12], 2, "under a wide moon as well")
	before = moved.to_dict()
	before.ties = [[0, 4], [0, 11], [11, 12], [3], [0, 0]]
	later.from_dict(before)
	check(later.ties, [[0, 11]], "a save with threads that can't be is put right")
	check(later._near()[0].has(11) and later._near()[11].has(0), true, "touching along a thread goes both ways")
	later.ghosts = [[3, "elder", 4]]
	later.start(1)
	check([later.ties, later.ghosts], [[], []], "a new garden starts without threads and ghosts")
	# One that leaves half the glow of a plant.
	moved = garden([" m", "hoh", " c"])
	moved.invite(["ghost"])
	moved.cells[6].age = 3
	moved.traveler = "elder"
	moved.home = 6
	before = moved.to_dict()
	var was_there: Array = moved.glows()
	check([was_there.slice(0, 12).filter(func(v): return v > 0), moved.if_sent(6, moved.glows).slice(0, 12).filter(func(v): return v > 0)], [[11, 3, 11, 3, 4], [1, 6, 1, 4]], "a plant can go and leave half its glow, and what it did for others is gone")
	check(moved.to_dict(), before, "that can be tried, and changes nothing")
	check([moved.can_send(0), moved.send(0), moved.can_send(25)], [false, false, false], "it needs a plant")
	check([moved.send(6), moved.cells[6], moved.home, moved.haunting(6), moved.haunting(7), moved.seeds_left, moved.can_help()], [true, null, Rules.NOWHERE, 6, 0, C.SEEDS_PER_NIGHT, false], "it takes no seed, once a night, and the plot is bare")
	check([moved.kinds(), moved.wished("ghost")], [3, 0], "a ghost is no plant")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.ghosts, later.total()], [[[6, "elder", 6]], moved.total()], "closing the game keeps it")
	moved.offer = ["candle"]
	moved.plant(0, 6)
	check([moved.glows()[6], moved.glows()[1]], [4 + 6, 4], "something new can grow there, and glows on top of it, but a mirror doesn't copy that")
	moved.moons = ["beam"]
	moved.beam = 1
	check(moved.glows()[6], 2 * 4 + 6, "nor does moonlight double it")
	moved.helpers[moved.helper] = 0
	moved.send(6)
	check([moved.haunting(6), moved.glows()[6]], [6 + 4, 10], "another one can stay in the same plot: half of what that plant glowed, moonlight and all")
	moved = bed(["c"], [".B"])
	moved.invite(["ghost"])
	check(moved.can_send(1), false, "old plants stay")
	before = moved.to_dict()
	before.ghosts = [[1, "elder", 3], [0, "gone", 3], [0, "elder", 5]]
	later.from_dict(before)
	check([later.ghosts, later.haunting(0)], [[[0, "elder", 5]], 5], "a save with ghosts that can't be is put right")
	# One that joins two plants.
	moved = garden([" c", "hh", " e"])
	moved.invite(["alchymist"])
	moved.cells[5].age = 2
	moved.cells[5].bonus = 4
	moved.traveler = "huddle"
	moved.home = 5
	before = moved.to_dict()
	check([moved.can_carry(5, 6), moved.can_carry(5, 1), moved.can_carry(5, 0), moved.can_carry(6, 6)], [true, false, false, false], "a plant can move in with one it touches")
	check([moved.glows()[5], moved.glows()[6], moved.glows()[11]], [3 + 4 + more, 7 + more, 6], "three plants, and two of them side by side")
	check([moved.if_carried(5, 6, moved.glows).slice(5, 7), moved.if_carried(5, 6, moved.glows)[11]], [[0, 2 * (5 + more) + 4], 6], "both glow by their own rule, and count as one neighbor")
	check(moved.to_dict(), before, "that can be tried, and changes nothing")
	check([moved.carry(5, 6), moved.cells[5], moved.home, moved.seeds_left, moved.can_help(), moved.plants_in(6).map(func(c): return c.age)], [true, null, 6, C.SEEDS_PER_NIGHT - 1, false, [0, 2]], "it takes a seed, once a night, and each keeps its age")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.cells[6], later.home, later.total()], [moved.cells[6], 6, moved.total()], "closing the game keeps both")
	moved.helpers[moved.helper] = 0
	check([moved.can_carry(6, 1), moved.can_carry(1, 6)], [false, false], "a third one has no room")
	check([moved.wished("lackey"), moved.kinds(), moved.twins()], [2, 3, []], "wishes count both")
	pair = garden(["cw w"])
	pair.cells[0]["with"] = {"k": "elder", "age": 0, "bonus": 0}
	pair.cells[1]["with"] = {"k": "elder", "age": 0, "bonus": 0}
	check([pair.kinds(), pair.twins(), pair.is_wished("magpie", "elder"), pair.is_wished("magpie", "huddle")], [3, [[0, 1]], false, true], "whichever of the two it is")
	pair.cells[1].k = "candle"
	check(pair.twins(), [[0, 1]], "two that share both kinds are one pair")
	pair.cells[1].k = "wall"
	check([pair.if_put("choir", 5, false, func(): return pair.if_put("choir", 1, false, pair.total)), pair.total()], [4 + 3 + 2 + 5 + 2, 4 + 3 + 5 + 3 + 5], "and glow adds up")
	pair.traveler = "elder"
	pair.home = 0
	later.from_dict(JSON.parse_string(JSON.stringify(pair.to_dict())))
	check(later.home, 0, "one that came along can be the second of them")
	pair.place = "wall"
	pair.last_glow = 9
	lit = {}
	Road.remember(lit, pair)
	check([lit.wall.cells.slice(0, 3), lit.wall["with"].slice(0, 3)], [["candle", "wall", ""], ["elder", "elder", ""]], "and the map keeps both")
	check([moved.if_planted(0, 6, func(): return [moved.home, moved.plants_in(6).size()]), moved.home], [[Rules.NOWHERE, 1], 6], "a seed there replaces both")
	pair = garden(["ob", " b", "gm"])
	pair.invite(["alchymist"])
	pair.cells[0].age = 3
	pair.carry(0, 1)
	check([pair.glows()[1], pair.glows()[6]], [9 + 4, 4], "a bell is still linked when it isn't alone")
	pair.cells[1] = {"k": "elder", "age": 3, "bonus": 0, "with": {"k": "choir", "age": 0, "bonus": 0}}
	check([pair.glows()[1], pair.glows()[6]], [9 + 4, 4], "whichever moved in")
	pair.cells[1] = {"k": "choir", "age": 0, "bonus": 0, "with": {"k": "elder", "age": 3, "bonus": 0}}
	pair.helpers[pair.helper] = 0
	pair.carry(6, 11)
	check([pair.glows()[10], pair.glows()[11]], [6, 2 + 6], "a Gossipvine hears both, and a Mirrorleaf doesn't copy the plant it lives with")
	pair.phase = "charm"
	pair.charm_offer = ["cornerstone"]
	pair.pick_charm(0)
	check([pair.glows()[1], pair.plants_in(1).map(func(c): return c.age)], [2 + 11, [1, 4]], "both grow older")
	pair = garden(["mlm", " c"])
	pair.invite(["alchymist"])
	pair.carry(1, 6)
	check([pair.glows()[6], pair.glows()[0]], [4 + 1, 0], "a Lanternroot doesn't lift the plant it lives with")
	pair.cells[1] = {"k": "elder", "age": 0, "bonus": 0, "with": {"k": "mirror", "age": 0, "bonus": 0}}
	check(pair.glows().slice(0, 3), [0, 3 + 2 + 5, 0], "and no Mirrorleaf copies a plot with another one in it")
	pair.cells[1] = {"k": "elder", "age": 0, "bonus": 0, "with": {"k": "candle", "age": 1, "bonus": 0}}
	pair.moons = ["harvest"]
	pair.night = 1
	check(pair.moonlit(), [0, 2, 6], "under a harvest moon both have to be new, and a bare plot is nothing")
	pair = garden(["e", "", "s"])
	pair.cells[0]["with"] = {"k": "stray", "age": 0, "bonus": 0}
	check(pair.sprouts(), [1], "a Strayberry spreads from there too")
	pair = bed(["c", "h"], ["", "B", "#^"])
	pair.cells[11] = {"k": "candle", "age": 0, "bonus": 0}
	pair.invite(["alchymist"])
	check([pair.can_carry(0, 5), pair.can_carry(5, 0), pair.can_carry(11, 6)], [true, false, false], "one can move in with an old plant, but that stays, and nothing leaves a mound")
	pair.carry(0, 5)
	later.from_dict(JSON.parse_string(JSON.stringify(pair.to_dict())))
	check([later.is_old(5), later.plants_in(5).size(), later.total()], [true, 2, pair.total()], "closing the game keeps them together")
	before = pair.to_dict()
	before.cells[5]["with"] = {"k": "gone"}
	later.from_dict(before)
	check(later.plants_in(5).size(), 1, "an unknown second plant is dropped")
	# One that digs a pond.
	moved = garden([" h", "hch", " h"])
	moved.invite(["sallow"])
	moved.traveler = "candle"
	moved.home = 6
	before = moved.to_dict()
	check([moved.glows()[1], moved.if_sent(6, moved.glows).slice(0, 12).filter(func(v): return v > 0)], [3, [7, 7, 7, 7]], "where a pond is dug, a plant is gone and all around it touch")
	check([moved.to_dict(), moved.ground], [before, Rules.PLAIN], "that can be tried, and changes nothing")
	check([moved.send(6), moved.ground[6], moved.cells[6], moved.home, moved.can_grow(6), moved.seeds_left, moved.can_help()], [true, Rules.POND, null, Rules.NOWHERE, false, C.SEEDS_PER_NIGHT - 1, false], "it takes a seed")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.ground[6], later.total(), later.can_help()], [Rules.POND, 28, false], "closing the game keeps the pond")
	later.night = 5
	check([later.can_help(), later.send(0)], [false, false], "and there is only one in a garden")
	later.place = "meadow"
	later.last_glow = 9
	lit = {}
	Road.remember(lit, later)
	check([Road.ground_of("meadow", lit)[6], Road.ground_of("meadow", {}), Road.ground_of("wall", lit)], [Rules.POND, Rules.PLAIN, "".join(C.PLACES.wall.ground)], "the map shows the pond at a lit place, and new ones as they are")
	moved = bed(["", "h  h"], ["", ".o", "^B#"])
	moved.invite(["sallow"])
	check(range(5, 13).map(moved.can_send), [true, false, true, true, true, true, false, false], "it digs in soil and mounds, but not in water, stone or under old plants")
	check([moved.glows()[5], moved.if_sent(7, moved.glows)[5]], [1 + 2, 1 + 2 * 2], "next to a pond, it makes that larger")
	check(moved.if_sent(7, func(): return moved.can_touch(2, 7)), true, "and sparks can show where")
	moved.start(3, "steady", "wall", "", ["sallow"])
	for i in 25:
		if moved.can_grow(i): moved.cells[i] = {"k": ["candle", "wall"][(i % 5 + i / 5) % 2], "age": 0, "bonus": 0}
	check([moved.if_sent(0, moved.wished.bind("brick")), moved.if_sent(0, moved.twins)], [18, [[1, 5]]], "a pond makes twins of two that touch across it")
	moved.cells[5] = {"k": "elder", "age": 0, "bonus": 0}
	moved.send(0)
	check([moved.needed("brick"), moved.grants("brick"), moved.needed("magpie")], [20, true, 9], "a garden with a pond of one's own is full with one plant less")
	moved.start(3)
	check(moved.ground, Rules.PLAIN, "the next garden starts without it")
	# One that lets you keep two charms, once.
	moved = garden(["c h"])
	moved.phase = "charm"
	moved.charm_offer = ["warm_soil", "cornerstone", "wild_mix"]
	check([moved.can_reign(), moved.pick_charm(0, 1), moved.phase], [false, false, "charm"], "without that moth, one charm is all there is")
	moved.invite(["emperor"])
	before = moved.to_dict()
	check([moved.total_with("warm_soil", "cornerstone"), moved.glows_with("warm_soil", "cornerstone")[0], moved.total_with("warm_soil", "wild_mix")], [5 + 3 + 4, 11, 5 + 3 + 4], "two can be tried together")
	check(moved.to_dict(), before, "which changes nothing")
	check([moved.can_reign(), moved.can_help(), moved.pick_charm(0, 0), moved.pick_charm(0, 3), moved.charms], [true, false, false, false, []], "they have to be two of those that are there")
	check([moved.pick_charm(2, 0), moved.charms, moved.night, moved.phase, moved.total()], [true, ["wild_mix", "warm_soil"], 2, "plant", 5 + 3 + 4], "both are kept, and the night begins")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	for again in [moved, later]:
		again.phase = "charm"
		again.charm_offer = ["cornerstone", "compost"]
		check([again.can_reign(), again.pick_charm(0, 1), again.pick_charm(0), again.charms.size()], [false, false, true, 3], "only once in a garden")
	# One that has every kind.
	moved = garden(["c"])
	moved.invite(["oldlady"])
	check([moved.choices().size(), moved.choices().has("stray")], [9, false], "there are nine kinds to choose from")
	before = moved.to_dict()
	check([moved.if_sent(1, moved.glows, "mirror")[1], moved.if_sent(1, moved.total), moved.if_sent(1, moved.total, "stray")], [4, 4, 4], "any can be tried, also one that isn't dealt yet, but only once it is chosen")
	check([moved.to_dict(), moved.send(1), moved.send(1, "stray"), moved.can_help()], [before, false, false, true], "without choosing, nothing is planted and nothing used up")
	check([moved.send(1, "mirror"), moved.cells[1], moved.seeds_left, moved.can_help(), moved.send(2, "mirror")], [true, {"k": "mirror", "age": 0, "bonus": 0}, C.SEEDS_PER_NIGHT - 1, false, false], "planting it takes a seed, once a night")
	# What sending a moth would do is what it does, everywhere.
	wrong = 0
	var sent := {}
	for p in C.PLACES:
		for who in C.MOTHS.keys().filter(func(o): return C.MOTHS[o].help in Rules.SENT):
			var s := Rules.new()
			s.start(9, "steady", p, "huddle", [who])
			s.charms = ["compost"]
			for i in 12:
				s.helpers[s.helper] = 0
				s.seeds_left = 9
				s.plant(0, s.rng.randi_range(0, 24))
				var to := s.rng.randi_range(0, 24)
				var kind: String = s.choices()[i % 9]
				var said: Array = [s.if_sent(to, s.glows, kind), s.if_sent(to, s.sprouts, kind)]
				if s.send(to, kind):
					sent[who] = sent.get(who, 0) + 1
					wrong += int(said != [s.glows(), s.sprouts()])
				else: wrong += int(said != [s.glows(), s.sprouts()])  # Nothing would happen, so nothing is promised.
	check([wrong, sent.size(), sent.values().min() > 20], [0, Rules.SENT.size(), true], "the numbers shown before a moth is sent come true at every place")
	moved.start(4, "steady", "", "", ["nothing"])
	check([moved.helper, moved.rests], ["", Rules.NOWHERE], "an unknown moth doesn't fly along")
	moved.start(4, "steady", "", "", ["magpie"])
	check([moved.helper, moved.can_help()], ["magpie", true], "a known one does, from the first night")
	moved.carry(0, 1)
	check(moved.helpers, {"magpie": 0}, "a move that isn't possible uses nothing up")
	_weeds()
	_found()
	_wild()
	# Many at once. What belongs to a plant goes with it, and what belongs to the plot stays.
	moved.start(4, "steady", "", "", ["truelove", "nobody", "magpie", ""])
	check([moved.helpers, moved.helper, moved.can_help(), moved.can_help("magpie"), moved.can_help("brick"), moved.can_help("")], [{"magpie": 0, "truelove": 0}, "", false, true, false, false], "with more than one, you turn to them first")
	moved = garden(["c e", "", "  h"])
	moved.invite(["magpie", "truelove", "ghost", "brick", "luna"])
	moved.night = 2
	moved.helper = "truelove"
	moved.carry(0, 2)
	moved.helper = "brick"
	moved.send(2)
	check([moved.glows()[0], moved.glows()[2]], [4, 9 - 3], "a thread holds on a plant with a moth on it too")
	moved.helper = "magpie"
	before = moved.to_dict()
	check([moved.if_carried(2, 24, func(): return [moved.ties, moved.rests]), moved.to_dict() == before], [[[[0, 24]], 24], true], "that can be tried, and changes nothing")
	check([moved.carry(2, 24), moved.ties, moved.rests, moved.glows()[24]], [true, [[0, 24]], 24, 6], "a plant that is moved takes its thread along, and the moth on it")
	check(moved.helpers, {"magpie": 2, "brick": 0, "luna": 0, "ghost": 0, "truelove": 2}, "each has a night of its own")
	moved.helper = "ghost"
	check([moved.can_help(), moved.if_sent(0, func(): return moved.ties), moved.send(24)], [true, [], true], "so one can help after another")
	check([moved.ties, moved.rests, moved.haunting(24)], [[], Rules.NOWHERE, 3], "with a plant go its thread and the moth on it, and its ghost stays")
	moved.helper = "luna"
	moved.send(4)
	moved.helper = "brick"
	check([moved.shining(), moved.can_help(), moved.can_help("luna"), moved.can_help("ghost")], [4, true, false, false], "a column stays lit when you turn to another")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.helpers, later.helper, later.shining(), later.haunting(24), later.to_dict() == moved.to_dict()], [moved.helpers, "brick", 4, 3, true], "closing the game keeps everyone")
	moved.helper = "ghost"
	check(moved.to_dict().helped, 2, "an older version still finds the one you turned to, and its last night")
	before = moved.to_dict()
	before.helpers["nobody"] = 1
	before.helper = "herald"
	later.from_dict(before)
	check([later.helpers, later.helper], [moved.helpers, ""], "nobody comes who isn't there")
	# Two threads can end in one plot, if two plants live there.
	moved = garden(["c c c", "", "h   o"])
	moved.invite(["alchymist", "truelove", "drinker", "magpie"])
	moved.ties = [[0, 10], [2, 14]]
	moved.cells[1] = {"k": "wall", "age": 0, "bonus": 0}
	moved.helper = "alchymist"
	check([moved.can_carry(0, 10), moved.if_carried(0, 10, func(): return [moved.ties, moved.plants_in(10).size()])], [true, [[[2, 14]], 2]], "two that are tied can move in together, wherever they are, and need no thread any more")
	moved.ties = [[0, 10], [14, 1]]
	check([moved.carry(0, 1), moved.ties, moved.glows()[1], moved.glows()[10]], [true, [[1, 10], [14, 1]], 4 + 5, 1 + 2], "of two that move in together, each keeps its thread")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check(later.ties, moved.ties, "and closing the game cuts neither")
	moved.helper = "truelove"
	check([moved.can_carry(1, 4), moved.can_carry(10, 4)], [false, false], "but neither gets another one")
	moved.helper = "magpie"
	moved.carry(1, 10)
	check(moved.ties, [[10, 1], [14, 10]], "two that trade places keep the one between them, and any other")
	moved.helper = "drinker"
	check([moved.carry(10, 20), moved.plants_in(20).map(func(c): return c.k), moved.ties.size()], [true, ["wall", "candle"], 2], "a twin of two in one plot is two in one plot, without a thread")
	moved.plant(0, 10)
	check(moved.ties, [], "a new plant cuts all of them")
	moved = garden(["hc", "h"])
	moved.invite(["alchymist", "brick"])
	moved.ties = [[0, 24], [1, 24]]
	moved.cells[24] = {"k": "wall", "age": 0, "bonus": 0, "with": {"k": "huddle", "age": 0, "bonus": 0}}
	moved.rests = 0
	moved.helper = "alchymist"
	check([moved.can_carry(0, 5), moved.can_carry(0, 1)], [false, false], "with a moth on it, a plant doesn't touch those at its sides, so it can't join them")
	moved.rests = 1
	check([moved.can_carry(1, 5), moved.carry(1, 5), moved.ties, moved.rests], [true, true, [[0, 24], [5, 24]], 5], "but those at its corners it can, and the moth goes with it")
	moved.helpers.alchymist = 0
	moved.ties = [[0, 24], [5, 24]]
	moved.rests = Rules.NOWHERE
	moved.cells[5].erase("with")
	check([moved.carry(0, 5), moved.ties], [true, [[5, 24]]], "of two threads to the same plant one is left")
	# A pond where a ghost is, and under a plant that has a thread and a moth.
	moved = garden(["ch", " o"])
	moved.invite(["sallow", "truelove", "brick"])
	moved.ghosts = [[1, "elder", 5]]
	moved.ties = [[1, 24]]
	moved.rests = 1
	moved.cells[24] = {"k": "huddle", "age": 0, "bonus": 0}
	moved.helper = "sallow"
	check([moved.send(1), moved.ties, moved.rests, moved.glows()[1], moved.glows()[24]], [true, [], Rules.NOWHERE, 5, 1], "a ghost goes on glowing over a new pond, but the plant is gone with all it had")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.haunting(1), later.total()], [5, moved.total()], "closing the game keeps it there")
	# Those that help by themselves do it whoever you turn to.
	moved.start(6, "steady", "", "candle", ["herald", "footman", "emperor", "magpie"])
	moved.helper = "magpie"
	check([moved.coming().size(), moved.can_reign()], [3, false], "the seeds are told")
	moved.phase = "charm"
	moved.charm_offer = ["compost", "harmony", "cornerstone"]
	check([moved.can_reign(), moved.pick_charm(0, 1), moved.ripe, moved.helpers.emperor], [true, true, C.MOTHS.footman.glow, 1], "two charms can be kept, and the pot is looked after")
	moved.phase = "charm"
	moved.charm_offer = ["ivy_brick", "solitude"]
	check([moved.can_reign(), moved.pick_charm(0, 1)], [false, false], "only once, with many too")
	# Everyone at every place, for whole gardens and without a plan. What is shown before is what happens, no try changes
	# anything, no thread is loose, no moth rests on nothing, and closing the game loses nothing.
	wrong = 0
	sent = {}
	for p in C.PLACES:
		for seed_value in 3:
			var s := Rules.new()
			s.start(seed_value, "gentle", p, "huddle", C.MOTHS.keys(), {"candle": "shade", "choir": "bean", "elder": "echo", "wall": "arch"} if seed_value == 2 else {})
			while s.phase != "won":
				if s.phase in ["dusk", "lost"]:
					s.phase = "dusk"
					s.last_glow = 0
					s.resolve_dusk()
					if s.phase == "lost": s.phase = "won" if s.night == C.NIGHTS else "charm"
					if s.phase == "charm" and s.charm_offer.is_empty(): s.charm_offer = C.CHARMS.keys().filter(func(c): return not s.has(c)).slice(0, 3)
				elif s.phase == "charm": s.pick_charm(0, 1 if s.can_reign() and seed_value > 0 else -1)
				else:
					var from: int = s.rng.randi_range(0, 24)
					var to: int = s.rng.randi_range(0, 24)
					var kind: String = s.choices()[s.rng.randi_range(0, 8)]
					s.helper = ([""] + s.helpers.keys())[s.rng.randi_range(0, 13)]
					var all_of := func(): return [s.glows(), s.cells, s.ties, s.rests, s.ghosts, s.home, s.ground, s.helpers, s.sprouts()].duplicate(true)
					var was: Dictionary = s.to_dict()
					var left: int = s.seeds_left
					var said := []
					var did := s.can_carry(from, to)
					if did:
						said = s.if_carried(from, to, all_of)
						wrong += int(s.to_dict() != was)
						s.carry(from, to)
					elif s.help() in Rules.SENT:
						said = s.if_sent(to, all_of, kind)
						wrong += int(s.to_dict() != was)
						did = s.send(to, kind)
					elif s.helper == "" and s.can_grow(to):
						var slot: int = [0, Rules.POT][int(s.saved != "" and from < 6)]
						if from > 20: s.save_seed(1)
						said = s.if_planted(slot, to, all_of)
						s.plant(slot, to)
					if not said.is_empty(): wrong += int(said != all_of.call())
					if did:
						sent[s.helper] = sent.get(s.helper, 0) + 1
						wrong += int(left - s.seeds_left != int(s.help() in Rules.COSTS))
				var near: Array = s._near()
				for i in 25:
					wrong += int(s._threads(i) > s.plants_in(i).size())
					for n in near[i]: wrong += int(not near[n].has(i) or n == i or near[i].count(n) > 1)
				wrong += int(s.rests >= 0 and s.cells[s.rests] == null) + int(s.home >= 0 and not s.grows(s.traveler, s.home))
				if s.phase == "won": continue
				later.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
				wrong += int(later.to_dict() != s.to_dict()) + int(later.total() != s.total())
	check([wrong, sent.size(), sent.values().min() > 20], [0, 10, true], "all of them at once keep every promise at every place: %s" % sent)
	for who in C.MOTHS:
		var where: String = C.MOTHS[who].place
		var ok_moth: bool = C.PLACES.has(where) and C.MOTHS.keys().filter(func(o): return C.MOTHS[o].place == where).size() == 1
		if C.MOTHS[who].wish == "apart": ok_moth = ok_moth and C.MOTHS[who].count == "".join(C.PLACES[where].ground).count(Rules.SOIL)
		if C.MOTHS[who].help == "bring": ok_moth = ok_moth and C.PLANTS[C.MOTHS[who].brings].night == C.NEVER
		check(ok_moth and load("res://game/art.gd").MOTH.has(who), true, "moth data: " + who)
	check(C.PLANTS.keys().filter(func(k): return not load("res://game/art.gd").HUE.has(k)), [], "every plant has a color")

	# A saved game must carry on exactly as if it had never been closed.
	var a := Rules.new()
	a.start(99)
	a.plant(0, 3)
	var b := Rules.new()
	check(b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict()))), true, "a save loads")
	for i in 3:
		a.plant(0, 10 + i)
		b.plant(0, 10 + i)
	check(JSON.stringify(b.to_dict()), JSON.stringify(a.to_dict()), "a loaded game deals the same seeds")
	check(Rules.new().from_dict({}), false, "an empty save is refused")

	# Real saves from every released version. Add one per release that changes saving. Never edit old ones.
	for name in DirAccess.get_files_at("res://tests/saves"):
		var d := Save.parse(FileAccess.get_file_as_string("res://tests/saves/" + name))
		check(d.is_empty(), false, "old save opens: " + name)
		check(d.version, int(name) if name in ["v22.json", "v25.json", "v26.json", "v27.json", "v28.json", "v29.json"] else 0, "it knows which version wrote it, since version 22: " + name)
		check(d.news, {"v27.json": 27, "v28.json": 28, "v29.json": 29}.get(name, 0), "and which news were read, since version 27: " + name)
		check(d.seeds, ["shade"] if name == "v29.json" else [], "and what was found on the road, since version 29: " + name)
		if not d.get("run", {}).is_empty():
			var g := Rules.new()
			check(g.from_dict(d.run), true, "old garden continues: " + name)
			if name == "v3.json": check(g.saved, "hermit", "the pot keeps its seed: " + name)
			if name in ["v1.json", "v3.json"]: check([g.moon(), g.target(4)], ["", int(round(C.TARGETS[3] * C.DIFFICULTY[g.difficulty].scale))], "it goes on without moons: " + name)
			if name == "v8.json": check([g.moons[3], g.moon(), g.beam], ["beam", "beam", 3], "the moons stay: " + name)
			if name in ["v1.json", "v3.json", "v8.json"]: check([g.place, g.ground, d.road], ["", Rules.PLAIN, {}], "it is a garden off the road: " + name)
			if name == "v10.json": check([g.place, g.ground.count(Rules.POND), Road.newest(d.road), Road.next(d.road)], ["pond", 2, "meadow", "wall"], "the road goes on: " + name)
			if name == "v11.json": check([g.traveler, g.home, g.glows()[13], g.glows()[14], g.saved], ["huddle", 13, 7, 5, "wall"], "what came along is still there: " + name)
			elif name == "v14.json": check([g.helper, g.can_help(), g.night, d.moths, d.helper], ["magpie", false, 2, ["magpie"], "magpie"], "the moth still flies along, and has helped tonight: " + name)
			elif name == "v12.json": check([g.cells[6].k, g.is_old(6), g.can_grow(6), g.traveler, g.home, g.total(), Road.newest(d.road)], ["choir", true, false, "candle", 0, 17, "barrows"], "the old plants are still there: " + name)
			elif name == "v15.json": check([g.traveler, g.home, g.total()], ["huddle", 13, 19], "and so does the plant that came along: " + name)
			elif name == "v16.json": check([g.traveler, g.home, g.sprouts(), g.saved, g.ripe, g.shines, g.total()], ["stray", 5, [10], "candle", 4, Rules.NOWHERE, 83], "the Strayberry goes on spreading, and the seed in the pot keeps what it gained: " + name)
			elif name == "v19.json": check([g.traveler, g.home, g.ties, g.ghosts, g.night, g.total()], ["elder", 13, [[17, 8], [12, 4], [24, 18]], [], 6, 259], "the threads still hold: " + name)
			elif name == "v19_ghost.json": check([g.traveler, g.home, g.ties, g.ghosts.size(), g.haunting(24), g.total()], ["elder", Rules.NOWHERE, [], 5, 3, 278], "the ghosts are still there: " + name)
			elif name == "v20.json": check([g.traveler, g.home, range(25).map(func(i): return g.plants_in(i).size()).count(2), g.plants_in(6).map(func(c): return c.k), g.total(), d.road.meadow["with"][0]], ["huddle", 12, 2, ["huddle", "huddle"], 395, "candle"], "plants that were joined still are: " + name)
			elif name == "v20_pond.json": check([g.traveler, g.home, g.ground.count(Rules.POND), "".join(C.PLACES.causeway.ground).count(Rules.POND), g.total(), d.road.meadow.ground.count(Rules.POND)], ["huddle", 12, 7, 6, 308, 1], "the new pond is still there: " + name)
			elif name == "v21.json": check([g.traveler, g.home, g.ghosts.size(), g.total()], ["elder", 23, 2, 236], "what the moth left is still there: " + name)
			elif name == "v21_many.json": check([g.traveler, g.home, g.rests, g.ties, g.ghosts.size(), g.ground.count(Rules.POND), range(25).map(func(i): return g.plants_in(i).size()).count(2), g.total()], ["elder", 13, 13, [[13, 16], [3, 6]], 2, 1, 2, 434], "what many moths did in one garden is still there: " + name)
			elif name == "v25.json": check([g.traveler, g.home, g.rests, g.ties, g.ghosts.size(), g.ground.count(Rules.HOUSE), g.ground.count(Rules.POND), g.total()], ["hermit", 3, 15, [[17, 21]], 2, 1, 1, 241], "the house stands, and what many moths did around it: " + name)
			elif name == "v26.json": check([g.traveler, g.home, g.ground.count(Rules.RICH), g.weeds().map(func(patch): return patch.size()), g.withering().size(), g.ghosts, g.total()], ["hermit", Rules.NOWHERE, 8, [5], 5, [[2, "hermit", 3]], 164], "the weeds are still closed in, and the soil is rich where others were: " + name)
			elif name == "v27.json": check([g.traveler, g.home, g.saved, g.weeds().size(), g.withering(), g.total()], ["huddle", Rules.IN_POT, "huddle", 4, [0], 5 + 3 + 9 - 4 * 4], "one weed is closed in, and the other three spread: " + name)
			elif name == "v28.json": check([g.traveler, g.home, g.instead, g.choices(), g.offer, g.charms, C.FOUND.keys().map(func(k): return g.cells.filter(func(c): return c != null and c.k == k).size()), g.total()], ["candle", 2, {"candle": "shade", "choir": "bean", "gossip": "echo", "elder": "arch"}, ["shade", "huddle", "hermit", "wall", "bean", "lantern", "echo", "mirror", "arch"], ["huddle", "arch", "mirror"], ["ivy_brick", "bean_poles", "long_wick"], [7, 4, 2, 1], 253], "plants from the road still grow, and are still dealt: " + name)
			elif name == "v29.json": check([g.traveler, g.home, g.prize, g.has_prize(), g.cells[13].k, g.cells[4].k, g.ground.count(Rules.RICH), g.total()], ["wall", 19, "arch", true, "arch", "hermit", 5, 203], "the wild plant is still there, where the moth put it: " + name)
			else: check([g.traveler, g.home], ["", Rules.NOWHERE], "it goes on without a plant that came along: " + name)
			if name != "v29.json": check([g.prize, g.has_prize()], ["", false], "it has no wild plant: " + name)
			if name != "v28.json": check(g.instead, {}, "it has the nine kinds of old: " + name)
			if not name.left(3) in ["v19", "v21", "v25", "v26"]: check([g.ties, g.ghosts], [[], []], "nothing is tied or haunted: " + name)
			if name == "v15.json": check([g.helper, g.rests, g.place, d.moths, d.helper], ["brick", 13, "pond", ["magpie", "brick"], "brick"], "the moth still rests on its plant: " + name)
			elif name == "v16.json": check([g.helper, g.can_help(), g.place, d.moths], ["footman", true, "well", ["magpie", "brick", "lackey", "footman"]], "the moth still looks after the pot: " + name)
			elif name.begins_with("v19"): check([g.helper, g.can_help(), g.place, d.moths], ["ghost" if "ghost" in name else "truelove", true, "bells", ["magpie", "ghost", "truelove"]], "the moth can help tonight: " + name)
			elif name.begins_with("v20"): check([g.helper, g.can_help(), g.place, d.moths], ["sallow" if "pond" in name else "alchymist", not "pond" in name, "causeway" if "pond" in name else "court", ["magpie", "alchymist", "sallow", "emperor"]], "the moth knows whether it has helped: " + name)
			elif name.begins_with("v21"): check([g.helpers, g.helper, g.can_help(), g.can_help("ghost"), g.place], [{"brick": 0, "footman": 0, "luna": 0, "ghost": 5, "truelove": 6, "alchymist": 5, "sallow": 1}, "truelove", false, true, "grove"] if "many" in name else [{"ghost": 5}, "ghost", true, true, "hill"], "each moth knows when it helped: " + name)
			elif name == "v25.json": check([g.place, g.helpers.size(), g.can_help("magpie"), g.can_help("sallow"), Road.next(d.road), Road.newest(d.road), Road.homecoming(d), Road.rests_at("brick", d)], ["home", 9, true, false, "hollow", "home", "4 moths still wait on the road.", "home"], "nine moths live at home: " + name)
			elif name == "v26.json": check([g.helper, g.can_help(), g.place, Road.ground_of("hollow", d.road).count(Rules.RICH), Road.next(d.road)], ["ghost", true, "hollow", 8, ""], "the moth can help, and the map knows the soil: " + name)
			elif name == "v28.json": check([g.helper, g.can_help(), g.place, d.moths], ["ghost", true, "hill", ["magpie", "ghost"]], "the moth can help: " + name)
			elif name == "v29.json": check([g.helper, g.can_help(), g.place, d.moths], ["magpie", true, "hollow", ["magpie"]], "the moth can help: " + name)
			elif name != "v14.json": check([g.helper, d.moths, d.helper], ["", [], ""], "and without a moth: " + name)
	check(Save.parse("{broken"), {}, "a broken save is spotted")
	_news()
	check(Save.parse('{"sound": "loud", "future": 3}').sound, true, "a wrong type falls back")
	check(int(Save.parse('{"future": 3}').future), 3, "unknown keys are kept")
	var p := "user://t_save.json"
	Save.write({"played": 1}, p)
	Save.write({"played": 2}, p)
	FileAccess.open(p, FileAccess.WRITE).store_string("junk")
	check(Save.read(p).played, 1, "a damaged save falls back to the backup")

	# Update decisions.
	for f in DirAccess.get_files_at(Packs.DIR): DirAccess.remove_absolute(Packs.DIR + f)
	var body := "pack".to_utf8_buffer()
	var sum := "pack".sha256_text()
	check(Packs.choose(1), 0, "starts with the built-in game")
	check(Packs.install(2, body, "00"), false, "a wrong checksum is refused")
	check(Packs.install(2, body, sum), true, "a good pack installs")
	check(Packs.choose(1), 2, "the new pack starts")
	Packs.healthy()
	check(Packs.wants(2, 1), false, "the same version is not fetched again")
	Packs.install(3, body, sum)
	check([Packs.choose(1), Packs.choose(1), Packs.choose(1)], [3, 3, 2], "two failed starts go back to the last good pack")
	check(Packs.wants(3, 1), false, "a bad version is not fetched again")
	check(Packs.wants(4, 1), true, "the next version is")
	Packs.healthy()
	check(Packs.choose(5), 0, "a newer APK beats an older pack")
	for f in DirAccess.get_files_at(Packs.DIR): DirAccess.remove_absolute(Packs.DIR + f)
	_updates(body, sum)

	for k in C.CHARM_NEEDS: check(C.CHARMS.has(k) and C.PLANTS.has(C.CHARM_NEEDS[k]), true, "charm data: " + k)
	# Without its last letter, because it can be more than one: Hermit Lilies.
	check(C.CHARMS.keys().filter(func(c): return C.PLANTS.keys().any(func(k): return C.CHARMS[c].text.contains(C.PLANTS[k].name.left(-1)) != (C.CHARM_NEEDS.get(c, "") == k))), [], "a charm that names a plant needs it, and no other does")
	print("%d failed" % bad)
	quit(1 if bad else 0)
