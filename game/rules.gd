extends RefCounted
## The whole game with no graphics. Bots, tests and the screen all use this.

const C := preload("res://game/content.gd")
const SIZE := 5
const CELLS := SIZE * SIZE
const MIDDLE := 12
const POT := 9                 # Stands for the saved seed wherever a slot in the offer is asked for.
const MOTH := 8                # And this for the moth you turned to, when it is picked up like a seed.
const SENT := ["rest", "bring", "choose", "shine", "haunt", "dig"]   # Ways to help where the moth itself is sent to a plot.
const ALWAYS := ["rest", "tell", "keep"]   # And those that never run out.
const ONCE := ["shine", "dig", "reign"]    # Or work only once in a garden.
const COSTS := ["sow", "tie", "join", "bring", "choose", "dig"]   # And those that take one of the night's seeds.
const NOWHERE := -1            # Where the traveler can be, other than on a plot.
const IN_POT := -2
const SOIL := "."
const STONE := "#"
const POND := "o"
const MOUND := "^"
const HOUSE := "H"
const RICH := "+"              # Where a weed withered.
const WEEDY := "w"             # Only in PLACES: soil with a weed on it when the garden starts.
const PLAIN := "........................."
## Every row and column.
static var LINES := range(SIZE).map(func(y): return range(y * SIZE, y * SIZE + SIZE)) + range(SIZE).map(func(x): return range(x, CELLS, SIZE))
static var _laid := {}         # Ground -> what never changes on it, see _known.

## null, or {"k": kind, "age": nights lived, "bonus": int}. If a moth joined two plants, "with" is the second one.
var cells: Array = _bare()
var night := 1
var seeds_left := 0
var offer: Array = []
var saved := ""                # One seed kept in the pot for later, or "".
var traveler := ""             # The kind of the plant that came along from another garden, or "".
var home := NOWHERE            # The plot where it grows, IN_POT at first, or NOWHERE once it is dug up.
var helpers := {}              # Every moth that helps in this garden, and the last night it did something: keys of C.MOTHS.
var helper := ""               # The one of them you turned to, or "". What you drag, you drag its way.
var rests := NOWHERE           # The plot of the plant a moth rests on.
var shines := NOWHERE          # The column a moth lit up in the night it helped.
var ripe := 0                  # What the seed in the pot has gained there.
var ties: Array = []           # Every two plots whose plants a moth tied together, for as long as both live.
var ghosts: Array = []         # What is left of plants a moth took away: [plot, kind, glow].
var charms: Array = []
var charm_offer: Array = []
var phase := "plant"           # plant, dusk, charm, won, lost
var difficulty := "steady"
var last_glow := 0
var moons: Array = []          # One for each night: a key of C.MOONS, or "". Empty in gardens from before version 8.
var beam := 0                  # The column the moonbeam falls on.
var instead := {}              # Kinds that stayed behind, and the one from the road that is dealt in place of each, see choices.
var prize := ""                # The kind of the wild plant that stood here when the garden started, or "". See found.
var place := ""                # A key of C.PLACES, or "" for a garden that isn't on the road.
var ground := PLAIN            # One letter for each plot. Kept in the save, so a place can change later.
var _near_lists: Array = _known(PLAIN)[0]   # These two are for this ground.
var _edges: Array = _known(PLAIN)[1]
var _look := 0                 # Another night, while its moon is tried on the garden.
var rng := RandomNumberGenerator.new()

func start(seed_value: int, level := "steady", where := "", along := "", moths := [], swaps := {}, wild := "") -> void:
	rng.seed = seed_value
	_choose_nine(swaps)
	difficulty = level if C.DIFFICULTY.has(level) else "steady"
	place = where if C.PLACES.has(where) else ""
	var land := "".join(C.PLACES[place].ground) if place != "" else PLAIN
	_lay(land.replace(WEEDY, SOIL))
	cells = range(CELLS).map(old_plant)
	for i in CELLS:
		if land[i] == WEEDY: cells[i] = _fresh(C.WEED)
	prize = wild if C.FOUND.has(wild) and C.FOUND[wild].place == place else ""
	if prize != "": cells[C.FOUND[prize].at] = _fresh(prize)
	night = 1
	traveler = along if C.PLANTS.has(along) else ""
	saved = traveler
	home = IN_POT if traveler != "" else NOWHERE
	invite(moths)
	rests = NOWHERE
	shines = NOWHERE
	ripe = 0
	ties = []
	ghosts = []
	charms = []
	charm_offer = []
	last_glow = 0
	_hang_moons()
	_begin_night()

## Who helps in this garden. With more than one, you turn to them one at a time.
func invite(moths: Array) -> void:
	helpers = {}
	for m in C.MOTHS:
		if m in moths: helpers[m] = 0
	helper = helpers.keys()[0] if helpers.size() == 1 else ""

## Has dice of its own, so moons don't change which seeds are dealt.
func _hang_moons() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = rng.seed + 1
	var left := C.MOONS.keys()
	moons = []
	for n in range(1, C.NIGHTS + 1): moons.append(left.pop_at(dice.randi_range(0, left.size() - 1)) if n in C.MOON_NIGHTS else "")
	beam = dice.randi_range(0, SIZE - 1)

