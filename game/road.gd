extends RefCounted
## The road home: a map where every place is a garden, and a lit place keeps the garden that lit it.
## Drawn onto the main screen, which is always called m here. Progress lives in the save under "road":
## place -> {"cells": 25 kinds or "", "ground", "glow", "level", "n": how many places were lit before it}. "with" is like
## "cells" and has the second plant where a moth joined two, if there are any.
const C := preload("res://game/content.gd")
const Art := preload("res://game/art.gd")
const Rules := preload("res://game/rules.gd")
const WALK := 1.6              # Seconds the moths take to a new light.
const LOOK := 274.0            # Height of the closer look at one place, above the buttons.
## Hills behind the road, the furthest first: across, crest, size, color.
const HILLS := [
	[0.25, -0.52, 560.0, Color("2a2652")], [0.95, -0.26, 520.0, Color("282a55")], [0.0, -0.02, 500.0, Color("26284f")],
	[0.95, 0.30, 460.0, Color("242648")], [0.1, 0.52, 520.0, Color("212646")], [0.8, 0.74, 640.0, Color("1f2744")],
]
const BLOOM := 1.4             # Seconds the plants then take to spread into the land around it.
const WILD := 7                # How many plants spread into the land around a place, where there is room.
static var _wild := {}         # Where they grow: place -> [[spot, size, which plant of the garden, from 0 to 1], ...].
static var _wild_for := ""     # The size of the screen that was worked out for.

static func first() -> String:
	return C.PLACES.keys()[0]

## Can this place be played? The first one, lit ones, and wherever a lit one leads.
static func is_open(place: String, lit: Dictionary) -> bool:
	return place == first() or lit.has(place) or C.PLACES.keys().any(func(p): return lit.has(p) and C.PLACES[p].to.has(place))

## The lit place the moths rest at, or "".
static func newest(lit: Dictionary) -> String:
	var best := ""
	for p in C.PLACES:
		if lit.has(p) and (best == "" or int(lit[p].get("n", 0)) > int(lit[best].get("n", 0))): best = p
	return best

## Where to go on: from the newest light if it leads somewhere dark, or else from any. "" once all are lit.
static func next(lit: Dictionary) -> String:
	var dark := C.PLACES.keys().filter(func(p): return is_open(p, lit) and not lit.has(p))
	var from := newest(lit)
	for p in dark:
		if from != "" and C.PLACES[from].to.has(p): return p
	return dark[0] if not dark.is_empty() else ""

## Where the road ends.
static func last() -> String:
	return C.PLACES.keys().filter(func(p): return C.PLACES[p].to.is_empty())[0]

## Every moth whose wish came true. A save can hold one that only a newer version knows.
static func found(data: Dictionary) -> Array:
	return data.moths.filter(func(o): return C.MOTHS.has(o))

## Does it take more moths before a garden can be grown at this place?
static func is_closed(place: String, data: Dictionary) -> bool:
	return found(data).size() < int(C.PLACES[place].get("moths", 0))

## Who helps in a garden at this place, or in one off the road for "": the moth that flies along, or all of them.
static func company(place: String, data: Dictionary) -> Array:
	return found(data) if C.PLACES.get(place, {}).has("moths") else [data.helper]

## Does this moth help in the garden in progress? Before version 21 there was never more than one.
static func helps_in(run: Dictionary, moth: String) -> bool:
	return run.get("helpers", {run.get("helper", ""): 0}).has(moth)

## Where a moth rests while another one flies along. Once the last place is lit, everyone who was found lives there.
static func rests_at(moth: String, data: Dictionary) -> String:
	return last() if data.road.has(last()) and data.moths.has(moth) else C.MOTHS[moth].place

## How it stands with bringing everyone home, once the last place is lit.
static func homecoming(data: Dictionary) -> String:
	var out := C.MOTHS.size() - found(data).size()
	return "Every moth is home." if out <= 0 else "%d moth%s still wait%s on the road." % [out, "" if out == 1 else "s", "s" if out == 1 else ""]

## The moth that belongs to a place, or "". The first garden of all is only about learning to plant,
## so moths show themselves once one was finished.
static func moth_of(place: String, data: Dictionary) -> String:
	for m in C.MOTHS:
		if data.won > 0 and C.MOTHS[m].place == place: return m
	return ""

## The moth that still waits at a place for the garden it wishes for, or "".
static func waiting(place: String, data: Dictionary) -> String:
	var moth := moth_of(place, data)
	return "" if data.moths.has(moth) else moth

## The wild plant that stands in the garden at a place, or "". Once you have its seeds it is gone.
static func prize_at(place: String, data: Dictionary) -> String:
	for k in C.FOUND:
		if C.wild_ones and C.FOUND[k].place == place and not k in data.seeds: return k
	return ""

## Keeps the finished garden, unless a better one is already there. A harder level is always better.
static func remember(lit: Dictionary, r: Object) -> bool:
	var old = lit.get(r.place, {})
	var levels := C.DIFFICULTY.keys()
	var was := levels.find(old.get("level", ""))
	var now := levels.find(r.difficulty)
	if now < was or (now == was and r.last_glow <= int(old.get("glow", 0))): return false
	lit[r.place] = {"cells": r.cells.map(func(c): return "" if c == null else c.k), "ground": r.ground,
		"glow": r.last_glow, "level": r.difficulty, "n": int(old.get("n", lit.size()))}
	var others: Array = range(25).map(func(i): return r.cells[i]["with"].k if r.plants_in(i).size() > 1 else "")
	if others.any(func(k): return k != ""): lit[r.place]["with"] = others
	return true

