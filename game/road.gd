extends RefCounted
## The road home: a map where every place is a garden, and a lit place keeps the garden that lit it.
## Drawn onto the main screen, which is always called m here. Progress lives in the save under "road":
## place -> {"cells": 25 kinds or "", "ground", "glow", "level", "n": how many places were lit before it}.
const C := preload("res://game/content.gd")
const Art := preload("res://game/art.gd")
const Rules := preload("res://game/rules.gd")
const WALK := 1.6              # Seconds the moths take to a new light.
const LOOK := 238.0            # Height of the closer look at one place, above the buttons.
## Hills behind the road, the furthest first: across, crest, size, color.
const HILLS := [
	[0.25, -0.52, 560.0, Color("2a2652")], [0.95, -0.26, 520.0, Color("282a55")], [0.0, -0.02, 500.0, Color("26284f")],
	[0.95, 0.30, 460.0, Color("242648")], [0.1, 0.52, 520.0, Color("212646")], [0.8, 0.74, 640.0, Color("1f2744")],
]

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

## Keeps the finished garden, unless a better one is already there. A harder level is always better.
static func remember(lit: Dictionary, r: Object) -> bool:
	var old = lit.get(r.place, {})
	var levels := C.DIFFICULTY.keys()
	var was := levels.find(old.get("level", ""))
	var now := levels.find(r.difficulty)
	if now < was or (now == was and r.last_glow <= int(old.get("glow", 0))): return false
	lit[r.place] = {"cells": r.cells.map(func(c): return "" if c == null else c.k), "ground": r.ground,
		"glow": r.last_glow, "level": r.difficulty, "n": int(old.get("n", lit.size()))}
	return true

## What to know about a place, in a line for each kind of ground.
static func about(place: String) -> String:
	var ground := "".join(C.PLACES[place].ground)
	if place == first(): return "A good place to begin."
	var lines := C.GROUND.keys().filter(func(g): return ground.contains(g)).map(func(g): return C.GROUND[g].text)
	if C.OLD.keys().any(func(g): return ground.contains(g)): lines.append(C.OLD_TEXT)
	return "\n".join(lines)

## The garden whose plants can come along to the next place: the one where the moths rest. {} if there is none.
static func behind(lit: Dictionary) -> Dictionary:
	var kept: Dictionary = lit.get(newest(lit), {})
	return kept if kept.get("cells", []).any(func(k): return C.PLANTS.has(k)) else {}

# --- Drawing -----------------------------------------------------------------

## One plot to plant on, or the bed of an old plant. lit is how much moonlight falls on it, from 0 to 1.
static func draw_plot(m: Control, cell: Rect2, letter: String, edge := Color.TRANSPARENT, lit := 0.0) -> void:
	if letter == Rules.STONE or letter == Rules.POND: return
	var col: Color = {Rules.SOIL: m.SOIL, Rules.MOUND: Art.GRASS}.get(letter, Art.MOSS).lerp(m.SOIL_LIT, lit)
	var side := cell.size.x
	if letter == Rules.MOUND:
		m._box(Rect2(cell.position + Vector2(0, side * 0.05), cell.size), Art.GRASS.darkened(0.45), int(side / 2))
		m._box(Rect2(cell.position, cell.size - Vector2(0, side * 0.03)), col, int(side / 2), edge if edge.a > 0 else Art.GRASS.lightened(0.12))
	else: m._box(cell, col, int(side * 0.17), edge)

## Stones and water, for a garden of any size.
static func draw_ground(m: Control, board: Rect2, ground: String) -> void:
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
		elif ground[i] == Rules.POND: Art.ripples(m, at, step * 0.4, m.t + i * 1.7)

## A whole garden, large or small. The plot "chosen" is lit up.
static func _draw_bed(m: Control, bed: Rect2, ground: String, cells: Array, chosen := -1) -> void:
	var step := bed.size.x / 5.0
	for i in 25:
		draw_plot(m, Rect2(bed.position + Vector2(i % 5, i / 5) * step, Vector2(step, step)).grow(-step * 0.05), ground[i], m.GOLD if i == chosen else Color.TRANSPARENT)
	draw_ground(m, bed, ground)
	for i in 25:
		var old := C.OLD.has(ground[i])
		var kind: String = cells[i] if i < cells.size() else C.OLD[ground[i]].k if old else ""
		var draw := Art.old if old else Art.plant
		if C.PLANTS.has(kind): draw.call(m, kind, bed.position + (Vector2(i % 5, i / 5) + Vector2(0.5, 0.5)) * step, step * (0.46 if i == chosen else 0.42), sin(m.t * 0.9 + i * 1.3), 1.0 if chosen < 0 or kind == cells[chosen] else 0.3)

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

