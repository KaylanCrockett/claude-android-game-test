extends SceneTree
## Bots play full games. Usage: godot --headless -s tests/bots.gd -- [games]
const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
## How much more often a bot that loves one kind may win on Steady than the greedy one, in percent.
const LOVE := 15
## Of all games on Steady at a moth's place, how many end won and with its wish granted: at least the first for
## a bot that wants it, at most the second for the greedy one. The same goes for keeping a wild plant to the end.
## And how much more often a moth's help may win.
const WISH := [30, 10]
const HELP := [5, 30]
## Allowed win rates on Steady at the place where all moths help: with as few as open it, and with everyone.
const HOME := {"with 5": [10, 40], "with 13": [75, 99]}
## Where weeds grow, how much more often a bot that closes them in has to win than one that doesn't care.
const CARE := 15
## Bots with everyone take ten times as long as others, and don't need as many games to show that they nearly always win.
## Nor do those that only have to show that a trick doesn't work.
const FEWER := {"with 13": 0.4, "loves": 0.5}
## How much more often a bot may win with a plant from the road in place of its weakest one, at least and at most.
## And how much more often with a Nightshade where little touches than where all does, because no plant should be best everywhere.
const FOUND := [0, 30]
const GROUND := 10
## The kinds that bots leave behind for what they found on the road, in this order.
const LEFT := ["candle", "choir", "elder"]
## Allowed win rates for the greedy bot, in percent. Change with a reason in JOURNAL.md.
const FAIR := {"gentle": [80, 100], "steady": [45, 90], "wild": [15, 70]}

## Helps that are weighed against the best seed first. Some of them are kept for the end of the night, when much is planted.
const WEIGHED := ["sow", "tie", "join", "bring", "choose", "shine", "haunt", "dig"]
const LATE := ["sow", "tie", "join", "bring", "choose", "haunt"]

## Best seed and plot right now: [glow, slot, plot]. "loves" is a kind it likes better than it should,
## and "wants" a moth whose wish it tries to grant, more so toward the end, or a wild plant that it never digs up.
static func _best(r: Object, slots: Array, dice: RandomNumberGenerator, loves := "", wants := "", cares := true) -> Array:
	return _ranked(r, slots, dice, loves, wants, 1, cares)[0]

## Weeds do their harm tomorrow. So every bare plot beside a patch of them counts against a garden tonight, and a patch without one for it.
static func _fence(r: Object) -> float:
	var worth := 0.0
	for patch in r.weeds():
		var bare: int = r.room_for(patch).size()
		worth += 9.0 if bare == 0 else -3.0 * bare
	return worth

## The best few of them, the very best first.
static func _ranked(r: Object, slots: Array, dice: RandomNumberGenerator, loves: String, wants: String, n: int, cares := true) -> Array:
	var top := []
	# But at the end of a night, enough for tonight comes first.
	var fences: bool = cares and r.night < C.NIGHTS and not r.weeds().is_empty() and (r.seeds_left > 2 or r.total() >= r.target())
	var eager: float = 6.0 * (3.0 if r.night == C.NIGHTS else 0.4 + 0.1 * r.night)
	var keeps := wants if C.FOUND.has(wants) else ""
	if keeps != "": wants = ""
	# A plant from a certain night can't be made up for later, and one in a certain plot not anywhere else, so each one counts more.
	if wants != "" and C.MOTHS[wants].wish in ["first", "moonlit", "corners", "line"]: eager *= 2
	var worth := func() -> float: return r.total() + (0.0 if wants == "" else eager * mini(C.MOTHS[wants].count, r.wished(wants))) + (_fence(r) if fences else 0.0)
	for s in slots:
		# A plant that came along is worth more the sooner it grows.
		var more := (4 if r.comes_along(s) else 0) + (8 if r.seed_in(s) == loves else 0)
		for p in 25:
			if not r.can_grow(p) or (keeps != "" and r.grows(keeps, p)): continue
			# Prefer empty plots a little, as a person would.
			var v: float = r.if_planted(s, p, worth) + (0.5 if r.cells[p] == null else 0.0) + dice.randf() * 0.1 + more
			if top.size() < n or v > top[-1][0]:
				var at := 0
				while at < top.size() and top[at][0] >= v: at += 1
				top.insert(at, [v, s, p])
				if top.size() > n: top.pop_back()
	return top