## The night whose moon is over the garden. Once a night is counted, tomorrow's comes up.
func moon_night() -> int:
	return _look if _look > 0 else night + int(phase == "charm")

func moon_on(n: int) -> String:
	return moons[n - 1] if n > 0 and n <= moons.size() else ""

func moon() -> String:
	return moon_on(moon_night())

func _begin_night() -> void:
	phase = "plant"
	seeds_left = C.SEEDS_PER_NIGHT + (1 if has("long_dusk") else 0)
	_deal()

func has(charm: String) -> bool:
	return charms.has(charm)

## Leaves behind what can be, for what was found on the road. Whatever isn't a fair swap is left out.
func _choose_nine(swaps: Dictionary) -> void:
	instead = {}
	for k in swaps:
		if C.PLANTS.has(k) and C.PLANTS[k].night < C.NEVER and swaps[k] in C.FOUND and not swaps[k] in instead.values(): instead[k] = swaps[k]

## The nine kinds that are dealt in this garden, sooner or later, or only those that are by this night.
## One from the road comes on the same night as the one that stayed behind for it.
func choices(by := C.NIGHTS) -> Array:
	return C.PLANTS.keys().filter(func(k): return C.PLANTS[k].night <= by).map(func(k): return instead.get(k, k))

func _shuffled(list: Array) -> Array:
	var a := list.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a

func _deal() -> void:
	offer = _shuffled(choices(night)).slice(0, 4 if has("deep_pockets") else 3)

## The seeds that will be dealt after the next one is planted, if a moth tells. What is planted doesn't change them.
## At the end of a night there are none to tell: they depend on the charm.
func coming() -> Array:
	if phase != "plant" or who("tell") == "" or seeds_left < 2: return []
	var was := [rng.state, offer]
	_deal()
	var next := offer
	rng.state = was[0]
	offer = was[1]
	return next

func target(n := -1) -> int:
	if n < 0: n = night
	var need: float = C.TARGETS[clampi(n - 1, 0, C.TARGETS.size() - 1)] * C.DIFFICULTY[difficulty].scale
	if moon_on(n) != "": need *= C.MOONS[moon_on(n)].needs[0 if n < C.NIGHTS else 1]
	if place != "":
		need *= lerpf(1.0, C.PLACES[place].needs, C.GROUND_COUNTS[clampi(n - 1, 0, 6)])
		need *= lerpf(1.0, C.PLACES[place].get("first", 1.0), C.START_COUNTS[clampi(n - 1, 0, 6)])
	return int(round(need))

## Do plants on this ground touch the ones beside them?
static func _open(letter: String) -> bool:
	return letter == SOIL or letter == RICH or C.OLD.has(letter)

## Do these two plots, side by side or corner to corner, have anything to do with each other?
func can_touch(a: int, b: int) -> bool:
	var one := _open(ground[a])
	var other := _open(ground[b])
	return (one and other) or (one and ground[b] == POND) or (other and ground[a] == POND)

## Every plot from least to most steps away, going around a corner in two.
static func _touching(i: int, least: int, most: int) -> Array:
	return range(CELLS).filter(func(n):
		var x := absi(n % SIZE - i % SIZE)
		var y := absi(n / SIZE - i / SIZE)
		return n != i and x <= 1 and y <= 1 and x + y >= least and x + y <= most)

## For every plot, the plots a plant there touches: on most nights, under a Wide Moon, and only at its corners.
static func _nearness(g: String) -> Array:
	return [[1, 1], [1, 2], [2, 2]].map(func(steps):
		var near := range(CELLS).map(func(i): return _touching(i, steps[0], steps[1]).filter(func(n): return _open(g[n]) and _open(g[i])))
		var done := {}
		for i in CELLS:
			if g[i] != POND or done.has(i): continue
			# One pond: water that touches side by side. Every plot around it touches every other.
			var pond := [i]
			var shore := {}
			var others := {}
			while not pond.is_empty():
				var w: int = pond.pop_back()
				done[w] = true
				for n in _touching(w, steps[0], steps[1]):
					if _open(g[n]): shore[n] = true
				for n in _touching(w, 1, mini(steps[1], 3 - steps[0])):
					if _open(g[n]): others[n] = true
				for n in _touching(w, 1, 1):
					if g[n] == POND and not done.has(n): pond.append(n)
			for a in shore:
				for b in others:
					if a != b and not near[a].has(b): near[a].append(b)
		return near)

## What never changes on this ground, worked out once: which plots touch, and on how many sides each one is an edge.
static func _known(g: String) -> Array:
	if not _laid.has(g): _laid[g] = [_nearness(g), range(CELLS).map(_edge_count.bind(g))]
	return _laid[g]

func _lay(g: String) -> void:
	ground = g
	var known := _known(g)
	_near_lists = known[0]
	_edges = known[1]

