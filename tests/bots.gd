extends SceneTree
## Bots play full games. Usage: godot --headless -s tests/bots.gd -- [games]
const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
## Allowed win rates for the greedy bot, in percent. Change with a reason in JOURNAL.md.
const FAIR := {"gentle": [80, 100], "steady": [45, 90], "wild": [15, 70]}

## Best seed and plot right now: [glow, slot, plot].
static func _best(r: Object, slots: Array, dice: RandomNumberGenerator) -> Array:
	var b := [-1.0, 0, 0]
	for s in slots:
		for p in 25:
			if not r.can_grow(p): continue
			# Prefer empty plots a little, as a person would.
			var v: float = r.preview(r.seed_in(s), p) + (0.5 if r.cells[p] == null else 0.0) + dice.randf() * 0.1
			if v > b[0]: b = [v, s, p]
	return b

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

static func play(seed_value: int, level: String, kind: String, place := "") -> Object:
	var r := Rules.new()
	r.start(seed_value, level, place)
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
			r.pick_charm(dice.randi_range(0, r.charm_offer.size() - 1))
		elif kind == "saver":
			_save_and_plant(r, dice)
		else:
			var slot := dice.randi_range(0, r.offer.size() - 1)
			var plot := dice.randi_range(0, 24)
			while not r.can_grow(plot): plot = dice.randi_range(0, 24)
			if kind == "greedy":
				var b := _best(r, range(r.offer.size()), dice)
				slot = b[1]
				plot = b[2]
			r.plant(slot, plot)
	return r

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 300
	var bad := false
	var hard_wins := {}
	for level in C.DIFFICULTY:
		for kind in ["random", "greedy"] + ([] if level == "gentle" else ["saver"]):
			var wins := 0
			var ends := {}
			var glow := []
			glow.resize(8); glow.fill(0)
			var with := {}
			# Every game has its own dice, so sharing them out over the processor changes nothing.
			var played := []
			played.resize(games)
			var all := WorkerThreadPool.add_group_task(func(g): played[g] = play(g + 1, level, kind), games, -1, true)
			WorkerThreadPool.wait_for_group_task_completion(all)
			for r in played:
				if r.phase == "stuck": bad = true
				var won: bool = r.phase == "won"
				wins += int(won)
				if not won: ends[r.night] = ends.get(r.night, 0) + 1
				for c in r.charms:
					var w = with.get(c, [0, 0])
					with[c] = [w[0] + int(won), w[1] + 1]
			print("%s %s: %d%% won, lost on night %s" % [level, kind, 100 * wins / games, ends])
			var rate := 100 * wins / games
			if kind == "greedy" and (rate < FAIR[level][0] or rate > FAIR[level][1]):
				print("FAIL %s should be won %s%% of the time" % [level, FAIR[level]])
				bad = true
			if level != "gentle": hard_wins[kind] = hard_wins.get(kind, 0) + wins
			if kind == "random" and rate > 10:
				print("FAIL random play should not win")
				bad = true
			if kind == "greedy" and level == "steady":
				var names := with.keys()
				names.sort_custom(func(a, b): return float(with[a][0]) / with[a][1] > float(with[b][0]) / with[b][1])
				for c in names: print("   with %-13s %3d%% of %d" % [c, 100 * with[c][0] / with[c][1], with[c][1]])
	# Every place on the road should be about as hard as plain ground. The first one is plain ground.
	for place in C.PLACES.keys().slice(1):
		var played := []
		played.resize(games)
		var all := WorkerThreadPool.add_group_task(func(g): played[g] = play(g + 1, "steady", "greedy", place), games, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(all)
		var ends := {}
		for r in played:
			if r.phase != "won": ends[r.night] = ends.get(r.night, 0) + 1
			if r.phase == "stuck": bad = true
		var rate := 100 * played.filter(func(r): return r.phase == "won").size() / games
		print("steady greedy at %s: %d%% won, lost on night %s" % [C.PLACES[place].name, rate, ends])
		if rate < FAIR.steady[0] or rate > FAIR.steady[1]:
			print("FAIL it should be won %s%% of the time" % [FAIR.steady])
			bad = true
	print("Steady and Wild together: %s" % hard_wins)
	if hard_wins.saver <= hard_wins.greedy:
		print("FAIL saving a seed should win more often than never saving")
		bad = true
	quit(1 if bad else 0)