## Knows which seeds come next, and looks for the best two moves in a row among the best few now.
static func _best_of_two(r: Object, slots: Array, dice: RandomNumberGenerator) -> Array:
	var next: Array = r.coming()
	if next.is_empty(): return _best(r, slots, dice)
	var b := []
	var most := -1.0
	for m in _ranked(r, slots, dice, "", "", 5):
		var v: float = r.if_planted(m[1], m[2], func():
			var best := 0
			for k in next:
				for p in 25:
					if r.can_grow(p): best = maxi(best, r.preview(k, p))
			return best)
		if v > most:
			most = v
			b = m
	return b

## Leaves the best seed that isn't planted now in the pot overnight, where it gains glow.
static func _keep_one(r: Object, slot: int, dice: RandomNumberGenerator) -> int:
	if r.who("keep") == "" or r.seeds_left > 1 or r.night == C.NIGHTS or r.saved != "" or r.offer.size() < 2: return slot
	var kind: String = r.seed_in(slot)
	r.save_seed(_best(r, range(r.offer.size()).filter(func(s): return s != slot), dice)[1])
	return r.offer.find(kind)

## The greedy move, but another seed goes in the pot first if it would be worth a lot next turn.
static func _save_and_plant(r: Object, dice: RandomNumberGenerator) -> void:
	var slots := range(r.offer.size())
	if r.saved != "": slots.append(Rules.POT)
	var now := _best(r, slots, dice)
	if r.saved == "" and r.offer.size() > 1:
		var kind: String = r.offer[now[1]]
		var old = r.cells[now[2]]
		r.cells[now[2]] = r._make(kind, now[2])
		slots.erase(now[1])
		var next := _best(r, slots, dice)
		r.cells[now[2]] = old
		if next[0] - now[0] >= 10:
			r.save_seed(next[1])
			now[1] = r.offer.find(kind)
	r.plant(now[1], now[2])

## Lets the moth it turned to do what adds the most glow. One that takes a seed has to beat the best seed for it.
static func _get_help(r: Object, seed_glow: float) -> bool:
	if not r.can_help(): return false
	# With one, that is before the last seed of the night. With more, there has to be time for all.
	if r.help() in LATE and r.seeds_left > r.helpers.keys().filter(func(m): return r.can_help(m) and C.MOTHS[m].help in LATE).size(): return false
	var least: float = r.total()
	match r.help():
		"trade":
			if r.seeds_left > 1: return false
		"sow", "tie", "join": least = seed_glow
		"rest":
			var best := -1
			for i in 25:
				if not r.can_send(i): continue
				var v: int = r.if_sent(i, r.total)
				if v > least or (r.rests < 0 and best < 0):
					least = v
					best = i
			if best >= 0: r.send(best)
			return false
		"bring":
			var best := -1
			for i in 25:
				if not r.can_send(i): continue
				# It pays for itself later, if it has room.
				var v: float = r.if_sent(i, r.total) + (6 if r.cells[i] == null and r.night < C.NIGHTS else 0)
				if v > maxf(least, seed_glow):
					seed_glow = v
					best = i
			return r.send(best)
		"choose":
			var best := []
			for k in r.choices():
				for i in 25:
					if not r.can_send(i): continue
					var v: int = r.if_sent(i, r.total, k)
					if v > seed_glow:
						seed_glow = v
						best = [i, k]
			return not best.is_empty() and r.send(best[0], best[1])
		"haunt":
			# Something new has to grow in its plot at once, or little is won.
			var best := -1
			for i in 25:
				if not r.can_send(i): continue
				var v: float = r.if_sent(i, func(): return r.offer.map(func(k): return r.preview(k, i)).max())
				if v > seed_glow:
					seed_glow = v
					best = i
			return r.send(best)
		"dig":
			# At once, and where the most plots get to touch each other. With many moths there is no seed to spare on the first night.
			if r.helpers.size() > 1 and r.night == 1: return false
			var best := []
			for i in 25:
				if not r.can_send(i): continue
				var touching: int = r.if_sent(i, func(): return r._near_lists[0].reduce(func(sum, near): return sum + near.size(), 0))
				if best.is_empty() or touching > best[0]: best = [touching, i]
			return r.send(best[1])
		"shine":
			# Once in a garden: on the last night, or before that if the night would be lost without it.
			if r.seeds_left > 1 or (r.night < C.NIGHTS and seed_glow >= r.target()): return false
			var best: Array = range(r.SIZE).map(func(i): return [r.if_sent(i, r.total), i]).max()
			if r.night == C.NIGHTS or best[0] + 9 >= r.target(): r.send(best[1])
			return false
	var b := []
	for i in 25:
		for k in 25:
			if not r.can_carry(i, k): continue
			if k < i and r.help() in ["trade", "tie"] and r.cells[k] != null: continue  # Tried the other way around.
			var v: int = r.if_carried(i, k, r.total)
			if v > least:
				least = v
				b = [i, k]
	if b.is_empty(): return false
	r.carry(b[0], b[1])
	return r.help() in Rules.COSTS