func _near() -> Array:
	var near: Array = _near_lists[1 if moon() == "wide" else 0]
	if rests < 0 and ties.is_empty(): return near
	near = near.duplicate()
	if rests >= 0:
		# The plant a moth rests on touches the ones at its corners and not those at its sides, and so do they.
		var mine: Array = _near_lists[2][rests]
		for n in near[rests]:
			if not mine.has(n): near[n] = near[n].filter(func(k): return k != rests)
		for n in mine:
			if not near[n].has(rests): near[n] = near[n] + [rests]
		near[rests] = mine
	# A thread is no side, so it holds there too.
	for tie in ties:
		for i in 2:
			if not near[tie[i]].has(tie[1 - i]): near[tie[i]] = near[tie[i]] + [tie[1 - i]]
	return near

## Can something be planted here? A weed can't be dug up.
func can_grow(i: int) -> bool:
	return i >= 0 and i < CELLS and _is_soil(i) and not is_weed(i)

func _is_soil(i: int) -> bool:
	return ground[i] == SOIL or ground[i] == MOUND or ground[i] == RICH

func is_weed(i: int) -> bool:
	return cells[i] != null and cells[i].k == C.WEED

## The plant that was here before the garden, or null. It can't be dug up.
func old_plant(i: int) -> Variant:
	var old = C.OLD.get(ground[i])
	return null if old == null else {"k": old.k, "age": int(old.get("age", 0)), "bonus": 0}

func is_old(i: int) -> bool:
	return C.OLD.has(ground[i])

## Every plant in a plot: none, one, or two that a moth joined.
func plants_in(i: int) -> Array:
	if cells[i] == null: return []
	return [cells[i], cells[i]["with"]] if cells[i].has("with") else [cells[i]]

## Does this kind grow here, alone or joined with another?
func grows(kind: String, i: int) -> bool:
	return cells[i] != null and (cells[i].k == kind or (cells[i].has("with") and cells[i]["with"].k == kind))

## The plots with a plant in the moonbeam or in a column a moth lit up, or with a new one under a Harvest Moon.
func moonlit() -> Array:
	var sky := moon()
	var fresh := sky == "harvest" and moon_night() == night
	var columns := [beam if sky == "beam" else NOWHERE, shining()]
	if not fresh and columns.max() < 0: return []
	return range(CELLS).filter(func(i): return cells[i] != null and (i % SIZE in columns or (fresh and plants_in(i).all(func(c): return c.age == 0))))

## The column that is lit up by a moth, or NOWHERE. It lasts for one night.
func shining() -> int:
	return shines if shines >= 0 and helpers[who("shine")] == moon_night() else NOWHERE

## On how many sides the garden ends here, at most 2. Stones and the house count, water doesn't.
static func _edge_count(i: int, g: String) -> int:
	var x := i % SIZE
	var y := i / SIZE
	return mini(2, int(x == 0 or _walled(g[i - 1])) + int(x == SIZE - 1 or _walled(g[i + 1]))
		+ int(y == 0 or _walled(g[i - SIZE])) + int(y == SIZE - 1 or _walled(g[i + SIZE])))

static func _walled(letter: String) -> bool:
	return letter == STONE or letter == HOUSE

## How many plots with bells a bell is linked to. Only as many as matter are looked for.
func _linked(i: int, near: Array) -> int:
	var seen := [i]
	for one: int in seen:
		for n: int in near[one]:
			if grows("choir", n) and not seen.has(n):
				if seen.size() == C.MOST_BELLS: return C.MOST_BELLS
				seen.append(n)
	return seen.size() - 1

## By its own rule. This runs thousands of times a second while a seed is held over the garden. A "match" took much longer.
func _own_glow(k: String, c: Dictionary, i: int, near: Array) -> int:
	if k == "candle": return 7 if has("warm_soil") else 4
	if k == "huddle": return 1 + _beside(i, near) * (3 if has("close_knit") else 2)
	if k == "hermit": return maxi(0, 9 - _beside(i, near) * (2 if has("solitude") else 3))
	if k == "wall": return 1 if _edges[i] == 0 else (5 if _edges[i] == 1 else 7) + (3 if has("ivy_brick") else 0)
	if k == "choir": return 2 + _linked(i, near) * (3 if has("harmony") else 2)
	if k == "lantern": return 1
	if k == "gossip": return 3 * _kinds_in(near[i])
	if k == "elder": return 3 + int(c.age) * (3 if has("deep_time") else 2)
	if k == "stray": return 4
	if k == C.WEED: return C.WEED_GLOW
	if k == "shade": return 13
	if k == "arch": return 2 if not _between(i) else 16 if has("keystone") else 12
	if k == "bean": return 2 * _in_row(i / SIZE) + (3 if has("bean_poles") and _is_full(i / SIZE) else 0)
	if k == "echo": return 3 if has("long_echo") else 0
	return 0  # A Mirrorleaf only copies, and so does an Echo, see glows.

func _beside(i: int, near: Array) -> int:
	var count := 0
	for n: int in near[i]:
		if cells[n] != null: count += 1
	return count

