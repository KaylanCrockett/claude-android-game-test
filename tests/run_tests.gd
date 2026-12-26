extends SceneTree
## Usage: godot --headless -s tests/run_tests.gd
const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
const Save := preload("res://game/save.gd")
const Road := preload("res://game/road.gd")
const Packs := preload("res://boot/packs.gd")
var bad := 0

func check(got, want, what: String) -> void:
	var ok: bool = typeof(got) == typeof(want) and got == want
	print(("ok   " if ok else "FAIL ") + what + ("" if ok else ": got %s, wanted %s" % [got, want]))
	if not ok: bad += 1

## Letters are plants. "#" is a stone and "~" is water. Add mounds and old plants with bed().
func garden(rows: Array, charms := []) -> Object:
	var key := {"c": "candle", "h": "huddle", "e": "hermit", "w": "wall", "b": "choir", "l": "lantern", "g": "gossip", "m": "mirror", "o": "elder"}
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
	check(garden(["mm"]).total(), 0, "mirrorleaf ignores mirrors")
	check(garden(["mlc"]).glows()[0], 3, "a mirror gets the lantern's lift too")
	check(garden(["", "", "  c"], ["heartwood"]).total(), 8, "heartwood")
	check(garden(["ccccc"], ["tidy_rows"]).total(), 25, "tidy rows")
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
		var odd_ground: bool = g.length() != 25 or C.PLACES[p].ground.size() != 5 or not Array(g.split("")).all(func(c): return c == Rules.SOIL or C.GROUND.has(c) or C.OLD.has(c))
		check(not odd_ground and C.PLACES[p].to.all(func(q): return C.PLACES.has(q)), true, "place data: " + p)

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
	check([Road.waiting("meadow", fresh), Road.waiting("wall", fresh), Road.waiting("ford", fresh), Road.waiting("", fresh)], ["magpie", "brick", "", ""], "then they wait at their places")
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

	# What they do once they fly along.
	var moved := garden(["eh", " c"])
	check([moved.can_help(), moved.help(), moved.can_carry(0, 24), moved.carry(0, 24), moved.can_rest(0), moved.rest(0)], [false, "", false, false, false, false], "without a moth nothing can be moved")
	moved.helper = "magpie"
	moved.cells[0].age = 3
	moved.cells[0].bonus = 4
	moved.traveler = "hermit"
	moved.home = 0
	var before: Dictionary = moved.to_dict()
	var at_24: Array = moved.if_carried(0, 24, moved.glows)
	check([at_24[24], at_24[0], at_24[1]], [9 + 4 + more, 0, 1 + 2], "a move can be tried")
	check(moved.to_dict(), before, "and changes nothing")
	check([moved.can_carry(2, 0), moved.can_carry(0, 0), moved.can_carry(-1, 0), moved.can_carry(0, 25), moved.can_rest(0)], [false, false, false, false, false], "a bare plot has nothing to move, and there is nowhere outside")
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
	moved.helper = "magpie"
	check([moved.can_carry(1, 0), moved.can_carry(0, 1), moved.can_carry(1, 2), moved.can_carry(1, 6), moved.can_carry(1, 5), moved.can_carry(1, 7)], [false, false, false, false, true, true], "old plants stay where they are, and nothing is moved into stone or water")
	# A twin.
	moved.helper = "drinker"
	moved.traveler = "candle"
	moved.home = 1
	check([moved.can_carry(0, 5), moved.can_carry(1, 0), moved.can_carry(1, 6), moved.can_carry(5, 1)], [true, false, false, false], "a twin can be grown of an old plant too, but not on one, or in water")
	before = moved.to_dict()
	check(moved.if_carried(0, 5, moved.glows)[5], 3 + 2 * 4, "it is just as old, and can be tried")
	check(moved.to_dict(), before, "which changes nothing")
	moved.charms = ["compost"]
	moved.cells[1].bonus = 4
	check([moved.carry(1, 7), moved.cells[7].bonus, moved.cells[1].k, moved.home, moved.seeds_left, moved.offer.size()], [true, 8, "candle", 1, C.SEEDS_PER_NIGHT - 1, 3], "it takes over what was gained and compost counts, the first one stays where it is, and it takes a seed")
	check(moved.carry(1, 5), false, "once a night as well")
	moved.helped = 0
	moved.seeds_left = 1
	check([moved.carry(0, 1), moved.home, moved.phase], [true, Rules.NOWHERE, "dusk"], "with the last seed the night ends, and what came along can be lost to it")
	# A moth on a plant.
	moved = garden(["", " heh", "  c", " h h", "h"])
	moved.helper = "brick"
	check([moved.rests, moved.can_rest(6), moved.can_rest(0), moved.can_carry(6, 7), moved.glows()[6], moved.glows()[7]], [Rules.NOWHERE, true, false, false, 3, 0], "a moth can rest on a plant, and moves no plants")
	before = moved.to_dict()
	check([moved.if_rested(12, moved.glows).slice(6, 9), moved.if_rested(7, moved.glows)[7], moved.if_rested(7, moved.glows)[12]], [[5, 3, 5], 9, 4], "the plant under it touches at the corners and not the sides, and they touch it")
	check(moved.to_dict(), before, "trying it changes nothing")
	check([moved.rest(12), moved.rests, moved.can_rest(12), moved.can_carry(12, 7), moved.can_carry(7, 12)], [true, 12, false, true, false], "it rests there until it is moved, and only from there")
	check(moved.glows(), moved.if_rested(12, moved.glows), "and the numbers come true")
	later.from_dict(JSON.parse_string(JSON.stringify(moved.to_dict())))
	check([later.rests, later.total()], [12, moved.total()], "closing the game keeps it there")
	check([moved.carry(12, 7), moved.rests, moved.can_help(), moved.carry(7, 20), moved.seeds_left], [true, 7, true, true, C.SEEDS_PER_NIGHT], "it can move any time, for nothing")
	moved.moons = ["wide"]
	moved.rest(12)
	check(moved.glows()[7], 9 - 2 * 3, "under a wide moon it still leaves out the sides")
	moved.moons = []
	moved.plant(0, 12)
	check(moved.rests, 12, "a plant that replaces the one under it takes its place")
	before = moved.to_dict()
	before.cells[12] = null
	later.from_dict(before)
	check(later.rests, Rules.NOWHERE, "a save that says it rests on nothing is put right")
	before.merge({"helper": "magpie", "cells": moved.to_dict().cells}, true)
	later.from_dict(before)
	check(later.rests, Rules.NOWHERE, "nor does another moth rest there")
	# At the water: a plant beside it no longer touches those across, one at its corner does.
	var shore := garden(["  h", " h~h", "h h"])
	shore.helper = "brick"
	check(shore.glows().slice(0, 13).filter(func(v): return v > 0), [7, 7, 7, 1, 7], "four around a pond")
	check(shore.if_rested(6, shore.glows).slice(0, 13).filter(func(v): return v > 0), [7, 7, 5, 3, 7], "one with a moth on it touches what is at its corners")
	check(shore.if_rested(10, shore.glows).slice(0, 13).filter(func(v): return v > 0), [7, 9, 7, 3, 7], "one that isn't at the water gets no closer to it")
	shore.cells[1] = {"k": "huddle", "age": 0, "bonus": 0}
	check([shore.glows()[1], shore.if_rested(1, shore.glows)[1], shore.if_rested(1, shore.glows)[12]], [5, 9, 9], "but at its corner it touches everyone around it")
	# Nobody is touched by someone it doesn't touch, wherever the moth rests.
	wrong = 0
	for p in C.PLACES:
		for m2 in ["", "wide"]:
			var s := Rules.new()
			s.start(3, "steady", p, "", "brick")
			s.moons = [m2]
			for i in 25:
				if not s.can_grow(i) and not s.is_old(i): continue
				s.rests = i
				var near := s._near()
				for a in 25:
					for n in near[a]: wrong += int(not near[n].has(a) or n == a or near[a].count(n) > 1)
	check(wrong, 0, "touching always goes both ways")
	moved.start(4, "steady", "", "", "nothing")
	check([moved.helper, moved.rests], ["", Rules.NOWHERE], "an unknown moth doesn't fly along")
	moved.start(4, "steady", "", "", "magpie")
	check([moved.helper, moved.can_help()], ["magpie", true], "a known one does, from the first night")
	moved.carry(0, 1)
	check(moved.helped, 0, "a move that isn't possible uses nothing up")
	for who in C.MOTHS:
		var where: String = C.MOTHS[who].place
		var ok_moth: bool = C.PLACES.has(where) and C.MOTHS.keys().filter(func(o): return C.MOTHS[o].place == where).size() == 1
		if C.MOTHS[who].wish == "apart": ok_moth = ok_moth and C.MOTHS[who].count == "".join(C.PLACES[where].ground).count(Rules.SOIL)
		check(ok_moth and load("res://game/art.gd").MOTH.has(who), true, "moth data: " + who)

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
			else: check([g.traveler, g.home], ["", Rules.NOWHERE], "it goes on without a plant that came along: " + name)
			if name == "v15.json": check([g.helper, g.rests, g.place, d.moths, d.helper], ["brick", 13, "pond", ["magpie", "brick"], "brick"], "the moth still rests on its plant: " + name)
			elif name != "v14.json": check([g.helper, d.moths, d.helper], ["", [], ""], "and without a moth: " + name)
	check(Save.parse("{broken"), {}, "a broken save is spotted")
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

	for k in C.CHARM_NEEDS: check(C.CHARMS.has(k) and C.PLANTS.has(C.CHARM_NEEDS[k]), true, "charm data: " + k)
	print("%d failed" % bad)
	quit(1 if bad else 0)