## The moth a kind of bot is about, as in "wants magpie" and "with magpie", or the plant, as in "wants shade" for the wild one
## that stands in its garden, and "meets shade" for a bot that doesn't care about it. "" for the others.
static func _moth(kind: String) -> String:
	return kind.get_slice(" ", 1) if " " in kind else ""

## What was found on the road and is dealt to a kind of bot: as in "found shade" and "loves shade", or many as in "found shade bean".
## The first of them is dealt in place of the first in LEFT, and so on.
static func _swaps(kind: String) -> Dictionary:
	var out := {}
	if kind.get_slice(" ", 0) in ["found", "loves"]:
		for k in kind.split(" ").slice(1): out[LEFT[out.size()]] = k
	return out

## The moths that help a kind of bot: as in "with magpie" or "with magpie luna", or as many as in "with 6", others in every game.
static func _company(kind: String, seed_value: int) -> Array:
	if not kind.begins_with("with"): return []
	if not _moth(kind).is_valid_int(): return kind.split(" ").slice(1)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 13 + 5
	var all := C.MOTHS.keys()
	return range(int(_moth(kind))).map(func(_i): return all.pop_at(dice.randi_range(0, all.size() - 1)))

## Every moth that helps gets a turn. True if one took a seed or a plant, so what is best has to be looked for again.
static func _get_helps(r: Object, weighed: bool, seed_glow: float) -> bool:
	for m in r.helpers:
		r.helper = m
		if (r.help() in WEIGHED) == weighed and _get_help(r, seed_glow): return true
	return false

## At a place on the road, every kind of plant comes along in turn. The road starts without one.
static func play(seed_value: int, level: String, kind: String, place := "") -> Object:
	var r := Rules.new()
	var kinds: Array = C.PLANTS.keys().filter(func(k): return C.PLANTS[k].night <= C.NIGHTS)
	var along: String = kinds[seed_value % kinds.size()] if place != "" and place != C.PLACES.keys()[0] else ""
	r.start(seed_value, level, place, along, _company(kind, seed_value), _swaps(kind), _moth(kind) if kind.get_slice(" ", 0) in ["meets", "wants"] else "")
	var loves := "choir" if kind == "bells" else _moth(kind) if kind.begins_with("loves") else ""
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 7 + 3
	var steps := 0
	while not r.phase in ["won", "lost"]:
		steps += 1
		if steps > 200:
			r.phase = "stuck"
			return r
		if r.phase == "dusk":
			r.resolve_dusk()
		elif r.phase == "charm":
			var slot := dice.randi_range(0, r.charm_offer.size() - 1)
			r.pick_charm(slot, (slot + 1) % r.charm_offer.size() if r.can_reign() else -1)
		elif kind == "saver":
			_save_and_plant(r, dice)
		else:
			_get_helps(r, false, 0)
			var slot := dice.randi_range(0, r.offer.size() - 1)
			var plot := dice.randi_range(0, 24)
			while not r.can_grow(plot): plot = dice.randi_range(0, 24)
			if kind != "random":
				var slots := range(r.offer.size()) + ([Rules.POT] if r.comes_along(Rules.POT) or (r.who("keep") != "" and r.saved != "") else [])
				var b := _best_of_two(r, slots, dice) if r.who("tell") != "" else _best(r, slots, dice, loves, _moth(kind) if kind.begins_with("wants") else "", kind != "careless")
				slot = _keep_one(r, b[1], dice)
				plot = b[2]
				if _get_helps(r, true, b[0]): continue
			r.plant(slot, plot)
	return r