## Do two of a kind stand left and right of this plot, or above and below it? They needn't touch it.
func _between(i: int) -> bool:
	var x := i % SIZE
	return (x > 0 and x < SIZE - 1 and _alike(i - 1, i + 1)) or (i >= SIZE and i < CELLS - SIZE and _alike(i - SIZE, i + SIZE))

func _alike(a: int, b: int) -> bool:
	return plants_in(a).any(func(c): return grows(c.k, b))

## How many plots in this row have a plant.
func _in_row(y: int) -> int:
	var count := 0
	for i in range(y * SIZE, y * SIZE + SIZE):
		if cells[i] != null: count += 1
	return count

## How many different kinds grow in these plots.
func _kinds_in(plots: Array) -> int:
	var seen := []
	for i: int in plots:
		var c = cells[i]
		while c != null:
			var k: String = c.k
			if not seen.has(k): seen.append(k)
			c = c.get("with")
	return seen.size()

## Glow of every plot. Order: own rule with bonuses, lanterns and nightshades, what copies, middle plot, moonlight, ghosts.
## So nothing ever copies or doubles the glow of a ghost.
func glows() -> Array:
	var g := []
	g.resize(CELLS)
	g.fill(0)
	var near := _near()
	var lift := 3 if has("long_wick") else 2
	var stones := has("cornerstone")
	var rich := ground.contains(RICH)
	var dim := 2 if has("soft_dark") else 3
	var mirrors := []
	var echoes := []
	for i in CELLS:
		var c = cells[i]
		if c == null: continue
		while c != null:
			var k: String = c.k
			g[i] += _own_glow(k, c, i, near) + c.bonus
			if home >= 0 and k == traveler: g[i] += C.TRAVELER.glow
			if k == "mirror": mirrors.append(i)
			elif k == "lantern":
				for n: int in near[i]:
					if cells[n] != null: g[n] += lift
			elif k == "shade":
				for n: int in near[i]:
					if cells[n] != null: g[n] -= dim
			elif k == "echo": echoes.append(i)
			c = c.get("with")
		if stones and _edges[i] == 2: g[i] += 4
		if rich and ground[i] == RICH: g[i] += C.RICH_GLOW
	# Nothing copies a plot where something else copies.
	for i in mirrors:
		var best := 0
		for n: int in near[i]:
			if cells[n] != null and not mirrors.has(n) and not echoes.has(n): best = maxi(best, g[n])
		g[i] += best
	for i in echoes:
		var across: int = CELLS - 1 - i
		if not mirrors.has(across) and not echoes.has(across): g[i] += g[across]
	if has("heartwood"): g[MIDDLE] *= 2
	for i in moonlit(): g[i] *= 2
	for left in ghosts: g[left[0]] += left[2]
	return g

## Glow that belongs to the whole garden and not to one plot.
func garden_bonus() -> int:
	var b := 0
	if has("tidy_rows"):
		for y in SIZE:
			if _is_full(y): b += 5
	if has("wild_mix"): b += 2 * kinds()
	return b

## Does something grow in this row, and no plot in it is bare?
func _is_full(y: int) -> bool:
	var grown := 0
	for i in range(y * SIZE, y * SIZE + SIZE):
		if cells[i] != null: grown += 1
		elif can_grow(i): return false
	return grown > 0

## Does the wild plant that was here still grow, wherever a moth may have put it? A twin of it is as good.
func has_prize() -> bool:
	return prize != "" and range(CELLS).any(func(i): return grows(prize, i))

## The kind whose seeds are yours now, because its wild plant was kept to the end of a won garden, or "".
func found() -> String:
	return prize if phase == "won" and has_prize() else ""

## How many different kinds grow here.
func kinds() -> int:
	return _kinds_in(range(CELLS))

func total() -> int:
	var t := garden_bonus()
	for v in glows(): t += v
	return t

## Glow of every plot, and then of the whole garden, if this charm were kept, or these two. Changes nothing.
func glows_with(charm: String, also := "") -> Array:
	return _if_kept(charm, also, glows)

func total_with(charm: String, also := "") -> int:
	return _if_kept(charm, also, total)

func _if_kept(charm: String, also: String, what: Callable) -> Variant:
	var was := charms
	charms = charms + ([charm] if also == "" else [charm, also])
	var v = what.call()
	charms = was
	return v

func _make(kind: String, plot: int) -> Dictionary:
	return {"k": kind, "age": 0, "bonus": 4 if cells[plot] != null and has("compost") else 0}

## A plant that came up by itself.
func _fresh(kind: String) -> Dictionary:
	return {"k": kind, "age": 0, "bonus": 0}

## The plant that grows from the seed in a slot, with what it gained in the pot.
func _seedling(slot: int, plot: int) -> Dictionary:
	var made := _make(seed_in(slot), plot)
	if slot == POT: made.bonus += ripe
	return made

## Another plant like the one in the first plot, just as old, for the second.
func _twin(a: int, b: int) -> Dictionary:
	var made: Dictionary = cells[a].duplicate(true)
	made.bonus += _make(made.k, b).bonus
	return made

func _put(made: Dictionary, plot: int, came: bool) -> void:
	cells[plot] = made
	_cut(plot)
	if came: home = plot
	elif home == plot: home = NOWHERE