## The ground of a lit place is that of the garden there. A moth may have dug a pond in it.
static func ground_of(place: String, lit: Dictionary) -> String:
	return lit.get(place, {}).get("ground", "".join(C.PLACES[place].ground))

## What to know about a place, in a line for each kind of ground.
static func about(place: String) -> String:
	if C.PLACES[place].has("about"): return C.PLACES[place].about
	var ground := "".join(C.PLACES[place].ground)
	var lines := C.GROUND.keys().filter(func(g): return ground.contains(g)).map(func(g): return C.GROUND[g].text)
	if C.OLD.keys().any(func(g): return ground.contains(g)): lines.append(C.OLD_TEXT)
	return "\n".join(lines)

## The garden whose plants can come along to the next place: the one where the moths rest. {} if there is none.
static func behind(lit: Dictionary) -> Dictionary:
	var kept: Dictionary = lit.get(newest(lit), {})
	return {} if planted(kept).is_empty() else kept

## The kind of every plant in a garden from the map. Weeds don't count: they stay where they are.
static func planted(kept: Dictionary) -> Array:
	return kept.get("cells", []).filter(func(k): return C.PLANTS.has(k) and k != C.WEED)

## What grows in a plot of this ground before anyone has planted there, or "".
static func grown(letter: String) -> String:
	return C.WEED if letter == Rules.WEEDY else C.OLD[letter].k if C.OLD.has(letter) else ""

## What came with new versions since the player last read about it, the newest first. See NEWS in content.gd.
static func news(data: Dictionary, version: int) -> Array:
	return C.NEWS.filter(func(n): return n.version > data.news and n.version <= version and not was_there(n, data))

static func was_there(n: Dictionary, data: Dictionary) -> bool:
	return not data.moths.is_empty() if n.to == "moths" else data.road.has(n.to)

## Can the player go there now? Places further on are still a secret, and moths show themselves after the first finished garden.
static func can_go(n: Dictionary, data: Dictionary) -> bool:
	return data.won > 0 if n.to == "moths" else is_open(n.to, data.road)

static func news_name(n: Dictionary) -> String:
	return n.name if n.has("name") else C.PLACES[n.to].name

# --- Drawing -----------------------------------------------------------------

## One plot to plant on, or the bed of an old plant. lit is how much moonlight falls on it, from 0 to 1.
static func draw_plot(m: Control, cell: Rect2, letter: String, edge := Color.TRANSPARENT, lit := 0.0) -> void:
	if letter in [Rules.STONE, Rules.POND, Rules.HOUSE]: return
	var col: Color = {Rules.SOIL: m.SOIL, Rules.WEEDY: m.SOIL, Rules.RICH: Art.LOAM, Rules.MOUND: Art.GRASS}.get(letter, Art.MOSS).lerp(m.SOIL_LIT, lit)
	var side := cell.size.x
	if letter == Rules.MOUND:
		m._box(Rect2(cell.position + Vector2(0, side * 0.05), cell.size), Art.GRASS.darkened(0.45), int(side / 2))
		m._box(Rect2(cell.position, cell.size - Vector2(0, side * 0.03)), col, int(side / 2), edge if edge.a > 0 else Art.GRASS.lightened(0.12))
	else: m._box(cell, col, int(side * 0.17), edge)

## Stones, water, crumbs of rich soil and the house, for a garden of any size. "warm" is for its windows, see Art.house.
static func draw_ground(m: Control, board: Rect2, ground: String, warm := 0.0) -> void:
	if ground == Rules.PLAIN: return
	var step := board.size.x / 5.0
	# Water in plots side by side runs together: one box for each row and column of it.
	for way in [1, 5]:
		for i in 25:
			var here := i % 5 if way == 1 else i / 5
			if ground[i] != Rules.POND or (here > 0 and ground[i - way] == Rules.POND): continue
			var n := 1
			while here + n < 5 and ground[i + way * n] == Rules.POND: n += 1
			var run := Vector2(n, 1) if way == 1 else Vector2(1, n)
			if n > 1 or way == 1: m._box(Rect2(board.position + Vector2(i % 5, i / 5) * step, run * step).grow(-step * 0.04), Art.WATER, int(step * 0.2))
	for i in 25:
		var at := board.position + (Vector2(i % 5, i / 5) + Vector2(0.5, 0.5)) * step
		if ground[i] == Rules.STONE: Art.stones(m, at, step * 0.4, i)
		elif ground[i] == Rules.RICH: Art.loam(m, at, step * 0.42, i % 2 == 0)
		elif ground[i] == Rules.POND: Art.ripples(m, at, step * 0.4, m.t + i * 1.7)
		elif ground[i] == Rules.HOUSE: Art.house(m, at + Vector2(0, step * 0.05), step * 0.5, m.t, warm)