## Every level with every bot, then every place on the road: about as hard as plain ground.
## The first place is plain ground. Then the moths: a bot that wants the wish, and bots with the help.
static func _groups() -> Array:
	var out := []
	for level in C.DIFFICULTY:
		for kind in ["random", "greedy"] + ([] if level == "gentle" else ["saver"]): out.append([level, kind, ""])
	out.append(["steady", "bells", ""])
	for k in C.FOUND: out.append_array([["steady", "found " + k, ""], ["steady", "loves " + k, ""]])
	for place in ["hill", "pools"]: out.append(["steady", "found shade", place])
	for k in C.FOUND: out.append_array([["steady", "meets " + k, C.FOUND[k].place], ["steady", "wants " + k, C.FOUND[k].place]])
	for place in C.PLACES.keys().slice(1):
		for kind in HOME if C.PLACES[place].has("moths") else ["greedy"]: out.append(["steady", kind, place])
		if "".join(C.PLACES[place].ground).contains(Rules.WEEDY): out.append(["steady", "careless", place])
	for m in C.MOTHS:
		out.append_array([["steady", "wants " + m, C.MOTHS[m].place], ["steady", "with " + m, ""], ["wild", "with " + m, ""]])
	return out

static func _games(kind: String, games: int) -> int:
	return ceili(games * FEWER.get(kind, FEWER.get(kind.get_slice(" ", 0), 1.0)))

## Plays every nth game and writes down how each one ended.
func _play_share(games: int, first: int, n: int, path: String) -> void:
	var out := _groups().map(func(g):
		return range(first, _games(g[1], games), n).map(func(i):
			var r := play(i + 1, g[0], g[1], g[2])
			return {"phase": r.phase, "night": r.night, "charms": r.charms, "granted": C.MOTHS.keys().filter(func(m): return r.phase == "won" and r.grants(m)) + [r.found()]}))
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(out))