## What something would be after this was done. Changes nothing.
func _if_done(deed: Callable, what: Callable) -> Variant:
	var was := [cells, helpers, home, rests, shines, ties, ghosts, ground]
	cells = cells.duplicate()
	helpers = helpers.duplicate()
	deed.call()
	var v = what.call()
	cells = was[0]
	helpers = was[1]
	home = was[2]
	rests = was[3]
	shines = was[4]
	ties = was[5]
	ghosts = was[6]
	if ground != was[7]: _lay(was[7])
	return v

## What something would be if this seed were planted here. Changes nothing.
func if_put(kind: String, plot: int, came: bool, what: Callable) -> Variant:
	return _if_done(_put.bind(_make(kind, plot), plot, came), what)

## The same for the seed in a slot: it can be the traveler, or have gained glow in the pot.
func if_planted(slot: int, plot: int, what: Callable) -> Variant:
	return _if_done(_put.bind(_seedling(slot, plot), plot, comes_along(slot)), what)

## Total if this seed were planted here. "came" is for the traveler itself, see comes_along.
func preview(kind: String, plot: int, came := false) -> int:
	return if_put(kind, plot, came, total)

## Glow of every plot if this seed were planted here.
func glows_after(kind: String, plot: int, came := false) -> Array:
	return if_put(kind, plot, came, glows)

## How much this garden has of what a moth wishes for.
func wished(moth: String) -> int:
	match C.MOTHS[moth].wish:
		"kinds": return kinds()
		"kind", "first", "moonlit":
			var count := 0
			for i in CELLS: count += plants_in(i).filter(_is_right.bind(moth)).size()
			return count
		"apart": return cells.filter(func(c): return c != null).size() - _paired().size()
		"together", "corners", "line": return wished_plots(moth).size()
	return 0

## How much it takes. A garden with a new pond is full with one plant less.
func needed(moth: String) -> int:
	if C.MOTHS[moth].wish == "apart": return range(CELLS).filter(func(i): return can_grow(i) or is_old(i)).size()
	return C.MOTHS[moth].count

## Is this plant by itself one that the moth wishes for: of that kind, or from one of the first two nights, or from one with a moon?
func _is_right(c: Dictionary, moth: String) -> bool:
	match C.MOTHS[moth].wish:
		"kind": return c.k == C.MOTHS[moth].kind
		"first": return night - c.age <= 2
		"moonlit": return moon_on(night - c.age) != ""
	return false

## Where the plants are that a moth wishes for, if their kind doesn't say it: those from certain nights, those with a twin
## beside them, or the most of one kind in the corners or in a line. [] for other wishes.
func wished_plots(moth: String) -> Array:
	match C.MOTHS[moth].wish:
		"together": return _paired()
		"corners": return _most_alike([[0, SIZE - 1, CELLS - SIZE, CELLS - 1]])
		"line": return _most_alike(LINES.filter(func(line): return line.all(func(i): return can_grow(i) or is_old(i))))
		"first", "moonlit": return range(CELLS).filter(func(i): return plants_in(i).any(_is_right.bind(moth)))
	return []

## The most plots with plants of one kind in any of these groups of plots.
func _most_alike(groups: Array) -> Array:
	var most := []
	for group in groups:
		var found := {}
		for i in group:
			for c in plants_in(i): found[c.k] = found.get(c.k, []) + [i]
		for k in found:
			if found[k].size() > most.size(): most = found[k]
	return most

## The plots of all plants that have a twin beside them.
func _paired() -> Array:
	var close := {}
	for pair in twins():
		for i in pair: close[i] = true
	return range(CELLS).filter(func(i): return close.has(i))

## Every two plants of a kind side by side. Moons and moths don't change that.
func twins() -> Array:
	var found := []
	for i in CELLS:
		var c = cells[i]
		while c != null:
			for n: int in _near_lists[0][i]:
				if n > i and grows(c.k, n) and not [i, n] in found: found.append([i, n])
			c = c.get("with")
	return found

func grants(moth: String) -> bool:
	return wished(moth) >= needed(moth)

## Would another plant of this kind bring that wish closer?
func is_wished(moth: String, kind: String) -> bool:
	match C.MOTHS[moth].wish:
		"kinds": return not range(CELLS).any(func(i): return grows(kind, i))
		"kind": return kind == C.MOTHS[moth].kind
		"corners", "line":
			var so_far := wished_plots(moth)
			return not so_far.is_empty() and so_far.all(func(i): return grows(kind, i))
	return false

## How the moth you turned to helps: trade, sow, tie, join, rest, tell, bring, choose, keep, shine, haunt, dig, reign or "".
func help() -> String:
	return C.MOTHS[helper].help if helper != "" else ""

## The moth that helps this way here, whether you turned to it or not, or "". No two help the same way.
func who(how: String) -> String:
	for m in helpers:
		if C.MOTHS[m].help == how: return m
	return ""

## Can it still do something tonight? Some help all the time, and one only once in a garden.
func can_help(moth := helper) -> bool:
	if phase != "plant" or not helpers.has(moth): return false
	var how: String = C.MOTHS[moth].help
	return how in ALWAYS or helpers[moth] < (1 if how in ONCE else night)