## How far the map can move down, until the last place is at the top.
static func reach(m: Control) -> float:
	return maxf(0.0, _window(m).x + _side(m) / 2 - C.PLACES.keys().map(func(p): return _at(m, p).y).min())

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

static func _trail(m: Control, a: Vector2, b: Vector2, col: Color, last := 1.0) -> void:
	Art.dots(m, "trail %s %s %s" % [a, b, last], func():
		var n := int(a.distance_to(b) / 19.0)
		return range(1, n).map(func(i): return [_bend(a, b, float(i) / n), 3.6, Color(1, 1, 1, lerpf(1.0, last, float(i) / n))]), col)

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
	# Hills, the furthest first, warmer with every light.
	for i in HILLS.size():
		var hill: Color = HILLS[i][3].lerp(m.GOLD, 0.06 * count / C.PLACES.size())
		m.draw_circle(Vector2(HILLS[i][0] * m.size.x, m.top + HILLS[i][1] * (m.bottom - m.top - LOOK) + HILLS[i][2] * 0.62), HILLS[i][2], hill, true, -1.0, true)
	# The road comes from somewhere, and doesn't end here.
	var start := _at(m, first())
	var before := start + Vector2(-150, 170)
	_trail(m, before, start, Color(m.GOLD, 0.8))
	for p in C.PLACES:
		var from := _at(m, p)
		if C.PLACES[p].to.is_empty(): _trail(m, from, Vector2(m.size.x + 10, from.y - side), Color(m.GOLD, 0.7) if lit.has(p) else Color(m.DIM, 0.35), 0.0)
		for q in C.PLACES[p].to:
			if _seen(m, minf(from.y, _at(m, q).y), absf(from.y - _at(m, q).y)): _trail(m, from, _at(m, q), Color(m.GOLD, 0.95 if lit.has(q) else 0.45) if lit.has(p) else Color(m.DIM, 0.22))
	for p in C.PLACES:
		if _seen(m, _at(m, p).y, side): _draw_place(m, p, lit, side)
	if here != "":
		var from := before
		for p in C.PLACES:
			if C.PLACES[p].to.has(here) and lit.has(p): from = _at(m, p)
		for i in 5:
			var q := smoothstep(0.0, 1.0, clampf((m.t - m.walk_at) / WALK * 1.4 - i * 0.08, 0, 1)) if walking(m) else 1.0
			var a: float = m.t * (0.5 + i * 0.06) + i * 1.3
			Art.moth(m, _bend(from, _at(m, here), q) + Vector2(cos(a) * side * 0.62, sin(a * 1.6) * side * 0.4 - side * 0.3), 12, m.t * 0.6 + i, 1.0)
	m.draw_set_transform(Vector2.ZERO)
	# The map fades out under the title and above the closer look, and can't be touched there.
	_fade(m, 0.0, m.top + 84, view.x + 30, m.SKY)
	_fade(m, m.size.y, view.y, view.y - 26, m.SOIL)
	m.areas.append([Rect2(0, 0, m.size.x, m.top + 92), func(): pass])
	m.areas.append([Rect2(0, view.y - 10, m.size.x, m.size.y), func(): pass])
	m._text("The road home", Vector2(24, m.top + 26), 42, m.INK, HORIZONTAL_ALIGNMENT_LEFT)
	m._text("%d of %d places lit" % [count, C.PLACES.size()] if count < C.PLACES.size() else "All lit. The road goes on.", Vector2(24, m.top + 68), 26, m.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_look(m)

## A solid color from the edge of the screen to a height, which then fades to nothing.
static func _fade(m: Control, edge: float, solid: float, none: float, col: Color) -> void:
	for q in [[edge, solid, col], [solid, none, Color(col, 0.0)]]:
		m.draw_polygon(PackedVector2Array([Vector2(0, q[0]), Vector2(m.size.x, q[0]), Vector2(m.size.x, q[1]), Vector2(0, q[1])]), PackedColorArray([col, col, q[2], q[2]]))

## A small bed with a dot for each plant, stone and bit of water. Places further on are still a secret.
static func _draw_place(m: Control, p: String, lit: Dictionary, side: float) -> void:
	var at := _at(m, p)
	var open := is_open(p, lit)
	var bed := Rect2(at - Vector2(side, side) / 2, Vector2(side, side))
	if lit.has(p):
		var fresh := exp(-(m.t - m.walk_at - WALK) * 1.6) if m.walk_at > 0 and p == newest(lit) else 0.0
		Art.glow(m, at, side * (1.4 + 0.06 * sin(m.t * 1.3 + at.x) + fresh), m.GOLD, 1.0)
	var edge: Color = m.INK if m.place == p and open else m.GOLD if lit.has(p) else Color(m.GOLD, 0.45 + 0.3 * sin(m.t * 2.5)) if open else m.SOIL_EDGE
	m._box(bed, m.SKY if open else m.SOIL, 20, edge, 4 if m.place == p else 3)
	if not open:
		m._text("?", at, 40, Color(m.DIM, 0.35))
		return
	var ground := "".join(C.PLACES[p].ground)
	var cells: Array = lit.get(p, {}).get("cells", [])
	Art.dots(m, "bed %s %s %s" % [bed, ground, cells], func(): return range(25).map(func(i):
		var col: Color = {Rules.STONE: Art.ROCK, Rules.POND: Art.WATER.lightened(0.15), Rules.MOUND: Art.GRASS.lightened(0.25)}.get(ground[i], m.SOIL_EDGE)
		if C.OLD.has(ground[i]): col = Art.HUE[C.OLD[ground[i]].k]
		if i < cells.size() and C.PLANTS.has(cells[i]): col = Art.HUE[cells[i]]
		return [bed.position + (Vector2(i % 5, i / 5) * 0.8 / 5 + Vector2(0.18, 0.18)) * side, side * (0.075 if C.OLD.has(ground[i]) else 0.06), col]))
	var name: String = C.PLACES[p].name
	var wide: float = m.FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 24
	m._box(Rect2(at.x - wide / 2, at.y + side / 2 + 4, wide, 32), Color(m.SKY, 0.75), 16)
	m._text(name, at + Vector2(0, side / 2 + 20), 25, m.INK if m.place == p else m.DIM)
	m.areas.append([Rect2(bed.position + Vector2(0, m.map_y), bed.size).grow(18), m._pick_place.bind(p)])

## The chosen place up close, with what to know before going there, or the garden that grew there.
static func _draw_look(m: Control) -> void:
	var p: String = m.place
	var kept: Dictionary = m.data.road.get(p, {})
	var run: Dictionary = m.data.run
	var box := Rect2(22, m.bottom - 134 - LOOK, m.size.x - 44, LOOK)
	m._box(box, m.PANEL, 26)
	var bed := Rect2(box.position + Vector2(18, 18), Vector2(LOOK - 36, LOOK - 36))
	var ground: String = kept.get("ground", "".join(C.PLACES[p].ground))
	_draw_bed(m, bed, ground, kept.get("cells", []))
	var room := Rect2(bed.end.x + 18, box.position.y, box.end.x - bed.end.x - 36, LOOK)
	m._text(C.PLACES[p].name, Vector2(room.get_center().x, room.position.y + 42), 38, m.GOLD if not kept.is_empty() else m.INK)
	var line := "%d glow on %s" % [int(kept.get("glow", 0)), C.DIFFICULTY.get(kept.get("level"), C.DIFFICULTY.gentle).name] if not kept.is_empty() else about(p)
	m._para(line, Rect2(room.position + Vector2(0, 68), Vector2(room.size.x, 80)), 26, m.INK)
	var go := Rect2(206, m.bottom - 110, m.size.x - 228, 110)
	m._button(Rect2(22, m.bottom - 110, 170, 110), "Menu", m._to_menu, false, 34)
	if run.get("place", "") == p:
		m._text("On %s" % C.DIFFICULTY[run.get("difficulty", "gentle")].name, Vector2(room.get_center().x, box.end.y - 47), 28, m.DIM)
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
	_draw_bed(m, Rect2(ahead.position + Vector2(14, 14), Vector2(small, small)), "".join(C.PLACES[m.place].ground), [])
	var middle := (ahead.position.x + small + 14 + ahead.end.x) / 2
	m._text("On to %s" % C.PLACES[m.place].name, Vector2(middle, ahead.get_center().y - 28), 36, m.INK)
	m._para(about(m.place), Rect2(middle - 230, ahead.get_center().y - 10, 460, 80), 25, m.INK)
	var room := Rect2(22, ahead.end.y + 74, m.size.x - 44, foot - 176 - ahead.end.y - 74)
	var side := minf(room.size.x, room.size.y)
	var bed := Rect2(room.get_center() - Vector2(side, side) / 2, Vector2(side, side))
	m._text("Which plant comes along?", Vector2(m.size.x / 2, bed.position.y - 36), 38, m.INK)
	_draw_bed(m, bed, kept.ground, kept.cells, m.along_at)
	for i in 25:
		if C.PLANTS.has(kept.cells[i]): m.areas.append([Rect2(bed.position + Vector2(i % 5, i / 5) * side / 5, Vector2(side, side) / 5), m.note.bind(C.OLD_TEXT) if C.OLD.has(kept.ground[i]) else m._pick_traveler.bind(i)])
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
