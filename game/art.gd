extends RefCounted
## Draws the plants. All shapes, no image files. r is about half a plot.
## Each drawing is turned into triangles once. After that, showing it is a single step for the phone.

const HUE := {
	"candle": Color("ffb454"), "huddle": Color("ff7e8a"), "hermit": Color("b99cff"),
	"wall": Color("7ddf8c"), "choir": Color("6cc7ff"), "lantern": Color("ffe27a"),
	"gossip": Color("ff9ad9"), "mirror": Color("d5e6f5"), "elder": Color("4fd6b8"),
	"stray": Color("c6e85c"), "murk": Color("a56f9c"),
	"shade": Color("7f86ff"), "echo": Color("dc8cff"), "arch": Color("f3dfb4"), "bean": Color("ff6b45"),
}
const SHADE := Color("05060f")     # Around a weed it's dark, not light.
const MOON := {"harvest": Color("ffb066"), "wide": Color("a9c8ff"), "beam": Color("fff6d8")}
const MOTH := {"magpie": Color("ffd89a"), "brick": Color("ff9f7d"), "drinker": Color("e8dc6a"),
	"herald": Color("f2a7c3"), "lackey": Color("e3b98c"), "footman": Color("b9cfe6"), "luna": Color("b4f0b8"),
	"ghost": Color("e9eeff"), "truelove": Color("dba4f2"), "oldlady": Color("cbb9a4"),
	"alchymist": Color("86d9cf"), "sallow": Color("ffc04d"), "emperor": Color("c7b6ff")}
const PALE := Color("a4b7ff")      # What is left of a plant. Blue, because a Mirrorleaf is nearly white.
const STEM := Color("3f7a63")
const CLAY := Color("b9775a")
const ROCK := Color("707a9c")
const ROOF := Color("a8584f")
const WATER := Color("2b5c94")
const GRASS := Color("2c4d52")     # Mounds.
const MOSS := Color("233f45")      # Under old plants.
const LOAM := Color("4d3a3a")      # Rich soil.
const FOOT := Vector2(0, 0.62)     # Where a plant stands. It sways above this.
const SOFT := 1.25                 # How many pixels an edge takes to fade out.
static var _halo: GradientTexture2D
static var _made := {}             # Name and size -> the finished drawing.

## Collects one drawing. Places and widths are in units of r.
class Pen:
	var r := 1.0
	var _points := PackedVector2Array()
	var _colors := PackedColorArray()
	var _corners := PackedInt32Array()

	## A filled outline with a soft edge. fat moves the edge outward by that many pixels.
	func shape(line: PackedVector2Array, col: Color, fat := 0.0) -> void:
		var n := line.size()
		var first := _points.size()
		var turn := -1.0 if Geometry2D.is_polygon_clockwise(line) else 1.0
		var inner := PackedVector2Array()
		for i in n:
			var side := (line[(i + 1) % n] - line[i]).normalized().orthogonal() * turn
			var out := ((line[i] - line[i - 1]).normalized().orthogonal() * turn + side).normalized()
			out /= maxf(0.5, out.dot(side))
			inner.append(line[i] * r + out * fat)
			_points.append_array([inner[i], inner[i] + out * SOFT])
			_colors.append_array([col, Color(col, 0.0)])
			var a := first + i * 2
			var b := first + (i + 1) % n * 2
			_corners.append_array([a, a + 1, b, b, a + 1, b + 1])
		for i in Geometry2D.triangulate_polygon(inner): _corners.append(first + i * 2)

	func oval(at: Vector2, size: Vector2, turn: float, col: Color, fat := 0.75) -> void:
		var n := clampi(int(maxf(size.x, size.y) * r) + 8, 10, 28)
		var line := PackedVector2Array()
		for i in n: line.append(Vector2.from_angle(TAU * i / n))
		shape(Transform2D(turn, size, 0.0, at) * line, col, fat)

	func dot(at: Vector2, size: float, col: Color) -> void:
		oval(at, Vector2(size, size), 0.0, col, 0.0)

	func petal(at: Vector2, length: float, width: float, turn: float, col: Color) -> void:
		oval(at + Vector2(0, -length * 0.5).rotated(turn), Vector2(width, length) * 0.5, turn, col)

	func stroke(line: PackedVector2Array, width: float, col: Color) -> void:
		var there := PackedVector2Array()
		var back := PackedVector2Array()
		for i in line.size():
			var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * width * 0.5
			there.append(line[i] + side)
			back.append(line[i] - side)
		back.reverse()
		shape(there + back, col)

	## Gives a whole drawing one color, and leaves light and shadow.
	func fade(to: Color) -> void:
		for i in _colors.size(): _colors[i] = Color(to * (0.62 + 0.38 * _colors[i].get_luminance()), _colors[i].a)

	func mesh() -> ArrayMesh:
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = _points
		parts[Mesh.ARRAY_COLOR] = _colors
		parts[Mesh.ARRAY_INDEX] = _corners
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		return m

static func halo() -> GradientTexture2D:
	if _halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = g
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 128
		_halo.height = 128
	return _halo