## Can something be carried from the first plot to the second? Two plants trade places, or are tied together for a seed,
## or two that touch share a plot from then on for a seed, or an exact twin of the first grows there for a seed,
## or it's the moth itself that moves.
func can_carry(a: int, b: int) -> bool:
	if not can_help() or a == b or a < 0 or b < 0 or a >= CELLS or b >= CELLS or cells[a] == null: return false
	if (is_weed(a) or is_weed(b)) and help() != "rest": return false
	match help():
		"trade": return can_grow(a) and can_grow(b)
		"sow": return can_grow(b)
		"rest": return a == rests and can_send(b)
		"tie": return cells[b] != null and tied(a) < 0 and tied(b) < 0 and not _near_lists[0][a].has(b)
		"join": return can_grow(a) and cells[b] != null and _near()[a].has(b) and not cells[a].has("with") and not cells[b].has("with")
	return false

## What belongs to a plant goes where it goes: its age and what it gained, a thread, a moth that rests on it.
## What belongs to a plot stays: ghosts and light.
func _swap(a: int, b: int) -> void:
	var plant = cells[a]
	cells[a] = cells[b]
	cells[b] = plant
	var to := {a: b, b: a}
	home = to.get(home, home)
	rests = to.get(rests, rests)
	ties = ties.map(func(t): return t.map(func(i): return to.get(i, i)))

## The first plant moves in with the second. They stay two plants, with one plot and one number.
func _join(a: int, b: int) -> void:
	cells[b] = cells[b].duplicate()
	cells[b]["with"] = cells[a]
	cells[a] = null
	if home == a: home = b
	if rests == a: rests = b
	# Each brings its thread. One between the two is gone, and of two to the same plant one is left.
	var left := {}
	for t in ties:
		var ends: Array = t.map(func(i): return b if i == a else i)
		if ends[0] != ends[1]: left[[ends.min(), ends.max()]] = ends
	ties = left.values()

## What something would be after that. Changes nothing.
func if_carried(a: int, b: int, what: Callable) -> Variant:
	return _if_done(_carry.bind(a, b), what)

## The plot of the plant this one is tied to, or -1.
func tied(i: int) -> int:
	for t in ties:
		if i in t: return t[0] + t[1] - i
	return -1

func _threads(i: int) -> int:
	return ties.filter(func(t): return i in t).size()

func carry(a: int, b: int) -> bool:
	if not can_carry(a, b): return false
	_carry(a, b)
	if help() in COSTS: _next_seed()
	return true

func _carry(a: int, b: int) -> void:
	match help():
		"trade": _swap(a, b)
		"sow": _put(_twin(a, b), b, false)
		"tie": ties = ties + [[a, b]]
		"join": _join(a, b)
		"rest": rests = b
	if not help() in ALWAYS: helpers[helper] = night

## Can the moth itself be sent here: to rest on a plant, to plant something, to light up the column, to leave only
## the glow of a plant, or to dig a pond? "kind" is what to plant, if the moth lets you choose.
func can_send(i: int) -> bool:
	if not can_help() or i < 0 or i >= CELLS: return false
	match help():
		"rest": return i != rests and cells[i] != null
		"bring", "choose": return can_grow(i)
		"shine": return true
		"haunt": return can_grow(i) and cells[i] != null
		"dig": return can_grow(i)
	return false

## The kind a moth plants: always the same one, or the one that was chosen if it has every kind. "" for other moths.
func brought(kind := "") -> String:
	if help() == "bring": return C.MOTHS[helper].brings
	return kind if help() == "choose" and kind in choices() else ""

## What something would be if it were. Changes nothing.
func if_sent(i: int, what: Callable, kind := "") -> Variant:
	return _if_done(_send.bind(i, kind), what) if _can_send(i, kind) else what.call()

func _can_send(i: int, kind: String) -> bool:
	return can_send(i) and (help() != "choose" or brought(kind) != "")

func send(i: int, kind := "") -> bool:
	if not _can_send(i, kind): return false
	_send(i, kind)
	if help() in COSTS: _next_seed()
	return true

func _send(i: int, kind: String) -> void:
	match help():
		"rest": rests = i
		"shine": shines = i % SIZE
		"bring", "choose": _put(_make(brought(kind), i), i, false)
		"haunt":
			ghosts = ghosts + [[i, cells[i].k, maxi(0, ceili((glows()[i] - haunting(i)) / 2.0))]]
			_clear(i)
		"dig":
			_lay(ground.left(i) + POND + ground.substr(i + 1))
			_clear(i)
	if not help() in ALWAYS: helpers[helper] = night

## Nothing grows here any more. A moth that rested here needs another plant.
func _clear(i: int) -> void:
	cells[i] = null
	_cut(i)
	if home == i: home = NOWHERE
	if rests == i: rests = NOWHERE

func _cut(i: int) -> void:
	ties = ties.filter(func(t): return not i in t)