## Shares the games out over the processor, and returns the ends of all games for each group.
## Never use threads here: Godot 4.4 reads every const array through one shared slot, so threads
## get each other's numbers and can crash.
func _play_all(games: int) -> Array:
	var n := OS.get_processor_count()
	var paths := range(n).map(func(i): return ProjectSettings.globalize_path("user://bots_%d.json" % i))
	for p in paths:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	var jobs := range(n).map(func(i):
		return OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", paths[i] + ".log", "-s", "tests/bots.gd", "--", str(games), str(i), str(n), paths[i]]))
	while jobs.any(func(j): return OS.is_process_running(j)): OS.delay_msec(100)
	var all := _groups().map(func(_g): return [])
	for p in paths:
		var share = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
		if not share is Array: return []
		for g in all.size(): all[g].append_array(share[g])
	return all

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 300
	quit(1)  # Holds if an error stops this function before its end. Otherwise it would hang.
	if args.size() == 4:
		_play_share(games, int(args[1]), int(args[2]), args[3])
		return
	var all := _play_all(games)
	if all.is_empty() or range(all.size()).any(func(i): return all[i].size() != _games(_groups()[i][1], games) or all[i].any(func(r): return not (r is Dictionary and r.phase in ["won", "lost"]))):
		print("FAIL some games were never finished")
		return
	var bad := false
	var hard_wins := {}
	var steady := {}
	var wild := {}
	var by_accident := {}
	var before := {}  # Place -> how often the bot before won there. The careless one comes right after the greedy one.
	for i in all.size():
		var level: String = _groups()[i][0]
		var kind: String = _groups()[i][1]
		var place: String = _groups()[i][2]
		var wins := 0
		var ends := {}
		var with := {}
		for r in all[i]:
			var won: bool = r.phase == "won"
			wins += int(won)
			if not won: ends[int(r.night)] = ends.get(int(r.night), 0) + 1
			for c in r.charms:
				var w = with.get(c, [0, 0])
				with[c] = [w[0] + int(won), w[1] + 1]
		var rate: int = 100 * wins / all[i].size()
		var moth := _moth(kind)
		print("%s %s%s: %d%% won, lost on night %s" % [level, kind, " at " + C.PLACES[place].name if place != "" else "", rate, ends])
		if kind == "careless" and rate > before[place] - CARE:
			print("FAIL closing the weeds in should win more often than leaving them be")
			bad = true
		before[place] = rate
		if kind == "found shade" and place == "pools" and rate > before.hill - GROUND:
			print("FAIL a Nightshade should be worth more where little touches")
			bad = true
		if place == "": (steady if level == "steady" else wild)[kind] = rate
		if level == "steady" and kind == "greedy":
			# The first place is plain ground.
			for m in C.MOTHS:
				if C.MOTHS[m].place == (place if place != "" else C.PLACES.keys()[0]): by_accident[m] = 100 * all[i].filter(func(r): return m in r.granted).size() / games
		if kind == "bells" and rate > steady.greedy + LOVE:
			print("FAIL bells alone should not beat every other garden")
			bad = true
		if kind.begins_with("loves") and rate > steady["found " + moth] + LOVE:
			print("FAIL one kind alone should not beat every other garden")
			bad = true
		if kind.begins_with("found") and place == "" and (rate < steady.greedy + FOUND[0] or rate > steady.greedy + FOUND[1]):
			print("FAIL this should be won %s%% more often than without it" % [FOUND])
			bad = true
		if kind.begins_with("meets"): by_accident[moth] = 100 * all[i].filter(func(r): return moth in r.granted).size() / games
		if (kind == "greedy" or kind.begins_with("meets")) and (rate < FAIR[level][0] or rate > FAIR[level][1]):
			print("FAIL this should be won %s%% of the time" % [FAIR[level]])
			bad = true
		if kind.begins_with("wants"):
			var granted: int = 100 * all[i].filter(func(r): return moth in r.granted).size() / games
			print("   %d%% won and %s, and by accident %d%%" % [granted, "granted " + C.MOTHS[moth].wants if C.MOTHS.has(moth) else "kept the wild " + C.PLANTS[moth].name, by_accident[moth]])
			if granted < WISH[0] or by_accident[moth] > WISH[1]:
				print("FAIL a wish should come true for those who want it, and only for them, and so should keeping a wild plant")
				bad = true
		if place != "" and HOME.has(kind) and (rate < HOME[kind][0] or rate > HOME[kind][1]):
			print("FAIL this should be won %s%% of the time" % [HOME[kind]])
			bad = true
		if place == "" and kind.begins_with("with"):
			var more: int = rate - (steady if level == "steady" else wild).greedy
			if more < HELP[0] or more > HELP[1]:
				print("FAIL a moth should help by %s%%, but this is %d%%" % [HELP, more])
				bad = true
		if kind == "random" and rate > 10:
			print("FAIL random play should not win")
			bad = true
		if place != "": continue
		if level != "gentle" and kind in ["random", "greedy", "saver"]: hard_wins[kind] = hard_wins.get(kind, 0) + wins
		if kind == "greedy" and level == "steady":
			var names := with.keys()
			names.sort_custom(func(a, b): return float(with[a][0]) / with[a][1] > float(with[b][0]) / with[b][1])
			for c in names: print("   with %-13s %3d%% of %d" % [c, 100 * with[c][0] / with[c][1], with[c][1]])
	print("Steady and Wild together: %s" % hard_wins)
	if hard_wins.saver <= hard_wins.greedy:
		print("FAIL saving a seed should win more often than never saving")
		bad = true
	quit(1 if bad else 0)