static func glow(c: CanvasItem, at: Vector2, r: float, col: Color, a: float) -> void:
	c.draw_texture_rect(halo(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, Color(col, a))

## Shows a drawing. It is made for the nearest power of two and scaled from there, so edges stay sharp.
static func _show(c: CanvasItem, name: String, at: Vector2, r: float, tint := Color.WHITE, lean := 0.0, wide := 1.0) -> void:
	if r < 0.5: return
	var made_for := pow(2.0, roundf(log(r) / log(2.0)))
	var key := name + str(made_for)
	if not _made.has(key):
		var p := Pen.new()
		p.r = made_for
		_draw(p, name)
		_made[key] = p.mesh()
	var k := r / made_for
	c.draw_mesh(_made[key], null, Transform2D(Vector2(k * wide, 0), Vector2(-lean * k, k), at + Vector2(lean * FOOT.y * r, 0)), tint)

static func plant(c: CanvasItem, kind: String, at: Vector2, r: float, sway := 0.0, lit := 1.0, how := "") -> void:
	plants(c, [[kind, at, r, sway, lit, how]])

## Many plants, each [kind, at, r, sway, lit, how]. "how" is "" for most of them. Others are
## "came", from another garden: it stays in the pot it traveled in. Or
## "old", here for longer than anyone remembers: larger, with moss around its foot. Or
## "wild", from the road and nobody's yet: in tall grass that has gone to seed.
## All light comes first and then all shapes, which takes the phone far fewer steps than one plant after the other.
static func plants(c: CanvasItem, list: Array) -> void:
	for p in list: _plant(c, p[0], p[1], p[2], p[3], p[4], p[5], true)
	for p in list: _plant(c, p[0], p[1], p[2], p[3], p[4], p[5], false)

## Two plants that share a plot, for that list: the one given and another behind its shoulder. "how" is for the other one.
static func pair(p: Array, other: String, how := "") -> Array:
	var side: Vector2 = Vector2(0.4, 0.1) * p[2]
	return [[other, p[1] + side * Vector2(1, -1), p[2] * 0.74, -p[3], p[4], how], [p[0], p[1] - side * Vector2(1, -1), p[2] * 0.78, p[3], p[4], p[5]]]

static func _plant(c: CanvasItem, kind: String, foot: Vector2, side: float, sway: float, lit: float, how: String, light: bool) -> void:
	var at := foot
	var r := side
	if how == "came":
		at.y -= 0.28 * side
		r *= 0.86
	elif how == "old":
		at.y -= 0.06 * side
		r *= 1.2
		sway *= 0.4
	if light: glow(c, at + Vector2(sway * 0.1, -0.12) * r, r * 1.5, HUE.get(kind, Color.WHITE) if kind != "murk" else SHADE, 0.55 * lit)
	else:
		_show(c, kind, at, r, Color.WHITE, sway * 0.08)
		if how == "came": pot(c, foot + Vector2(0, 0.62) * side, side * 0.46)
		elif how == "old": _show(c, "moss", foot, side)
		elif how == "wild": _show(c, "tall grass", foot, side, Color.WHITE, sway * 0.16)

## A faint small one, where a plant will grow, or where one just went.
static func sprout(c: CanvasItem, kind: String, at: Vector2, r: float, a := 0.6) -> void:
	_show(c, kind, at, r, Color(1, 1, 1, a))

## The runner a plant sends over to a new one. much is how far it has come, from 0 to 1.
static func runner(c: CanvasItem, kind: String, from: Vector2, to: Vector2, much: float, width: float, a: float) -> void:
	c.draw_polyline(_arc(from, to, Vector2(0, -0.22 * from.distance_to(to)), much), Color(HUE[kind].darkened(0.3), a), width, true)

## A thread that ties two plants, with a knot in the middle. It bends away from the middle of the garden,
## so that one along a row isn't hidden behind the plants there.
static func thread(c: CanvasItem, from: Vector2, to: Vector2, middle: Vector2, much: float, width: float, a: float) -> void:
	if from.distance_to(to) < 1.0: return
	var side := (to - from).orthogonal() * 0.13
	if side.dot(middle - (from + to) / 2) > 0: side = -side
	c.draw_polyline(_arc(from, to, side, much), Color(MOTH.truelove, a), width, true)
	if much >= 1.0: _show(c, "knot", (from + to) / 2 + side, width * 4.0, Color(1, 1, 1, a))

static func _arc(from: Vector2, to: Vector2, bow: Vector2, much: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 17:
		var q := much * i / 16.0
		line.append(from.lerp(to, q) + bow * 4.0 * q * (1.0 - q))
	return line

## All that is left of a plant: its light, which never stands quite still.
static func ghost(c: CanvasItem, kind: String, at: Vector2, r: float, t: float, a: float) -> void:
	var up := Vector2(sin(t * 0.8) * 0.06, -0.06 + sin(t * 1.3) * 0.06) * r
	glow(c, at + up, r * 1.9, PALE, 0.9 * a)
	_show(c, "ghostly " + kind, at + up, r, Color(1, 1, 1, minf(1.0, a) * (0.62 + 0.12 * sin(t * 1.7))))

static func grass(c: CanvasItem, at: Vector2, r: float, col: Color, turned: bool) -> void:
	_show(c, "grass", at, r, col, 0.0, -1.0 if turned else 1.0)

static func pot(c: CanvasItem, at: Vector2, r: float) -> void:
	_show(c, "pot", at, r)

static func dot(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	_show(c, "dot", at, r, col)

static func stones(c: CanvasItem, at: Vector2, r: float, turn: int) -> void:
	_show(c, "stones" if turn % 2 == 0 else "stones2", at, r)

## The house at the end of the road. "warm" is how much light there is in its windows, from 0 to 1. Smoke goes up with it.
static func house(c: CanvasItem, at: Vector2, r: float, t: float, warm: float) -> void:
	if warm > 0:
		glow(c, at + Vector2(0, 0.15) * r, r * 2.3, HUE.candle, 0.75 * warm)
		for i in 3:
			var q := fmod(t * 0.2 + i / 3.0, 1.0)
			dot(c, at + Vector2(0.4 + sin(t * 0.7 + i * 2.0) * 0.16 * q, -0.95 - 0.75 * q) * r, (0.08 + 0.12 * q) * r, Color(0.8, 0.83, 0.95, 0.4 * warm * sin(q * PI)))
	_show(c, "house", at, r)
	if warm > 0: _show(c, "windows", at, r, Color(1, 1, 1, warm))

## Crumbs of rich soil.
static func loam(c: CanvasItem, at: Vector2, r: float, turned: bool) -> void:
	_show(c, "loam", at, r, Color.WHITE, 0.0, -1.0 if turned else 1.0)

## Light that wanders over the water.
static func ripples(c: CanvasItem, at: Vector2, r: float, t: float) -> void:
	_show(c, "ripples", at + Vector2(sin(t * 0.5) * 0.14 * r, 0), r, Color(1, 1, 1, 0.55 + 0.3 * sin(t * 0.9)))

## Many dots as a single drawing: each is [place, size, color]. Give it the same name only for the same dots.
static func dots(c: CanvasItem, name: String, list: Callable, tint := Color.WHITE) -> void:
	if not _made.has(name):
		var p := Pen.new()
		for d in list.call(): p.dot(d[0], d[1], d[2])
		_made[name] = p.mesh()
	c.draw_mesh(_made[name], null, Transform2D.IDENTITY, tint)

## A small star with four points.
static func spark(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	_show(c, "spark", at, r, col)

## Many moths, each [at, size, time, how much of it can be seen]. Their light comes first too.
static func moths(c: CanvasItem, list: Array) -> void:
	for m in list: glow(c, m[0], m[1] * 3.0, Color("fff3cf"), 0.35 * m[3])
	for m in list:
		_show(c, "wings", m[0], m[1], Color(1, 1, 1, m[3]), 0.0, 0.55 + 0.45 * absf(sin(m[2] * 14.0)))
		_show(c, "body", m[0], m[1], Color(1, 1, 1, m[3]))

## A moth with a name, large enough to know it by. Asleep, it holds its wings still and hardly glows.
static func friend(c: CanvasItem, who: String, at: Vector2, r: float, t: float, a := 1.0, awake := true) -> void:
	friends(c, [[who, at, r, t, a, awake]])

## Many of them, each [who, at, r, t, a, awake]. Their light comes first, as for plants.
static func friends(c: CanvasItem, list: Array) -> void:
	for f in list: glow(c, f[1], f[2] * 2.0, MOTH[f[0]], (0.6 if f[5] else 0.15) * f[4])
	for f in list:
		var tint := Color(1, 1, 1, f[4]) if f[5] else Color(0.55, 0.58, 0.78, f[4])
		_show(c, "moth " + f[0], f[1], f[2], tint, 0.0, 0.8 + 0.2 * sin(f[3] * 5.0) if f[5] else 0.42)
		_show(c, "feelers", f[1], f[2], tint)

static func moon(c: CanvasItem, kind: String, at: Vector2, r: float) -> void:
	var col: Color = MOON[kind]
	glow(c, at, r * 2.6, col, 0.8)
	dot(c, at, r, col)
	match kind:
		"harvest":
			dot(c, at + Vector2(-0.3, -0.25) * r, r * 0.26, col.darkened(0.16))
			dot(c, at + Vector2(0.35, 0.3) * r, r * 0.2, col.darkened(0.16))
		"wide": c.draw_arc(at, r * 1.45, 0, TAU, 32, Color(col, 0.7), 2.0, true)
		"beam": c.draw_polygon(PackedVector2Array([at + Vector2(-0.8, 0) * r, at + Vector2(0.8, 0) * r, at + Vector2(1.2, 2.6) * r, at + Vector2(-1.2, 2.6) * r]), PackedColorArray([Color(col, 0.7), Color(col, 0.7), Color(col, 0), Color(col, 0)]))

## Every drawing, around the middle, with y pointing down.
static func _draw(p: Pen, name: String) -> void:
	if name.begins_with("ghostly "):
		_draw(p, name.trim_prefix("ghostly "))
		p.fade(PALE)
		return
	var col: Color = HUE.get(name, Color.WHITE)
	var deep := col.darkened(0.38)
	var pale := col.lightened(0.45)
	match name:
		"dot": p.dot(Vector2.ZERO, 1.0, col)
		"spark":
			var star := PackedVector2Array()
			for i in 8: star.append(Vector2(0, -1.0 if i % 2 == 0 else -0.35).rotated(PI * i / 4.0 + PI / 4.0))
			p.shape(star, col)
		"pot":
			p.shape([Vector2(-0.8, -0.3), Vector2(0.8, -0.3), Vector2(0.55, 0.75), Vector2(-0.55, 0.75)], CLAY.darkened(0.2), 1.0)
			p.stroke([Vector2(-0.95, -0.4), Vector2(0.95, -0.4)], 0.36, CLAY)
		"wings":
			for s in [-1.0, 1.0]:
				p.oval(Vector2(s * 0.55, -0.2), Vector2(0.6, 0.5), s * 0.5, Color(1, 0.96, 0.85))
				p.oval(Vector2(s * 0.4, 0.35), Vector2(0.4, 0.32), -s * 0.4, Color(0.93, 0.86, 0.74))
		"moth magpie":
			# Cream wings with an orange band and dark spots, like the real one.
			var cream := Color("fdf3dc")
			var ink := Color("3a3350")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.02], [0.4, 0.08], [0.66, 0.3], [0.68, 0.56], [0.5, 0.78], [0.3, 0.74], [0.14, 0.46]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.3, -0.52], [0.66, -0.74], [0.95, -0.72], [0.96, -0.46], [0.84, -0.12], [0.58, 0.14], [0.26, 0.18], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, cream.darkened(0.12), 1.0)
				for q in [[0.5, 0.62, 0.075], [0.58, 0.42, 0.07], [0.34, 0.6, 0.06], [0.36, 0.32, 0.055]]: p.dot(Vector2(q[0] * s, q[1]), q[2], ink)
				p.shape(up, cream, 1.0)
				p.stroke([Vector2(0.4 * s, -0.56), Vector2(0.5 * s, -0.22), Vector2(0.44 * s, 0.14)], 0.12, HUE.candle)
				for q in [[0.84, -0.6, 0.09], [0.84, -0.36, 0.085], [0.72, -0.12, 0.075], [0.62, -0.56, 0.07], [0.64, -0.3, 0.055], [0.26, -0.22, 0.075], [0.24, 0.04, 0.05]]: p.dot(Vector2(q[0] * s, q[1]), q[2], ink)
		"moth brick":
			# Brick red wings with straight edges, darker lines across and a pale ring on each.
			var red := Color("d9694a")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.02], [0.44, 0.1], [0.7, 0.34], [0.62, 0.66], [0.36, 0.76], [0.14, 0.5]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.34, -0.5], [0.8, -0.66], [0.98, -0.5], [0.9, -0.1], [0.72, 0.22], [0.36, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("e9b99a"), 1.0)
				p.stroke([Vector2(0.2 * s, 0.52), Vector2(0.42 * s, 0.56), Vector2(0.62 * s, 0.4)], 0.05, red)
				p.shape(up, red, 1.0)
				p.stroke([Vector2(0.24 * s, -0.36), Vector2(0.3 * s, -0.1), Vector2(0.24 * s, 0.16)], 0.06, red.darkened(0.42))
				p.stroke([Vector2(0.7 * s, -0.6), Vector2(0.74 * s, -0.22), Vector2(0.6 * s, 0.16)], 0.07, red.darkened(0.42))
				p.dot(Vector2(0.5 * s, -0.28), 0.12, Color("ffd9b8"))
				p.dot(Vector2(0.5 * s, -0.28), 0.065, red.darkened(0.2))
		"moth drinker":
			# Broad straw-colored wings, one line from the tip across, and two white spots.
			var straw := Color("d9b64a")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.46, 0.06], [0.74, 0.26], [0.78, 0.5], [0.62, 0.72], [0.4, 0.82], [0.18, 0.62]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.26, -0.58], [0.56, -0.82], [0.8, -0.84], [0.88, -0.6], [0.9, -0.3], [0.8, 0.0], [0.6, 0.16], [0.28, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, straw.lightened(0.3), 1.0)
				p.stroke([Vector2(0.24 * s, 0.6), Vector2(0.5 * s, 0.5), Vector2(0.72 * s, 0.28)], 0.06, straw.darkened(0.25))
				p.shape(up, straw, 1.0)
				p.stroke([Vector2(0.78 * s, -0.76), Vector2(0.52 * s, -0.3), Vector2(0.2 * s, 0.14)], 0.08, Color("7c5426"))
				p.dot(Vector2(0.44 * s, -0.46), 0.1, Color("fffbea"))
				p.dot(Vector2(0.34 * s, -0.24), 0.06, Color("fffbea"))
		"moth herald":
			# Scalloped edges, a glowing patch on each wing and thin white lines across.
			var bark := Color("8d5f7c")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.02], [0.42, 0.1], [0.66, 0.26], [0.6, 0.42], [0.62, 0.6], [0.44, 0.62], [0.36, 0.78], [0.14, 0.5]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.3, -0.5], [0.62, -0.7], [0.98, -0.78], [0.88, -0.52], [0.96, -0.3], [0.8, -0.12], [0.8, 0.12], [0.56, 0.12], [0.3, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("c9a2b8"), 1.0)
				p.shape(up, bark, 1.0)
				p.oval(Vector2(0.3 * s, -0.16), Vector2(0.15, 0.24), -0.7 * s, Color("ff8a4a"))
				p.oval(Vector2(0.5 * s, -0.4), Vector2(0.09, 0.16), -0.9 * s, Color("ff8a4a"))
				p.stroke([Vector2(0.52 * s, -0.62), Vector2(0.56 * s, -0.24), Vector2(0.44 * s, 0.14)], 0.045, Color("fbeaf2"))
				p.stroke([Vector2(0.76 * s, -0.7), Vector2(0.74 * s, -0.3), Vector2(0.62 * s, 0.1)], 0.06, Color("fbeaf2"))
		"moth lackey":
			# Warm and furry, rounded, with one broad dark band.
			var fur := Color("d9a56c")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.42, 0.06], [0.64, 0.22], [0.68, 0.46], [0.54, 0.66], [0.32, 0.7], [0.14, 0.5]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.24, -0.5], [0.52, -0.68], [0.78, -0.68], [0.88, -0.48], [0.84, -0.18], [0.7, 0.08], [0.48, 0.2], [0.24, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, fur.lightened(0.28), 1.0)
				p.shape(up, fur, 1.0)
				p.shape([Vector2(0.4 * s, -0.63), Vector2(0.62 * s, -0.69), Vector2(0.6 * s, -0.24), Vector2(0.42 * s, 0.2), Vector2(0.22 * s, 0.19), Vector2(0.38 * s, -0.24)], Color("8a5432"))
				p.stroke([Vector2(0.4 * s, -0.6), Vector2(0.38 * s, -0.22), Vector2(0.22 * s, 0.17)], 0.035, Color("f6dcb4"))
				p.stroke([Vector2(0.64 * s, -0.66), Vector2(0.62 * s, -0.22), Vector2(0.43 * s, 0.18)], 0.035, Color("f6dcb4"))
		"moth footman":
			# Long narrow silver wings with a yellow edge, like a coat with braid.
			var coat := Color("8f9fbe")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.4, 0.02], [0.68, 0.18], [0.76, 0.42], [0.62, 0.66], [0.38, 0.74], [0.16, 0.56]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.3, -0.46], [0.66, -0.6], [0.94, -0.6], [1.0, -0.44], [0.92, -0.22], [0.6, -0.04], [0.28, 0.1], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("f3e3a6"), 1.0)
				p.shape(up, coat, 1.0)
				p.stroke([Vector2(0.06 * s, -0.2), Vector2(0.3 * s, -0.42), Vector2(0.66 * s, -0.55), Vector2(0.94 * s, -0.55)], 0.11, Color("ffd24f"))
				p.stroke([Vector2(0.2 * s, 0.04), Vector2(0.56 * s, -0.14), Vector2(0.86 * s, -0.34)], 0.035, coat.lightened(0.45))
		"moth luna":
			# Pale green with an eye on each wing and long tails.
			var leaf := Color("a9e6ad")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.05, 0.0], [0.4, 0.04], [0.62, 0.2], [0.56, 0.42], [0.44, 0.58], [0.46, 0.8], [0.6, 1.02], [0.46, 1.08], [0.3, 0.86], [0.24, 0.62], [0.1, 0.42]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.26, -0.52], [0.58, -0.7], [0.96, -0.66], [0.86, -0.36], [0.76, -0.04], [0.56, 0.14], [0.28, 0.16], [0.05, 0.1]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, leaf.lightened(0.2), 1.0)
				p.shape(up, leaf, 1.0)
				p.stroke([Vector2(0.06 * s, -0.22), Vector2(0.28 * s, -0.5), Vector2(0.58 * s, -0.67), Vector2(0.94 * s, -0.64)], 0.08, Color("a0567c"))
				for q in [[0.54, -0.28, 0.1], [0.38, 0.3, 0.085]]:
					p.dot(Vector2(q[0] * s, q[1]), q[2], Color("fff3b8"))
					p.dot(Vector2(q[0] * s, q[1]), q[2] * 0.55, Color("a0567c"))
		"moth ghost":
			# Plain white, with a silver shine along the veins and nothing else.
			var white := Color("f4f6ff")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.42, 0.06], [0.66, 0.24], [0.7, 0.5], [0.56, 0.74], [0.36, 0.84], [0.16, 0.6]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.28, -0.52], [0.62, -0.72], [0.92, -0.76], [0.98, -0.56], [0.86, -0.22], [0.64, 0.06], [0.3, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("cdd6f2"), 1.0)
				p.shape(up, white, 1.0)
				for q in [[0.86, -0.62], [0.82, -0.3], [0.58, 0.0]]: p.stroke([Vector2(0.1 * s, -0.08), Vector2(q[0] * s, q[1])], 0.03, Color("b9c5ea"))
				p.stroke([Vector2(0.14 * s, 0.14), Vector2(0.46 * s, 0.62)], 0.03, Color("aab8e2"))
		"moth truelove":
			# Plum wings, and on each a pale thread that ends in a knot.
			var plum := Color("9a5a8f")
			var silk := Color("ffe3f4")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.02], [0.42, 0.1], [0.64, 0.26], [0.66, 0.48], [0.5, 0.68], [0.3, 0.7], [0.14, 0.48]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.3, -0.48], [0.68, -0.64], [0.94, -0.6], [0.94, -0.36], [0.8, -0.04], [0.56, 0.16], [0.28, 0.18], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("d9b3cf"), 1.0)
				p.shape(up, plum, 1.0)
				p.stroke([Vector2(0.14 * s, 0.02), Vector2(0.34 * s, -0.24), Vector2(0.56 * s, -0.3)], 0.045, silk)
				for q in [[0.46, -0.42, 0.7], [0.66, -0.4, -0.7]]:
					p.oval(Vector2(q[0] * s, q[1]), Vector2(0.13, 0.075), q[2] * s, silk)
					p.oval(Vector2(q[0] * s, q[1]), Vector2(0.075, 0.03), q[2] * s, plum)
				p.stroke([Vector2(0.86 * s, -0.58), Vector2(0.8 * s, -0.26), Vector2(0.6 * s, 0.1)], 0.04, silk)
		"moth oldlady":
			# Large and brown like an old shawl, with a scalloped hem, a pale band and dark eyes.
			var shawl := Color("7a6353")
			var lace := Color("dccab4")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.46, 0.04], [0.76, 0.2], [0.72, 0.36], [0.76, 0.52], [0.62, 0.62], [0.58, 0.78], [0.42, 0.76], [0.32, 0.86], [0.16, 0.6]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.28, -0.54], [0.62, -0.74], [0.94, -0.76], [0.92, -0.58], [1.0, -0.44], [0.92, -0.3], [0.94, -0.12], [0.8, -0.02], [0.72, 0.14], [0.5, 0.14], [0.28, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, shawl.lightened(0.12), 1.0)
				p.stroke([Vector2(0.2 * s, 0.56), Vector2(0.44 * s, 0.6), Vector2(0.64 * s, 0.3)], 0.06, lace)
				p.shape(up, shawl, 1.0)
				p.stroke([Vector2(0.36 * s, -0.56), Vector2(0.34 * s, -0.2), Vector2(0.24 * s, 0.14)], 0.05, shawl.darkened(0.45))
				p.stroke([Vector2(0.78 * s, -0.7), Vector2(0.74 * s, -0.32), Vector2(0.56 * s, 0.1)], 0.075, lace)
				p.oval(Vector2(0.54 * s, -0.36), Vector2(0.1, 0.16), 0.2 * s, lace)
				p.oval(Vector2(0.54 * s, -0.36), Vector2(0.065, 0.115), 0.2 * s, shawl.darkened(0.55))
		"moth alchymist":
			# Wings of ink over pale ones with a dark rim, and on each the old sign for gold.
			var ink := Color("2b6273")
			var gold := Color("ffd873")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.0], [0.44, 0.04], [0.72, 0.2], [0.76, 0.46], [0.62, 0.7], [0.38, 0.78], [0.16, 0.56]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.22], [0.26, -0.54], [0.58, -0.72], [0.92, -0.7], [0.96, -0.46], [0.86, -0.14], [0.62, 0.12], [0.3, 0.18], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("e8f3ee"), 1.0)
				p.stroke([Vector2(0.7 * s, 0.24), Vector2(0.7 * s, 0.48), Vector2(0.56 * s, 0.68), Vector2(0.34 * s, 0.72)], 0.13, ink)
				p.shape(up, ink, 1.0)
				p.stroke([Vector2(0.84 * s, -0.66), Vector2(0.78 * s, -0.34), Vector2(0.64 * s, -0.06), Vector2(0.44 * s, 0.13)], 0.05, MOTH.alchymist)
				p.dot(Vector2(0.48 * s, -0.32), 0.17, gold)
				p.dot(Vector2(0.48 * s, -0.32), 0.115, ink)
				p.dot(Vector2(0.48 * s, -0.32), 0.05, gold)
		"moth sallow":
			# Yellow like a willow in autumn, with two rosy bars and pointed tips.
			var leaf := Color("f6b93b")
			var rose := Color("c9584f")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.06, 0.02], [0.4, 0.08], [0.64, 0.24], [0.66, 0.46], [0.5, 0.66], [0.3, 0.7], [0.14, 0.48]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.2], [0.28, -0.5], [0.62, -0.72], [1.0, -0.82], [0.92, -0.5], [0.9, -0.2], [0.72, 0.1], [0.5, 0.16], [0.28, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, Color("fff0c4"), 1.0)
				p.shape(up, leaf, 1.0)
				p.shape([Vector2(0.4 * s, -0.56), Vector2(0.56 * s, -0.66), Vector2(0.6 * s, -0.3), Vector2(0.46 * s, 0.14), Vector2(0.32 * s, 0.17), Vector2(0.46 * s, -0.26)], rose)
				p.stroke([Vector2(0.84 * s, -0.72), Vector2(0.82 * s, -0.36), Vector2(0.66 * s, 0.06)], 0.07, rose)
				p.stroke([Vector2(0.08 * s, -0.2), Vector2(0.22 * s, -0.38)], 0.12, rose)
				p.dot(Vector2(0.3 * s, -0.14), 0.05, rose.darkened(0.3))
				p.dot(Vector2(0.72 * s, -0.42), 0.045, Color("fff0c4"))
		"moth emperor":
			# The largest: a pale hem all around, warm lower wings and an eye on each of the four.
			var robe := Color("8d7fb8")
			var hem := Color("efe6ff")
			for s in [-1.0, 1.0]:
				var low := PackedVector2Array()
				var up := PackedVector2Array()
				for q in [[0.05, 0.0], [0.48, 0.0], [0.82, 0.18], [0.88, 0.48], [0.7, 0.8], [0.42, 0.92], [0.16, 0.66]]: low.append(Vector2(q[0] * s, q[1]))
				for q in [[0.05, -0.24], [0.26, -0.6], [0.6, -0.84], [1.0, -0.9], [1.08, -0.66], [0.98, -0.28], [0.8, 0.06], [0.44, 0.2], [0.06, 0.12]]: up.append(Vector2(q[0] * s, q[1]))
				p.shape(low, hem, 1.0)
				p.shape(Transform2D(0.0, Vector2(0.82, 0.82), 0.0, Vector2(0.04 * s, 0.03)) * low, Color("f09a52"), 0.0)
				p.shape(up, hem, 1.0)
				p.shape(Transform2D(0.0, Vector2(0.84, 0.84), 0.0, Vector2(0.03 * s, -0.04)) * up, robe, 0.0)
				p.stroke([Vector2(0.24 * s, -0.5), Vector2(0.3 * s, -0.2), Vector2(0.2 * s, 0.1)], 0.05, Color("e06a7c"))
				p.stroke([Vector2(0.8 * s, -0.68), Vector2(0.78 * s, -0.34), Vector2(0.6 * s, 0.02)], 0.05, Color("e06a7c"))
				for q in [[0.56, -0.38, 0.17], [0.5, 0.42, 0.15]]:
					p.dot(Vector2(q[0] * s, q[1]), q[2], Color("ffdf9a"))
					p.dot(Vector2(q[0] * s, q[1]), q[2] * 0.76, Color("2c2440"))
					p.dot(Vector2((q[0] - 0.03) * s, q[1] - 0.04), q[2] * 0.28, Color("ffffff"))
		"knot":
			for s in [-1.0, 1.0]:
				p.oval(Vector2(0.5 * s, -0.1), Vector2(0.5, 0.3), 0.35 * s, MOTH.truelove)
				p.oval(Vector2(0.52 * s, -0.1), Vector2(0.26, 0.12), 0.35 * s, MOTH.truelove.darkened(0.5))
				p.stroke([Vector2(0, 0), Vector2(0.22 * s, 0.4), Vector2(0.42 * s, 0.72)], 0.17, MOTH.truelove)
			p.dot(Vector2.ZERO, 0.24, MOTH.truelove.lightened(0.45))
		"feelers":
			for s in [-1.0, 1.0]: p.stroke([Vector2(0.03 * s, -0.36), Vector2(0.14 * s, -0.62), Vector2(0.32 * s, -0.84)], 0.05, Color("d8c7a8"))
			p.oval(Vector2(0, 0.08), Vector2(0.11, 0.46), 0, HUE.candle.darkened(0.12))
			for y in [0.06, 0.22, 0.38]: p.stroke([Vector2(-0.09, y), Vector2(0.09, y)], 0.05, Color("3a3350"))
			p.dot(Vector2(0, -0.32), 0.13, Color("3a3350"))
		"stones", "stones2":
			var s := 1.0 if name == "stones" else -1.0
			for q in [[Vector2(-0.3, 0.02), Vector2(0.52, 0.6), 0.0], [Vector2(0.42, 0.24), Vector2(0.42, 0.42), 0.08], [Vector2(-0.02, 0.56), Vector2(0.34, 0.22), 0.16]]:
				var at := Vector2(q[0].x * s, q[0].y)
				p.oval(at + Vector2(0, 0.06), q[1], 0, ROCK.darkened(0.45))
				p.oval(at, q[1] * Vector2(0.96, 0.92), 0, ROCK.darkened(0.12 - q[2]))
				p.oval(at + Vector2(-0.12, -0.3) * q[1], q[1] * Vector2(0.55, 0.42), 0, ROCK.lightened(0.16))
			p.oval(Vector2(-0.5 * s, 0.42), Vector2(0.24, 0.12), 0.2 * s, STEM)
			p.oval(Vector2(0.36 * s, -0.1), Vector2(0.2, 0.09), 0, STEM.lightened(0.1))
		"house":
			var wall := Color("9a8d86")
			p.shape([Vector2(0.28, -0.94), Vector2(0.52, -0.94), Vector2(0.52, -0.4), Vector2(0.28, -0.4)], wall.darkened(0.35))
			p.shape([Vector2(-0.68, -0.16), Vector2(0.68, -0.16), Vector2(0.68, 0.72), Vector2(-0.68, 0.72)], wall)
			p.shape([Vector2(-0.68, -0.1), Vector2(0.68, -0.1), Vector2(0.68, 0.04), Vector2(-0.68, 0.04)], wall.darkened(0.3))
			p.shape([Vector2(-0.94, -0.04), Vector2(-0.5, -0.74), Vector2(0.5, -0.74), Vector2(0.94, -0.04)], ROOF, 1.0)
			for q in [[0.8, -0.24], [0.66, -0.46]]: p.stroke([Vector2(-q[0], q[1]), Vector2(q[0], q[1])], 0.035, ROOF.darkened(0.3))
			p.shape([Vector2(-0.17, 0.72), Vector2(-0.17, 0.28), Vector2(-0.1, 0.19), Vector2(0.1, 0.19), Vector2(0.17, 0.28), Vector2(0.17, 0.72)], Color("5b3d42"))
			for s in [-1.0, 1.0]:
				p.shape([Vector2(0.27 * s, 0.14), Vector2(0.57 * s, 0.14), Vector2(0.57 * s, 0.46), Vector2(0.27 * s, 0.46)], Color("2b3156"), 1.0)
				for q in [[0.3, 0.17], [0.5, 0.2], [0.68, 0.15]]: p.dot(Vector2(q[0] * s, 0.74), q[1], STEM.darkened(0.15) if q[0] == 0.5 else STEM)
		"windows":
			var light := Color("ffe08a")
			p.oval(Vector2(0, 0.34), Vector2(0.075, 0.075), 0, light)
			for s in [-1.0, 1.0]:
				p.shape([Vector2(0.27 * s, 0.14), Vector2(0.57 * s, 0.14), Vector2(0.57 * s, 0.46), Vector2(0.27 * s, 0.46)], light, 1.0)
				p.stroke([Vector2(0.42 * s, 0.13), Vector2(0.42 * s, 0.47)], 0.035, Color("8a5a3c"))
				p.stroke([Vector2(0.26 * s, 0.3), Vector2(0.58 * s, 0.3)], 0.035, Color("8a5a3c"))
		"moss":
			for q in [[-0.66, 0.68, 0.2], [-0.34, 0.78, 0.24], [0.02, 0.8, 0.2], [0.36, 0.77, 0.25], [0.7, 0.68, 0.19]]:
				p.dot(Vector2(q[0], q[1]), q[2], STEM.darkened(0.2))
				p.dot(Vector2(q[0] - 0.03, q[1] - 0.05), q[2] * 0.72, STEM.lightened(0.08))
			for q in [[-0.5, 0.56], [0.2, 0.68], [0.56, 0.58]]: p.dot(Vector2(q[0], q[1]), 0.05, Color("cfe8a8"))
		"tall grass":
			for q in [[-0.5, -0.98, -0.02], [-0.62, -0.74, 0.22], [-0.4, -0.68, -0.26], [0.5, 0.96, 0.04], [0.62, 0.76, 0.26], [0.4, 0.7, -0.2]]:
				var foot := FOOT + Vector2(q[0], 0.06)
				var tip := Vector2(q[1], q[2])
				p.shape([foot - Vector2(0.075, 0), tip, foot + Vector2(0.075, 0)], STEM.lightened(0.22))
				p.oval(tip, Vector2(0.07, 0.15), (tip - foot).angle() + PI / 2, HUE.lantern)
			for q in [[-0.24, -0.34, 0.36], [0.22, 0.3, 0.4], [-0.02, 0.04, 0.44]]: p.shape([FOOT + Vector2(q[0] - 0.08, 0.08), Vector2(q[1], q[2]), FOOT + Vector2(q[0] + 0.08, 0.08)], STEM)
		"loam":
			for q in [[-0.62, -0.58, 0.09], [-0.2, -0.72, 0.06], [0.52, -0.66, 0.08], [0.74, -0.2, 0.06], [-0.76, 0.02, 0.06], [-0.6, 0.6, 0.08], [0.1, 0.74, 0.07], [0.3, -0.36, 0.05], [-0.3, 0.2, 0.05]]:
				p.dot(Vector2(q[0], q[1]), q[2], LOAM.lightened(0.24))
		"grass":
			for q in [[-0.34, -0.5, 0.1], [-0.14, -0.2, -0.28], [0.06, 0.12, -0.5], [0.24, 0.52, -0.08]]:
				p.shape([FOOT + Vector2(q[0] - 0.08, 0), Vector2(q[1], q[2]), FOOT + Vector2(q[0] + 0.08, 0)], col)
		"ripples":
			for q in [[Vector2(-0.25, -0.42), 0.36], [Vector2(0.3, 0.02), 0.44], [Vector2(-0.2, 0.46), 0.3]]:
				p.oval(q[0], Vector2(q[1], 0.045), 0, Color("a9d4ff"))
		"body": p.oval(Vector2.ZERO, Vector2(0.13, 0.55), 0, Color(0.45, 0.36, 0.35))
		"candle":
			p.stroke([FOOT, Vector2(0, -0.12)], 0.2, pale.darkened(0.25))
			p.dot(FOOT, 0.1, pale.darkened(0.25))
			var cap := PackedVector2Array()
			for i in 21: cap.append(Vector2.from_angle(PI + PI * i / 20.0) * Vector2(0.56, 0.62) + Vector2(0, -0.06))
			p.shape(cap, col, 1.0)
			p.dot(Vector2(-0.2, -0.32), 0.1, pale)
			p.dot(Vector2(0.16, -0.44), 0.07, pale)
			p.dot(Vector2(0.28, -0.22), 0.06, pale)
		"huddle":
			for q in [Vector2(-0.34, 0.3), Vector2(0.34, 0.3), Vector2(0, 0.36), Vector2(-0.2, -0.04), Vector2(0.2, -0.04), Vector2(0, -0.36)]:
				p.dot(q, 0.27, deep)
				p.dot(q - Vector2(0.03, 0.03), 0.22, col)
				p.dot(q - Vector2(0.08, 0.08), 0.07, pale)
		"hermit":
			p.oval(FOOT - Vector2(0, 0.02), Vector2(0.6, 0.16), 0, STEM)
			for i in 5: p.petal(FOOT - Vector2(0, 0.06), 1.15 - abs(i - 2) * 0.13, 0.32, (i - 2) * 0.46, deep if i % 2 == 0 else col)
			p.petal(FOOT - Vector2(0, 0.06), 0.66, 0.24, 0, pale)
		"wall":
			for i in 3: p.stroke([FOOT + Vector2((i - 1) * 0.28, 0), Vector2((i - 1) * 0.36, -0.12 if i == 1 else 0.14)], 0.08, STEM)
			for i in 3:
				var q := Vector2((i - 1) * 0.38, -0.3 if i == 1 else 0.04)
				for k in 5: p.dot(q + Vector2(0, -0.17).rotated(TAU * k / 5.0), 0.14, col)
				p.dot(q, 0.1, pale)
		"choir":
			var bow := PackedVector2Array()
			for i in 14: bow.append(Vector2(-0.05, 0.5) + Vector2.from_angle(-PI * lerpf(0.52, 0.12, i / 13.0)) * 0.95)
			p.stroke(bow, 0.08, STEM)
			p.stroke([FOOT - Vector2(0.05, 0), Vector2(-0.1, -0.45)], 0.08, STEM)
			for q in [Vector2(-0.38, -0.1), Vector2(0.12, -0.2), Vector2(0.52, 0.06)]:
				p.shape([q + Vector2(-0.1, -0.2), q + Vector2(0.1, -0.2), q + Vector2(0.17, 0.1), q + Vector2(0.27, 0.27), q + Vector2(-0.27, 0.27), q + Vector2(-0.17, 0.1)], col, 1.0)
				p.dot(q + Vector2(0, 0.31), 0.08, pale)
		"lantern":
			p.stroke([FOOT, Vector2(0, 0.3)], 0.1, STEM)
			p.oval(Vector2(0, -0.05), Vector2(0.42, 0.5), 0, deep)
			p.oval(Vector2(0, -0.05), Vector2(0.28, 0.46), 0, col)
			p.oval(Vector2(0, -0.05), Vector2(0.11, 0.42), 0, pale)
			p.stroke([Vector2(-0.2, -0.56), Vector2(0.2, -0.56)], 0.1, STEM)
		"gossip":
			var vine := PackedVector2Array()
			for i in 25: vine.append(Vector2(sin(i / 24.0 * TAU * 1.1) * 0.36, lerpf(0.62, -0.62, i / 24.0)))
			p.stroke(vine, 0.1, STEM)
			for i in 5:
				p.petal(vine[3 + i * 5], 0.4, 0.26, 1.1 if i % 2 == 0 else -1.1, col if i % 2 == 0 else deep.lightened(0.15))
				p.dot(vine[3 + i * 5], 0.08, pale)
		"mirror":
			p.stroke([FOOT, Vector2(0, -0.12)], 0.08, STEM)
			for s in [-1.0, 1.0]:
				p.shape([FOOT - Vector2(0, 0.1), Vector2(s * 0.56, 0.08), Vector2(s * 0.4, -0.5), Vector2(s * 0.05, -0.18)], col.darkened(0.12 if s < 0 else 0.3))
				p.stroke([Vector2(s * 0.42, -0.36), Vector2(s * 0.2, 0.1)], 0.06, pale)
		"elder":
			for q in [Vector2(-0.3, 0.38), Vector2(0.3, 0.38), Vector2(0, 0.24)]: p.oval(q, Vector2(0.4, 0.26), 0, deep)
			p.oval(Vector2(0, 0.32), Vector2(0.42, 0.22), 0, col.darkened(0.12))
			for q in [Vector2(-0.34, -0.12), Vector2(0.02, -0.42), Vector2(0.34, -0.06)]:
				p.stroke([Vector2(q.x * 0.7, 0.24), q], 0.06, col)
				p.dot(q, 0.12, pale)
		"stray":
			# Runners to both sides, three broad leaves, and a berry hanging in front.
			var berry := Color("f0485a")
			for s in [-1.0, 1.0]: p.stroke([Vector2(0, 0.5), Vector2(0.4 * s, 0.4), Vector2(0.74 * s, 0.62)], 0.07, STEM.lightened(0.15))
			for turn in [-1.05, 1.05, 0.0]: p.petal(Vector2(0, 0.44), 0.98 if turn == 0.0 else 0.86, 0.52, turn, col.darkened(0.2) if turn != 0.0 else col)
			for turn in [-1.05, 1.05, 0.0]: p.stroke([Vector2(0, 0.4), Vector2(0, -0.28).rotated(turn) * (1.0 if turn == 0.0 else 0.7) + Vector2(0, 0.1)], 0.04, deep)
			p.shape([Vector2(-0.26, 0.2), Vector2(-0.12, 0.1), Vector2(0.12, 0.1), Vector2(0.26, 0.2), Vector2(0.22, 0.44), Vector2(0, 0.7), Vector2(-0.22, 0.44)], berry, 1.5)
			for q in [[-0.12, 0.28], [0.1, 0.26], [0.0, 0.42], [-0.12, 0.46], [0.13, 0.44]]: p.dot(Vector2(q[0], q[1]), 0.035, Color("ffe9a0"))
			p.shape([Vector2(-0.22, 0.12), Vector2(0, 0.02), Vector2(0.22, 0.12), Vector2(0, 0.2)], STEM.lightened(0.25))
		"murk":
			# Dark brambles that arch over each other, with thorns, and buds that never open.
			var cane := Color("2c1f45")
			var rim := Color("7c619c")
			p.oval(FOOT - Vector2(0, 0.04), Vector2(0.72, 0.15), 0, Color("191330"))
			for line in [[[-0.56, 0.62], [-0.7, 0.2], [-0.62, -0.2], [-0.32, -0.5], [0.04, -0.52], [0.3, -0.28], [0.3, 0.08]],
					[[0.54, 0.62], [0.72, 0.28], [0.7, -0.06], [0.44, -0.28], [0.1, -0.2], [-0.16, 0.06], [-0.2, 0.36]]]:
				var way := PackedVector2Array(line.map(func(q): return Vector2(q[0], q[1])))
				for i in [1, 2, 4, 5]:
					var along := (way[i + 1] - way[i - 1]).normalized()
					var out := along.orthogonal() * (0.32 if (way[i] + along.orthogonal()).length() > way[i].length() else -0.32)
					p.shape([way[i] - along * 0.13, way[i] + out, way[i] + along * 0.13], rim)
				p.stroke(way, 0.27, rim)
				p.stroke(way, 0.17, cane)
			for q in [[0.3, 0.12, 0.16], [-0.2, 0.4, 0.16], [0.02, -0.5, 0.13]]:
				p.dot(Vector2(q[0], q[1]), q[2], col.darkened(0.3))
				p.dot(Vector2(q[0] - 0.03, q[1] - 0.04), q[2] * 0.55, col.lightened(0.1))
		"shade":
			# A wide star with a golden tip over dark leaves, and berries that shine.
			for turn in [-1.25, 1.25, -0.5, 0.5]: p.petal(FOOT - Vector2(0, 0.02), 0.84, 0.36, turn, STEM.darkened(0.35) if absf(turn) > 1 else STEM.darkened(0.15))
			var star := PackedVector2Array()
			for i in 10: star.append(Vector2(0, -0.16) + Vector2(0, -0.6 if i % 2 == 0 else -0.27).rotated(PI * i / 5.0))
			p.shape(star, col, 1.5)
			for i in 5: p.stroke([Vector2(0, -0.16), Vector2(0, -0.16) + Vector2(0, -0.48).rotated(TAU * i / 5.0)], 0.05, deep)
			p.dot(Vector2(0, -0.16), 0.17, Color("ffd24f"))
			p.dot(Vector2(0, -0.16), 0.08, Color("c98a1f"))
			for q in [[-0.42, 0.44, 0.17], [0.4, 0.4, 0.18], [0.02, 0.52, 0.15]]:
				p.dot(Vector2(q[0], q[1]), q[2], Color("2b2258"))
				p.dot(Vector2(q[0] - 0.05, q[1] - 0.06), q[2] * 0.32, pale)
		"echo":
			# The same ringed flower three times, each fainter and smaller than the one before.
			p.stroke([FOOT, Vector2(-0.02, 0.36), Vector2(0.02, 0.1), Vector2(-0.12, -0.14)], 0.08, STEM)
			p.stroke([FOOT - Vector2(0, 0.14), Vector2(0.24, 0.3), Vector2(0.42, 0.1)], 0.07, STEM)
			p.stroke([FOOT - Vector2(0, 0.06), Vector2(-0.24, 0.5), Vector2(-0.44, 0.42)], 0.06, STEM)
			for q in [[-0.14, -0.2, 0.46], [0.42, 0.1, 0.28], [-0.46, 0.4, 0.18]]:
				var at := Vector2(q[0], q[1])
				p.dot(at, q[2], deep)
				p.dot(at, q[2] * 0.84, col)
				p.dot(at, q[2] * 0.62, deep)
				p.dot(at, q[2] * 0.46, col.lightened(0.15))
				p.dot(at, q[2] * 0.2, Color.WHITE)
		"arch":
			# Two stems that lean on each other, with blossoms all the way up and the largest at the top.
			for s in [-1.0, 1.0]:
				var bow := PackedVector2Array()
				for i in 13: bow.append(Vector2(0, 0.14) + Vector2.from_angle(-PI / 2 + s * PI * 0.5 * i / 12.0) * Vector2(0.54, 0.62))
				bow.append(Vector2(0.54 * s, 0.62))
				p.stroke(bow, 0.13, STEM.lightened(0.05))
				for i in 3: p.petal(Vector2(0, 0.14) + Vector2.from_angle(-PI / 2 + s * PI * (0.2 + 0.17 * i)) * Vector2(0.5, 0.58), 0.3, 0.16, s * (0.4 + 0.5 * i) - s * 2.0, STEM)
				for i in 3:
					var at := Vector2(0, 0.14) + Vector2.from_angle(-PI / 2 + s * PI * (0.14 + 0.17 * i)) * Vector2(0.56, 0.64)
					for k in 5: p.dot(at + Vector2(0, -0.1).rotated(TAU * k / 5.0), 0.085, col.darkened(0.08 * i))
					p.dot(at, 0.06, HUE.candle)
			for k in 6: p.dot(Vector2(0, -0.5) + Vector2(0, -0.15).rotated(TAU * k / 6.0), 0.125, col)
			p.dot(Vector2(0, -0.5), 0.1, HUE.candle)
		"bean":
			# Red flowers climb up two crossed poles, and long pods hang in between.
			var pod := Color("a5dc6c")
			for s in [-1.0, 1.0]: p.stroke([Vector2(0.58 * s, 0.62), Vector2(-0.16 * s, -0.7)], 0.085, CLAY.lightened(0.15))
			for q in [[-0.3, 0.16, -1.5], [0.32, 0.2, 1.5], [-0.12, -0.3, -1.2], [0.14, -0.34, 1.2]]: p.petal(Vector2(q[0], q[1]), 0.36, 0.26, q[2], STEM.lightened(0.05))
			for q in [[-0.16, 0.0, -0.5], [0.12, -0.06, 0.5]]:
				for k in 2:
					var line := PackedVector2Array()
					for i in 9: line.append(Vector2(q[0] - 0.02 * k, q[1]) + Vector2(q[2] * 0.28 * pow(i / 8.0, 2.0), (0.62 - 0.05 * k) * i / 8.0))
					p.stroke(line, 0.15 - 0.075 * k, pod.darkened(0.25) if k == 0 else pod)
			for q in [[0.0, -0.46, 0.17], [-0.34, -0.02, 0.17], [0.36, -0.04, 0.17]]:
				for s in [-1.0, 1.0]: p.oval(Vector2(q[0] + 0.12 * s, q[1] - 0.04), Vector2(q[2], q[2] * 0.8), 0.5 * s, col)
				p.oval(Vector2(q[0], q[1] + 0.07), Vector2(0.09, 0.12), 0, pale)