## How much ghosts glow in this plot.
func haunting(i: int) -> int:
	var sum := 0
	for left in ghosts:
		if left[0] == i: sum += left[2]
	return sum

## Is the seed in this slot the traveler?
func comes_along(slot: int) -> bool:
	return slot == POT and home == IN_POT

## The kind in this slot, or "" if there is none.
func seed_in(slot: int) -> String:
	if slot == POT: return saved
	return offer[slot] if slot >= 0 and slot < offer.size() else ""

## Saving is free, but the pot holds one seed until that seed is planted.
func save_seed(slot: int) -> bool:
	if phase != "plant" or saved != "" or slot < 0 or slot >= offer.size() or offer.size() < 2: return false
	saved = offer.pop_at(slot)
	return true

## Glow of every plot, and then of the whole garden, under another night's moon. Changes nothing.
func glows_on(n: int) -> Array:
	_look = n
	var g := glows()
	_look = 0
	return g

func total_on(n: int) -> int:
	_look = n
	var t := total()
	_look = 0
	return t

func plant(slot: int, plot: int) -> bool:
	if phase != "plant" or seed_in(slot) == "" or not can_grow(plot):
		return false
	_put(_seedling(slot, plot), plot, comes_along(slot))
	if slot == POT:
		saved = ""
		ripe = 0
	_next_seed()
	return true

func _next_seed() -> void:
	seeds_left -= 1
	if seeds_left <= 0:
		offer = []
		phase = "dusk"
	else:
		_deal()

func resolve_dusk() -> void:
	if phase != "dusk": return
	last_glow = total()
	if last_glow < target():
		phase = "lost"
	elif night >= C.NIGHTS:
		phase = "won"
	else:
		phase = "charm"
		var pool := C.CHARMS.keys().filter(func(c):
			return not has(c) and (c != "heartwood" or can_grow(MIDDLE) or is_old(MIDDLE)) and (not C.CHARM_NEEDS.has(c) or _may_be_there(C.CHARM_NEEDS[c])))
		charm_offer = _shuffled(pool).slice(0, 3)

## Does this kind grow here, or can it be planted tomorrow? One that stayed behind may have come along, or have been here before.
func _may_be_there(kind: String) -> bool:
	return kind == saved or kind in choices(night + 1) or range(CELLS).any(func(i): return grows(kind, i))

## Can two charms be kept this time?
func can_reign() -> bool:
	return phase == "charm" and helpers.get(who("reign"), 1) < 1

## Keeps one charm, or two if a moth allows it.
func pick_charm(slot: int, also := -1) -> bool:
	if phase != "charm" or slot < 0 or slot >= charm_offer.size(): return false
	if also >= 0 and (not can_reign() or also == slot or also >= charm_offer.size()): return false
	charms.append(charm_offer[slot])
	if also >= 0:
		charms.append(charm_offer[also])
		helpers[who("reign")] = night
	charm_offer = []
	# The plants that grow by themselves are new tomorrow.
	var fresh := runners().map(func(run): return [run[1], sent_by(run[0])])
	for i in withering():
		_clear(i)
		if ground[i] == SOIL: _lay(ground.left(i) + RICH + ground.substr(i + 1))
	night += 1
	for c in cells:
		if c == null: continue
		c.age += 1
		if c.has("with"): c["with"].age += 1
	for new in fresh: cells[new[0]] = _fresh(new[1])
	if saved != "" and who("keep") != "": ripe += C.MOTHS[who("keep")].glow
	_begin_night()
	return true

## What will grow by itself overnight: from each Strayberry and each weed to one plot beside it, wherever there is room first.
func runners() -> Array:
	var found := []
	var taken := {}
	for i in CELLS if night < C.NIGHTS else 0:
		if not (grows("stray", i) or is_weed(i)): continue
		for n in _near_lists[0][i]:
			if cells[n] == null and can_grow(n) and not taken.has(n):
				taken[n] = true
				found.append([i, n])
				break
	return found

## The kind that comes up where a runner from this plot goes.
func sent_by(i: int) -> String:
	return C.WEED if is_weed(i) else "stray"

## The weeds, in patches of those side by side.
func weeds() -> Array:
	var found := []
	var seen := {}
	for i in CELLS:
		if not is_weed(i) or seen.has(i): continue
		var patch := [i]
		for one: int in patch:
			seen[one] = true
			for n: int in _near_lists[0][one]:
				if is_weed(n) and not n in patch: patch.append(n)
		found.append(patch)
	return found

## The bare plots beside a patch of weeds, where it can go on growing.
func room_for(patch: Array) -> Array:
	return range(CELLS).filter(func(n): return cells[n] == null and can_grow(n) and patch.any(func(i): return n in _near_lists[0][i]))

## Weeds that will be gone tomorrow, because no plot beside their patch is bare.
func withering() -> Array:
	var gone := []
	if night < C.NIGHTS:
		for patch in weeds():
			if room_for(patch).is_empty(): gone.append_array(patch)
	return gone

## Only the plots where that will be.
func sprouts() -> Array:
	return runners().map(func(r): return r[1])

