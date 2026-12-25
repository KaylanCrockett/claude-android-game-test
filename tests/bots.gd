extends SceneTree
## Bots play full games. Usage: godot --headless -s tests/bots.gd -- [games]
const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
## Allowed win rates for the greedy bot, in percent. Change with a reason in JOURNAL.md.
const FAIR := {"gentle": [80, 100], "steady": [45, 90], "wild": [15, 70]}

static func play(seed_value: int, level: String, kind: String) -> Object:
	var r := Rules.new()
	r.start(seed_value, level)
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
		else:
			var slot := dice.randi_range(0, r.offer.size() - 1)
			var plot := dice.randi_range(0, 24)
			if kind == "greedy":
				var best := -1.0
				for s in r.offer.size():
					for p in 25:
						# Prefer empty plots a little, as a person would.
						var v := r.preview(r.offer[s], p) + (0.5 if r.cells[p] == null else 0.0) + dice.randf() * 0.1
						if v > best:
							best = v
							slot = s
							plot = p
			r.plant(slot, plot)
	return r

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 300
	var bad := false
	for level in C.DIFFICULTY:
		for kind in ["random", "greedy"]:
			var wins := 0
			var ends := {}
			var glow := []
			glow.resize(8); glow.fill(0)
			var with := {}
			for g in games:
				var r = play(g + 1, level, kind)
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
			if kind == "random" and rate > 10:
				print("FAIL random play should not win")
				bad = true
			if kind == "greedy" and level == "steady":
				var names := with.keys()
				names.sort_custom(func(a, b): return float(with[a][0]) / with[a][1] > float(with[b][0]) / with[b][1])
				for c in names: print("   with %-13s %3d%% of %d" % [c, 100 * with[c][0] / with[c][1], with[c][1]])
	quit(1 if bad else 0)