## A whole garden, large or small. The plot "chosen" is lit up. "others" are the second plants where two were joined.
## A house has light in its windows once something grows around it. "prize" is the wild plant that stands there, see prize_at.
static func _draw_bed(m: Control, bed: Rect2, ground: String, cells: Array, chosen := -1, others := [], prize := "") -> void:
	var step := bed.size.x / 5.0
	for i in 25:
		draw_plot(m, Rect2(bed.position + Vector2(i % 5, i / 5) * step, Vector2(step, step)).grow(-step * 0.05), ground[i], m.GOLD if i == chosen else Color.TRANSPARENT)
	draw_ground(m, bed, ground, 0.0 if cells.is_empty() else 1.0)
	var plants := []
	for i in 25:
		var how := "wild" if prize != "" and i == C.FOUND[prize].at else "old" if C.OLD.has(ground[i]) else ""
		var kind: String = prize if how == "wild" else cells[i] if i < cells.size() else grown(ground[i])
		if not C.PLANTS.has(kind): continue
		var plant := [kind, bed.position + (Vector2(i % 5, i / 5) + Vector2(0.5, 0.5)) * step, step * (0.46 if i == chosen else 0.42), sin(m.t * 0.9 + i * 1.3), 1.0 if chosen < 0 or kind == cells[chosen] else 0.3, how]
		if i < others.size() and C.PLANTS.has(others[i]): plants.append_array(Art.pair(plant, others[i]))
		else: plants.append(plant)
	Art.plants(m, plants)

static func _side(m: Control) -> float:
	return clampf((m.bottom - m.top - 560) * 0.145, 84.0, 124.0)

## The heights between which the map can be seen: under the title, and above the closer look.
static func _window(m: Control) -> Vector2:
	return Vector2(m.top + 104, m.bottom - 134 - LOOK)

## Where a place is on the whole map, while its start is in view.
static func _at(m: Control, place: String) -> Vector2:
	var half := _side(m) / 2
	var at: Vector2 = C.PLACES[place].at
	return Vector2(lerpf(46 + half, m.size.x - 46 - half, at.x), lerpf(_window(m).y - 58 - half, _window(m).x + half, at.y))

## Where a place is on the screen now.
static func spot(m: Control, place: String) -> Vector2:
	return _at(m, place) + Vector2(0, m.map_y)

## How far the map can move down, until there is room above the last place for the house and the moths around it.
static func reach(m: Control) -> float:
	return maxf(0.0, _window(m).x + _side(m) * 1.85 - _at(m, last()).y)

## How far the map has to move down to show this place in the middle.
static func middle(m: Control, place: String) -> float:
	return clampf((_window(m).x + _window(m).y) / 2 - _at(m, place).y, 0.0, reach(m))

## The map follows the thumb, glides on a little when let go, or goes where it is sent.
static func move(m: Control, dt: float) -> void:
	if m.touching: m.map_speed = lerpf(m.map_speed, (m.map_y - m.map_was) / maxf(dt, 0.001), 0.4)
	elif m.map_goal >= 0:
		m.map_y = lerpf(m.map_y, m.map_goal, 1.0 - exp(-dt * 3.0))
		if absf(m.map_y - m.map_goal) < 1.0: m.map_goal = -1.0
	else:
		m.map_y += m.map_speed * dt
		m.map_speed = m.map_speed * exp(-dt * 4.0) if absf(m.map_speed) > 8.0 else 0.0
	if m.map_y < 0.0 or m.map_y > reach(m): m.map_speed = 0.0
	m.map_y = clampf(m.map_y, 0.0, reach(m))
	m.map_was = m.map_y

## Does a touch here move the map?
static func on_map(m: Control, p: Vector2) -> bool:
	return p.y < _window(m).y

## Is this height of the whole map in view, give or take?
static func _seen(m: Control, y: float, room: float) -> bool:
	return y + m.map_y > _window(m).x - 104 - room and y + m.map_y < _window(m).y + room

## The path from one spot to another, a little bent. q goes from 0 to 1.
static func _bend(a: Vector2, b: Vector2, q: float) -> Vector2:
	var way := b - a
	return a.lerp(b, q) + Vector2(way.y, -way.x) * 0.16 * sin(q * PI) * (1.0 if way.x > 0 else -1.0)

static func _trail(m: Control, a: Vector2, b: Vector2, col: Color) -> void:
	Art.dots(m, "trail %s %s" % [a, b], func():
		var n := int(a.distance_to(b) / 19.0)
		return range(1, n).map(func(i): return [_bend(a, b, float(i) / n), 3.6, Color.WHITE]), col)

## Where the path into the first place comes from, off the screen.
static func _start(m: Control) -> Vector2:
	return _at(m, first()) + Vector2(-150, 170)

## Where the house stands: behind the garden at the last place.
static func _house(m: Control) -> Vector2:
	return _at(m, last()) - Vector2(0, _side(m) * 0.82)

## Every hill, the furthest first: middle, size, color. The last two places stand on top of their own.
static func _hills(m: Control) -> Array:
	return [[_at(m, last()) + Vector2(40, 330), 470.0, Color("33284f")], [_at(m, "gate") + Vector2(120, 420), 490.0, Color("2b2450")]] + HILLS.map(func(h):
		return [Vector2(h[0] * m.size.x, m.top + h[1] * (m.bottom - m.top - LOOK) + h[2] * 0.62), h[2], h[3]])