func to_dict() -> Dictionary:
	return {"cells": cells.duplicate(true), "night": night, "seeds_left": seeds_left, "offer": offer.duplicate(), "saved": saved,
		"charms": charms.duplicate(), "charm_offer": charm_offer.duplicate(), "phase": phase,
		"difficulty": difficulty, "last_glow": last_glow, "moons": moons.duplicate(), "beam": beam, "place": place, "ground": ground,
		"traveler": traveler, "home": home, "instead": instead.duplicate(), "prize": prize, "helper": helper, "helpers": helpers.duplicate(), "rests": rests, "shines": shines, "ripe": ripe,
		"ties": ties.duplicate(true), "ghosts": ghosts.duplicate(true),
		"helped": helpers.get(helper, 0),  # Only for versions before 21.
		# As text: JSON numbers cannot hold 64 bits.
		"seed": str(rng.seed), "rng": str(rng.state)}

## False when the data cannot be a real game. Unknown plants and charms are dropped.
func from_dict(d: Dictionary) -> bool:
	var plots = d.get("cells")
	if not (plots is Array) or plots.size() != CELLS: return false
	place = d.get("place", "") if C.PLACES.has(d.get("place")) else ""
	var g = d.get("ground")
	_lay(g if g is String and g.length() == CELLS and g.contains(SOIL) else PLAIN)
	cells = range(CELLS).map(func(i):
		var c = plots[i]
		var real := _real(c)
		if real.is_empty() or not (_is_soil(i) or is_old(i)): return old_plant(i)
		var other := _real(c.get("with"))
		if not other.is_empty(): real["with"] = other
		return real)
	night = clampi(int(d.get("night", 1)), 1, C.NIGHTS)
	_choose_nine(d.get("instead", {}))
	prize = d.get("prize", "") if C.FOUND.has(d.get("prize")) else ""
	seeds_left = int(d.get("seeds_left", 0))
	charms = d.get("charms", []).filter(func(c): return C.CHARMS.has(c))
	charm_offer = d.get("charm_offer", []).filter(func(c): return C.CHARMS.has(c))
	offer = d.get("offer", []).filter(func(k): return C.PLANTS.has(k))
	saved = d.get("saved", "") if C.PLANTS.has(d.get("saved")) else ""
	traveler = d.get("traveler", "") if C.PLANTS.has(d.get("traveler")) else ""
	home = clampi(int(d.get("home", NOWHERE)), IN_POT, CELLS - 1) if traveler != "" else NOWHERE
	if (home == IN_POT and saved != traveler) or (home >= 0 and not grows(traveler, home)): home = NOWHERE
	# Before version 21 there was never more than one.
	var known: Dictionary = d.get("helpers", {d.get("helper", ""): d.get("helped", 0)})
	invite(known.keys())
	for m in helpers: helpers[m] = int(known[m])
	helper = d.get("helper", "") if helpers.has(d.get("helper")) else ""
	rests = clampi(int(d.get("rests", NOWHERE)), NOWHERE, CELLS - 1) if who("rest") != "" else NOWHERE
	if rests >= 0 and cells[rests] == null: rests = NOWHERE
	shines = clampi(int(d.get("shines", NOWHERE)), NOWHERE, SIZE - 1) if who("shine") != "" else NOWHERE
	ripe = maxi(0, int(d.get("ripe", 0))) if saved != "" else 0
	ties = []
	for tie in d.get("ties", []):
		var two: Array = tie.map(func(i): return clampi(int(i), 0, CELLS - 1))
		if two.size() == 2 and two[0] != two[1] and two.all(func(i): return _threads(i) < plants_in(i).size()): ties.append(two)
	ghosts = d.get("ghosts", []).filter(func(left): return left.size() == 3 and (_is_soil(int(left[0])) or ground[int(left[0])] == POND) and C.PLANTS.has(left[1])).map(func(left): return [int(left[0]), left[1], int(left[2])])
	phase = str(d.get("phase", "plant"))
	difficulty = d.get("difficulty", "steady") if C.DIFFICULTY.has(d.get("difficulty")) else "steady"
	last_glow = int(d.get("last_glow", 0))
	moons = d.get("moons", []).map(func(m): return m if C.MOONS.has(m) else "")
	beam = clampi(int(d.get("beam", 0)), 0, SIZE - 1)
	rng.seed = str(d.get("seed", "1")).to_int()
	rng.state = str(d.get("rng", "1")).to_int()
	if not phase in ["plant", "dusk", "charm", "won", "lost"]: return false
	if phase == "plant" and offer.is_empty(): _deal()
	if phase == "plant" and seeds_left <= 0: phase = "dusk"
	if phase == "charm" and charm_offer.is_empty():
		phase = "dusk"
		resolve_dusk()
	return true

## A plant from a save, or {} if it can't be one.
static func _real(c: Variant) -> Dictionary:
	if not (c is Dictionary and C.PLANTS.has(c.get("k"))): return {}
	return {"k": c.k, "age": int(c.get("age", 0)), "bonus": int(c.get("bonus", 0))}

static func _bare() -> Array:
	var a := []
	a.resize(CELLS)
	return a