static func _name_box(m: Control, p: String) -> Rect2:
	var wide: float = m.FONT.get_string_size(C.PLACES[p].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 24
	return Rect2(_at(m, p) + Vector2(-wide / 2, _side(m) / 2 + 4), Vector2(wide, 32))

## Finds room for wild plants around every place: off the road, and clear of beds, names and each other.
static func wild(m: Control) -> Dictionary:
	var shape := "%s %s %s" % [m.size, m.top, _window(m).y]
	if shape == _wild_for: return _wild
	_wild_for = shape
	_wild = {}
	var side := _side(m)
	var hills := _hills(m)
	var ways := [[_start(m), _at(m, first())]]
	var kept := [Rect2(_house(m), Vector2.ZERO).grow(side * 0.6 + 10)]
	for p in C.PLACES:
		kept.append_array([Rect2(_at(m, p) - Vector2(side, side) / 2, Vector2(side, side)).grow(24), _name_box(m, p).grow(20)])
		for q in C.PLACES[p].to: ways.append([_at(m, p), _at(m, q)])
	var taken := []
	for way in ways:
		for i in 25: taken.append(_bend(way[0], way[1], i / 24.0))
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for p in C.PLACES:
		var at := _at(m, p)
		var near := taken.filter(func(o): return o.distance_to(at) < side * 1.4 + 32)
		var found := []
		for i in 90:
			var size := dice.randf_range(18, 26)
			var spot := at + Vector2.from_angle(dice.randf() * TAU) * side * dice.randf_range(0.7, 1.4)
			var which := dice.randf_range(0.0, 0.999)
			if found.size() == WILD or spot.x < 22 or spot.x > m.size.x - 22 or spot.y > _window(m).y - 30: continue
			if near.any(func(o): return spot.distance_to(o) < 32) or kept.any(func(box): return box.has_point(spot)): continue
			if not hills.any(func(h): return spot.distance_to(h[0]) < h[1] - 20): continue
			taken.append(spot)
			near.append(spot)
			found.append([spot, size, which])
		found.sort_custom(func(a, b): return a[0].y < b[0].y)
		_wild[p] = found
	return _wild

## The land around the places: grass in the dark, and what grew in the garden once it is lit.
static func _draw_wild(m: Control, lit: Dictionary, seen: Array, here: String) -> void:
	var side := _side(m)
	var spots := wild(m)
	# From under the title to the closer look, in heights of the whole map.
	var from: float = m.top + 60 - m.map_y
	var to: float = _window(m).y + 24 - m.map_y
	var plants := []
	for p in seen:
		var at := _at(m, p)
		# Since the moths got here: a flash, and then the plants spread outward.
		var since: float = m.t - m.walk_at - WALK if m.walk_at > 0 and p == here else 99.0
		var grown := planted(lit.get(p, {}))
		if lit.has(p): Art.glow(m, at, side * (1.4 + 0.06 * sin(m.t * 1.3 + at.x) + exp(-since * 1.6)), m.GOLD, 1.0)
		for w in spots[p]:
			if w[0].y < from or w[0].y > to: continue
			var q := clampf((since - w[0].distance_to(at) / side * 0.9 + 0.5) / 0.6, 0, 1) if not grown.is_empty() else 0.0
			# Whatever there was most of in the garden is seen most.
			if q > 0: plants.append([grown[int(w[2] * grown.size())], w[0], w[1] * (1.0 - pow(1.0 - q, 3) + 0.25 * sin(q * PI)), sin(m.t * 0.9 + w[2] * 30), 1.0, ""])
			else: Art.grass(m, w[0], w[1], m.SOIL_EDGE, w[2] < 0.5)
	Art.plants(m, plants)

static func walking(m: Control) -> bool:
	return m.walk_at > 0 and m.t < m.walk_at + WALK

static func draw(m: Control) -> void:
	var here := newest(m.data.road)
	var lit: Dictionary = m.data.road
	if walking(m):
		# The new light comes on when the moths get there.
		lit = lit.duplicate()
		lit.erase(here)
	var side := _side(m)
	var count := C.PLACES.keys().filter(func(p): return lit.has(p)).size()
	var view := _window(m)
	# All of the map is drawn where it would be at the start, and then moved.
	m.draw_set_transform(Vector2(0, m.map_y))
	# The hills get warmer with every light.
	for h in _hills(m): m.draw_circle(h[0], h[1], h[2].lerp(m.GOLD, 0.06 * count / C.PLACES.size()), true, -1.0, true)
	# The road comes from somewhere, and ends at the house.
	var before := _start(m)
	_trail(m, before, _at(m, first()), Color(m.GOLD, 0.8))
	for p in C.PLACES:
		var from := _at(m, p)
		for q in C.PLACES[p].to:
			if _seen(m, minf(from.y, _at(m, q).y), absf(from.y - _at(m, q).y)): _trail(m, from, _at(m, q), Color(m.GOLD, 0.95 if lit.has(q) else 0.45) if lit.has(p) else Color(m.DIM, 0.22))
	var seen := C.PLACES.keys().filter(func(p): return _seen(m, _at(m, p).y, side))
	_draw_wild(m, lit, seen, here)
	if is_open(last(), lit) and _seen(m, _house(m).y, side): Art.house(m, _house(m), side * 0.5, m.t, 1.0 if lit.has(last()) else 0.0)
	for p in seen: _draw_place(m, p, lit, side)
	# Moths that wait for their garden fly at the corner of their place. The ones that stay behind rest there.
	for p in seen:
		var moth := moth_of(p, m.data)
		if moth == "" or moth == m.friend() or not is_open(p, lit) or rests_at(moth, m.data) != p: continue
		var up := waiting(p, m.data) != ""
		Art.friend(m, moth, _at(m, p) - Vector2(side, side) * 0.52 + (Vector2(sin(m.t * 0.9) * 7, sin(m.t * 1.7) * 5) if up else Vector2.ZERO), 26, m.t, 1.0, up)
	# Wild plants stand at the other corner, until you have their seeds.
	Art.plants(m, seen.filter(func(p): return is_open(p, lit) and prize_at(p, m.data) != "").map(func(p):
		return [prize_at(p, m.data), _at(m, p) + Vector2(side, -side) * 0.5, 25, sin(m.t * 0.9 + _at(m, p).x), 1.0, "wild"]))
	if here != "":
		var from := before
		for p in C.PLACES:
			if C.PLACES[p].to.has(here) and lit.has(p): from = _at(m, p)
		var friend: String = m.friend()
		var moths := []
		for i in 5 + int(friend != "" and here != last()):
			var a: float = m.t * (0.5 + i * 0.06) + i * 1.3
			var at := _flight(m, from, _at(m, here), i, 5) + Vector2(cos(a) * side * 0.62, sin(a * 1.6) * side * 0.4 - side * 0.3)
			if i < 5: moths.append([at, 12, m.t * 0.6 + i, 1.0])
			else: Art.friend(m, friend, at, 24, m.t)
		Art.moths(m, moths)
		if m.data.road.has(last()):
			# Everyone who lives there now, in a wide ring. The one that flies along is with them only if you are there too.
			var home := _at(m, last())
			var all: Array = found(m.data).filter(func(o): return o != friend or here == last())
			if _seen(m, home.y, side * 2): Art.friends(m, range(all.size()).map(func(i):
				return [all[i], (_flight(m, from, home, i, all.size()) if here == last() else home) + _ring(m, i, all.size()), 24, m.t + i, 1.0, true]))
	m.draw_set_transform(Vector2.ZERO)
	# The map fades out under the title and above the closer look, and can't be touched there.
	_fade(m, 0.0, m.top + 84, view.x + 30, m.SKY)
	_fade(m, m.size.y, view.y, view.y - 26, m.SOIL)
	m.areas.append([Rect2(0, 0, m.size.x, m.top + 92), func(): pass])
	m.areas.append([Rect2(0, view.y - 10, m.size.x, m.size.y), func(): pass])
	m._text("The road home", Vector2(24, m.top + 26), 42, m.INK, HORIZONTAL_ALIGNMENT_LEFT)
	m._text("%d of %d places lit" % [count, C.PLACES.size()] if count < C.PLACES.size() else homecoming(m.data), Vector2(24, m.top + 68), 26, m.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_look(m)
	if m.data.won == 0: return
	var door := Rect2(m.size.x - 192, m.top, 170, 66)
	m._button(door, "", m._to_moths)
	m._text("Moths", door.get_center() + Vector2(26, 0), 28)
	Art.friend(m, m.friend() if m.friend() != "" else C.MOTHS.keys()[0], door.position + Vector2(38, 33), 23, m.t, 1.0, m.friend() != "")

## Where one of so many moths is between two places: they set out one after the other, and arrive together.
static func _flight(m: Control, from: Vector2, to: Vector2, i: int, of: int) -> Vector2:
	return _bend(from, to, smoothstep(0.0, 1.0, clampf((m.t - m.walk_at) / WALK * 1.4 - 0.4 * i / of, 0, 1)) if walking(m) else 1.0)

## Where one of so many moths is around the house and its garden, seen from the middle of the garden. The ring turns slowly.
static func _ring(m: Control, i: int, of: int) -> Vector2:
	var a: float = m.t * 0.12 + TAU * i / of
	return Vector2(cos(a) * 1.25, sin(a) * 1.3 - 0.4) * _side(m) + Vector2(0, sin(m.t * 1.6 + i * 1.9) * 5)

## A solid color from the edge of the screen to a height, which then fades to nothing.
static func _fade(m: Control, edge: float, solid: float, none: float, col: Color) -> void:
	for q in [[edge, solid, col], [solid, none, Color(col, 0.0)]]:
		m.draw_polygon(PackedVector2Array([Vector2(0, q[0]), Vector2(m.size.x, q[0]), Vector2(m.size.x, q[1]), Vector2(0, q[1])]), PackedColorArray([col, col, q[2], q[2]]))

## A small bed with a dot for each plant, stone and bit of water. Places further on are still a secret.
static func _draw_place(m: Control, p: String, lit: Dictionary, side: float) -> void:
	var at := _at(m, p)
	var open := is_open(p, lit)
	var bed := Rect2(at - Vector2(side, side) / 2, Vector2(side, side))
	var edge: Color = m.INK if m.place == p and open else m.GOLD if lit.has(p) else Color(m.GOLD, 0.45 + 0.3 * sin(m.t * 2.5)) if open else m.SOIL_EDGE
	m._box(bed, m.SKY if open else m.SOIL, 20, edge, 4 if m.place == p else 3)
	if not open:
		m._text("?", at, 40, Color(m.DIM, 0.35))
		return
	var ground := ground_of(p, lit)
	var cells: Array = lit.get(p, {}).get("cells", [])
	var prize := prize_at(p, m.data) if cells.is_empty() else ""
	Art.dots(m, "bed %s %s %s %s" % [bed, ground, cells, prize], func(): return range(25).map(func(i):
		var col: Color = {Rules.STONE: Art.ROCK, Rules.POND: Art.WATER.lightened(0.15), Rules.MOUND: Art.GRASS.lightened(0.25), Rules.HOUSE: Art.ROOF, Rules.RICH: Art.LOAM.lightened(0.15)}.get(ground[i], m.SOIL_EDGE)
		var plant: String = prize if prize != "" and i == C.FOUND[prize].at else grown(ground[i])
		if plant != "": col = Art.HUE[plant]
		if i < cells.size() and C.PLANTS.has(cells[i]): col = Art.HUE[cells[i]]
		return [bed.position + (Vector2(i % 5, i / 5) * 0.8 / 5 + Vector2(0.18, 0.18)) * side, side * (0.075 if plant != "" else 0.06), col]))
	var sign := _name_box(m, p)
	m._box(sign, Color(m.SKY, 0.75), 16)
	m._text(C.PLACES[p].name, sign.get_center(), 25, m.INK if m.place == p else m.DIM)
	m.areas.append([Rect2(bed.position + Vector2(0, m.map_y), bed.size).grow(18), m._pick_place.bind(p)])

## The chosen place up close, with what to know before going there, or the garden that grew there.
static func _draw_look(m: Control) -> void:
	var p: String = m.place
	var kept: Dictionary = m.data.road.get(p, {})
	var run: Dictionary = m.data.run
	var box := Rect2(22, m.bottom - 134 - LOOK, m.size.x - 44, LOOK)
	m._box(box, m.PANEL, 26)
	var bed := Rect2(box.position + Vector2(18, 36), Vector2(LOOK - 72, LOOK - 72))
	var ground := ground_of(p, m.data.road)
	var prize := prize_at(p, m.data)
	_draw_bed(m, bed, ground, kept.get("cells", []), -1, kept.get("with", []), prize if kept.is_empty() else "")
	var room := Rect2(bed.end.x + 18, box.position.y, box.end.x - bed.end.x - 36, LOOK)
	m._text(C.PLACES[p].name, Vector2(room.get_center().x, room.position.y + 42), 38, m.GOLD if not kept.is_empty() else m.INK)
	var line := "%d glow on %s" % [int(kept.get("glow", 0)), C.DIFFICULTY.get(kept.get("level"), C.DIFFICULTY.gentle).name] if not kept.is_empty() else about(p)
	var closed := is_closed(p, m.data)
	if closed: line = "Opens with %d moths. You have %d.\nGrant more wishes on the road." % [C.PLACES[p].moths, found(m.data).size()]
	m._para(line, Rect2(room.position + Vector2(0, 68), Vector2(room.size.x, 80)), 26, m.INK)
	var moth := moth_of(p, m.data)
	if p == last() and not kept.is_empty(): moth = m.friend()
	if moth != "":
		var up: bool = waiting(p, m.data) != "" or moth == m.friend()
		var wish := "Wishes for %s." % C.MOTHS[moth].wants
		if p == last(): wish = homecoming(m.data)
		elif waiting(p, m.data) == "": wish = "%s %s." % [C.MOTHS[moth].name, "flies with you" if up else "rests here" if rests_at(moth, m.data) == p else "lives at home now"]
		var lines: Array = m._split(wish, 24, room.size.x - 56)
		var wide: float = lines.map(func(s): return m.FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x).max()
		var y := box.end.y - 108
		Art.friend(m, moth, Vector2(room.get_center().x - wide / 2 - 10, y), 24, m.t, 1.0, up)
		for i in lines.size(): m._text(lines[i], Vector2(room.get_center().x + 22, y + (i - (lines.size() - 1) / 2.0) * 28), 24, Art.MOTH[moth])
	if prize != "":
		# Where a moth would be, or over it.
		line = "%s grows wild here." % C.PLANTS[prize].name
		var y := box.end.y - (108 if moth == "" else 152)
		Art.plant(m, prize, Vector2(room.get_center().x - m.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2 - 10, y), 19, sin(m.t * 0.9))
		m._text(line, Vector2(room.get_center().x + 22, y), 24, Art.HUE[prize].lightened(0.3))
	var go := Rect2(206, m.bottom - 110, m.size.x - 228, 110)
	m._menu_button(m.bottom - 110)
	if closed:
		m._button(go, "See the moths", m._to_moths, true, 40)
		return
	if run.get("place", "") == p:
		m._text("On %s" % m.run_level(), Vector2(room.get_center().x, box.end.y - 47), 28, m.DIM)
		m._button(go, "Continue night %d" % int(run.get("night", 1)), m._continue, true, 40)
		return
	m._draw_levels(Rect2(room.position.x, box.end.y - 76, room.size.x, 58), 10, 25, m.SOIL)
	if m.overlay == "leave": m._button(go, "Replaces your garden. Tap again.", m._go_to.bind(p), true, 28)
	else: m._button(go, "Light this place" if kept.is_empty() else "Grow it again", m._go_to.bind(p), true, 40)

## Between two places: the ground ahead, the garden behind, and one plant to take along.
static func draw_pack(m: Control) -> void:
	var kept := behind(m.data.road)
	var foot: float = m.bottom - 110
	var ahead := Rect2(22, m.top, m.size.x - 44, clampf(m.bottom - m.top - 1070, 150, 210))
	m._box(ahead, m.PANEL, 26)
	var small := ahead.size.y - 28
	_draw_bed(m, Rect2(ahead.position + Vector2(14, 14), Vector2(small, small)), "".join(C.PLACES[m.place].ground), [], -1, [], prize_at(m.place, m.data))
	var middle := (ahead.position.x + small + 14 + ahead.end.x) / 2
	m._text("On to %s" % C.PLACES[m.place].name, Vector2(middle, ahead.get_center().y - 28), 36, m.INK)
	m._para(about(m.place), Rect2(middle - 230, ahead.get_center().y - 10, 460, 80), 25, m.INK)
	var room := Rect2(22, ahead.end.y + 74, m.size.x - 44, foot - 176 - ahead.end.y - 74)
	var side := minf(room.size.x, room.size.y)
	var bed := Rect2(room.get_center() - Vector2(side, side) / 2, Vector2(side, side))
	m._text("Which plant comes along?", Vector2(m.size.x / 2, bed.position.y - 36), 38, m.INK)
	_draw_bed(m, bed, kept.ground, kept.cells, m.along_at, kept.get("with", []))
	for i in 25:
		if C.PLANTS.has(kept.cells[i]): m.areas.append([Rect2(bed.position + Vector2(i % 5, i / 5) * side / 5, Vector2(side, side) / 5), m.note.bind(C.OLD_TEXT) if C.OLD.has(kept.ground[i]) else m.note.bind(C.WEED_TEXT) if kept.cells[i] == C.WEED else m._pick_traveler.bind(i)])
	m._button(Rect2(22, foot, 170, 110), "Back", m._back, false, 34)
	if m.along_at < 0:
		m._text("Tap one in your garden.", Vector2(m.size.x / 2, foot - 88), 30, m.DIM)
		return
	var kind: String = kept.cells[m.along_at]
	m._text(C.PLANTS[kind].name, Vector2(m.size.x / 2, foot - 142), 34, Art.HUE[kind].lightened(0.3))
	m._text(C.PLANTS[kind].text, Vector2(m.size.x / 2, foot - 100), 26, m.DIM)
	m._text(traveler_text(kind), Vector2(m.size.x / 2, foot - 60), 27, m.INK)
	m._button(Rect2(206, foot, m.size.x - 228, 110), "Set out", m._new_run.bind(m.place, kind), true, 40)

static func traveler_text(kind: String) -> String:
	return C.TRAVELER.text % [C.PLANTS[kind].name, C.TRAVELER.glow]

## Everyone met so far, and the one being looked at up close: what it does for you, and where to find it.
static func draw_moths(m: Control) -> void:
	var foot: float = m.bottom - 110
	var mid: float = m.size.x / 2
	m._text("Who flies with you?", Vector2(24, m.top + 26), 42, m.INK, HORIZONTAL_ALIGNMENT_LEFT)
	var line := "One moth at a time comes along and helps."
	if is_open(last(), m.data.road): line = "The way home opens with %d moths. You have %d." % [C.PLACES[last()].moths, found(m.data).size()] if is_closed(last(), m.data) else "One at a time comes along. At home, all of them help."
	m._text(line, Vector2(24, m.top + 72), 26, m.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	# Five in a row, down where the thumb is.
	var all := C.MOTHS.keys()
	var side := minf((m.size.x - 44 - 4 * 12) / 5, 126.0)
	var first := Vector2(mid - side * 2.5 - 24, foot - 26 - ceili(all.size() / 5.0) * (side + 12))
	for i in all.size(): _draw_tile(m, all[i], Rect2(first + Vector2(i % 5, i / 5) * (side + 12), Vector2(side, side)))
	var moth: String = m.moth_at
	var it = C.MOTHS[moth]
	var space: float = first.y - 22 - m.top - 112
	var box := Rect2(22, m.top + 112, m.size.x - 44, minf(space, 560))
	box.position.y += (space - box.size.y) / 2
	m._box(box, m.PANEL, 26)
	var mine: bool = moth == m.friend()
	var found: bool = m.data.moths.has(moth)
	var back := Rect2(22, foot, m.size.x - 44, 110)
	var room := box.size.x - 60
	var lines := []
	if is_open(it.place, m.data.road):
		var at := box.position + Vector2(box.size.x / 2, 122)
		Art.friend(m, moth, at + Vector2(0, sin(m.t * 1.6) * 4 if mine or not found else 0.0), 92, m.t, 1.0, mine or not found)
		m._text(it.name, Vector2(mid, at.y + 126), 46, Art.MOTH[moth])
		m._text("Flies with you" if mine else ("Rests at %s" if found else "Waits at %s") % C.PLACES[rests_at(moth, m.data)].name, Vector2(mid, at.y + 170), 27, m.GOLD if mine else m.DIM)
		lines = m._split(it.text, 29, room).map(func(s): return [s, m.INK])
		if it.has("brings"): lines += m._split(C.PLANTS[it.brings].text, 26, room).map(func(s): return [s, Art.HUE[it.brings].lightened(0.3)])
		if it.help == "dig": lines += m._split(C.GROUND[Rules.POND].text, 26, room).map(func(s): return [s, Art.MOON.wide])
		if not found: lines += m._split("Wishes for %s." % it.wants, 29, room).map(func(s): return [s, Art.MOTH[moth]])
		var y := (at.y + 194 + box.end.y) / 2 - (lines.size() - 1) * 19
		for i in lines.size(): m._text(lines[i][0], Vector2(mid, y + i * 38), 29 if lines[i][1] == m.INK or lines[i][1] == Art.MOTH[moth] else 26, lines[i][1])
		if not mine:
			back.size.x = 170
			var go := Rect2(206, foot, m.size.x - 228, 110)
			if found: m._button(go, "Take %s along" % it.name, m._take_moth.bind(moth), true, 40)
			else: m._button(go, "Show me the place", m._see_place.bind(it.place), true, 40)
	else:
		m._text("?", box.get_center() - Vector2(0, 40), 110, Color(m.DIM, 0.4))
		m._text("Another one waits further down the road.", box.get_center() + Vector2(0, 60), 28, m.DIM)
	if mine and not m.data.run.is_empty() and not helps_in(m.data.run, moth): m._text("From your next garden on.", Vector2(mid, box.end.y - 26), 25, m.DIM)
	m._button(back, "Back to the road" if back.size.x > 200 else "Back", m._back, back.size.x > 200, 40 if back.size.x > 200 else 34)

## One of many on that page.
static func _draw_tile(m: Control, moth: String, tile: Rect2) -> void:
	var found: bool = m.data.moths.has(moth)
	m._box(tile, m.PANEL if found else m.SOIL, 24, m.INK if moth == m.moth_at else m.GOLD if moth == m.friend() else Color.TRANSPARENT, 4)
	if is_open(C.MOTHS[moth].place, m.data.road):
		Art.friend(m, moth, tile.get_center() - Vector2(0, 14), 38, m.t, 1.0, moth == m.friend() or not found)
		m._text(C.MOTHS[moth].name, Vector2(tile.get_center().x, tile.end.y - 20), 21, Art.MOTH[moth] if moth == m.friend() else m.DIM)
	else: m._text("?", tile.get_center(), 46, Color(m.DIM, 0.4))
	m.areas.append([tile, m._look_at_moth.bind(moth)])

## What is new, each on a card that leads there.
static func draw_news(m: Control) -> void:
	var foot: float = m.bottom - 110
	m._text("What's new", Vector2(24, m.top + 26), 42, m.INK, HORIZONTAL_ALIGNMENT_LEFT)
	m._text("Tap one to go there." + (" More waits down the road." if m.news_ahead else ""), Vector2(24, m.top + 72), 26, m.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	var space := Rect2(22, m.top + 112, m.size.x - 44, foot - 22 - m.top - 112)
	var step := minf(270.0, space.size.y / m.news.size())
	for i in m.news.size():
		var n: Dictionary = m.news[i]
		var card := Rect2(space.position.x, space.get_center().y + (i - m.news.size() / 2.0) * step + 8, space.size.x, step - 16)
		m._box(card, m.PANEL, 26)
		var side := card.size.y - 44
		var left := Rect2(card.position + Vector2(22, 22), Vector2(side, side))
		if n.to != "moths": _draw_bed(m, left, "".join(C.PLACES[n.to].ground), [])
		else:
			# Only those the player can meet already.
			var near := C.MOTHS.keys().filter(func(o): return is_open(C.MOTHS[o].place, m.data.road)).slice(0, 3)
			for k in near.size():
				var at := left.get_center() + (Vector2.ZERO if near.size() == 1 else Vector2.from_angle(TAU * k / near.size() - PI / 2) * side * 0.27)
				Art.friend(m, near[k], at + Vector2(0, sin(m.t * 1.6 + k * 2.0) * 4), side * (0.42 if near.size() == 1 else 0.24), m.t + k, 1.0, true)
		var room := Rect2(left.end.x + 20, card.position.y, card.end.x - left.end.x - 40, card.size.y)
		m._text(news_name(n), Vector2(room.get_center().x, room.get_center().y - 66), 38, m.GOLD)
		m._para(n.text, Rect2(room.position.x, room.get_center().y - 32, room.size.x, 130), 27, m.INK)
		m.areas.append([card, m._go_to_news.bind(n)])
	m._button(Rect2(22, foot, m.size.x - 44, 110), "Back to the menu", m._back, true, 40)
