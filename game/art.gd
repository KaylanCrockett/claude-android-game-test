extends RefCounted
## Draws the plants. All shapes, no image files. r is about half a plot.

const HUE := {
	"candle": Color("ffb454"), "huddle": Color("ff7e8a"), "hermit": Color("b99cff"),
	"wall": Color("7ddf8c"), "choir": Color("6cc7ff"), "lantern": Color("ffe27a"),
	"gossip": Color("ff9ad9"), "mirror": Color("d5e6f5"), "elder": Color("4fd6b8"),
}
const MOON := {"harvest": Color("ffb066"), "wide": Color("a9c8ff"), "beam": Color("fff6d8")}
static var _halo: GradientTexture2D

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

static func _oval(c: CanvasItem, at: Vector2, size: Vector2, turn: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(at + Vector2(cos(a) * size.x, sin(a) * size.y).rotated(turn))
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, col, 1.5, true)

static func _petal(c: CanvasItem, at: Vector2, length: float, width: float, turn: float, col: Color) -> void:
	_oval(c, at + Vector2(0, -length * 0.5).rotated(turn), Vector2(width * 0.5, length * 0.5), turn, col)

static func _dot(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_circle(at, r, col, true, -1.0, true)

static func plant(c: CanvasItem, kind: String, at: Vector2, r: float, sway := 0.0, lit := 1.0) -> void:
	var col: Color = HUE.get(kind, Color.WHITE)
	var deep := col.darkened(0.38)
	var pale := col.lightened(0.45)
	var stem := Color("3f7a63")
	var foot := at + Vector2(0, r * 0.62)
	var tip := at + Vector2(sway * r * 0.10, -r * 0.12)
	glow(c, tip, r * 1.5, col, 0.55 * lit)
	match kind:
		"candle":
			c.draw_line(foot, tip, pale.darkened(0.25), r * 0.2, true)
			_dot(c, foot, r * 0.1, pale.darkened(0.25))
			var cap := PackedVector2Array()
			for i in 21:
				var a := PI + PI * i / 20.0
				cap.append(tip + Vector2(cos(a) * r * 0.56, sin(a) * r * 0.62 + r * 0.06))
			c.draw_colored_polygon(cap, col)
			cap.append(cap[0])
			c.draw_polyline(cap, col, 2.0, true)
			_dot(c, tip + Vector2(-r * 0.2, -r * 0.2), r * 0.1, pale)
			_dot(c, tip + Vector2(r * 0.16, -r * 0.32), r * 0.07, pale)
			_dot(c, tip + Vector2(r * 0.28, -r * 0.1), r * 0.06, pale)
		"huddle":
			for p in [Vector2(-0.34, 0.3), Vector2(0.34, 0.3), Vector2(0, 0.36), Vector2(-0.2, -0.04), Vector2(0.2, -0.04), Vector2(0, -0.36)]:
				var q: Vector2 = at + p * r + Vector2(sway * r * 0.05 * (1 - p.y), 0)
				_dot(c, q, r * 0.27, deep)
				_dot(c, q + Vector2(-r, -r) * 0.03, r * 0.22, col)
				_dot(c, q + Vector2(-r, -r) * 0.08, r * 0.07, pale)
		"hermit":
			_oval(c, foot + Vector2(0, -r * 0.02), Vector2(r * 0.6, r * 0.16), 0, stem)
			for i in 5:
				_petal(c, foot + Vector2(0, -r * 0.06), r * (1.15 - abs(i - 2) * 0.13), r * 0.32, (i - 2) * 0.46 + sway * 0.05, deep if i % 2 == 0 else col)
			_petal(c, foot + Vector2(0, -r * 0.06), r * 0.66, r * 0.24, sway * 0.05, pale)
		"wall":
			for i in 3:
				c.draw_line(foot + Vector2((i - 1) * r * 0.28, 0), at + Vector2((i - 1) * r * 0.36 + sway * r * 0.05, (-0.12 if i == 1 else 0.14) * r), stem, r * 0.08, true)
			for i in 3:
				var q := at + Vector2((i - 1) * r * 0.38 + sway * r * 0.05, (-0.3 if i == 1 else 0.04) * r)
				for k in 5: _dot(c, q + Vector2(0, -r * 0.17).rotated(TAU * k / 5.0), r * 0.14, col)
				_dot(c, q, r * 0.1, pale)
		"choir":
			c.draw_arc(at + Vector2(-r * 0.05, r * 0.5), r * 0.95, -PI * 0.52, -PI * 0.12, 14, stem, r * 0.08, true)
			c.draw_line(foot + Vector2(-r * 0.05, 0), at + Vector2(-r * 0.1, -r * 0.45), stem, r * 0.08, true)
			for p in [Vector2(-0.38, -0.1), Vector2(0.12, -0.2), Vector2(0.52, 0.06)]:
				var q: Vector2 = at + p * r + Vector2(sway * r * 0.06, 0)
				var bell := PackedVector2Array([q + Vector2(-0.1, -0.2) * r, q + Vector2(0.1, -0.2) * r, q + Vector2(0.17, 0.1) * r, q + Vector2(0.27, 0.27) * r, q + Vector2(-0.27, 0.27) * r, q + Vector2(-0.17, 0.1) * r])
				c.draw_colored_polygon(bell, col)
				bell.append(bell[0])
				c.draw_polyline(bell, col, 2.0, true)
				_dot(c, q + Vector2(0, 0.31) * r, r * 0.08, pale)
		"lantern":
			c.draw_line(foot, at + Vector2(0, r * 0.3), stem, r * 0.1, true)
			_oval(c, at + Vector2(sway * r * 0.04, -r * 0.05), Vector2(r * 0.42, r * 0.5), 0, deep)
			_oval(c, at + Vector2(sway * r * 0.04, -r * 0.05), Vector2(r * 0.28, r * 0.46), 0, col)
			_oval(c, at + Vector2(sway * r * 0.04, -r * 0.05), Vector2(r * 0.11, r * 0.42), 0, pale)
			c.draw_line(at + Vector2(-0.2, -0.56) * r, at + Vector2(0.2, -0.56) * r, stem, r * 0.1, true)
		"gossip":
			var pts := PackedVector2Array()
			for i in 25:
				var t := i / 24.0
				pts.append(at + Vector2(sin(t * TAU * 1.1) * r * 0.36 + sway * r * 0.08 * t, lerpf(0.62, -0.62, t) * r))
			c.draw_polyline(pts, stem, r * 0.1, true)
			for i in 5:
				var q := pts[3 + i * 5]
				var side := 1.0 if i % 2 == 0 else -1.0
				_petal(c, q, r * 0.4, r * 0.26, side * 1.1, col if i % 2 == 0 else deep.lightened(0.15))
				_dot(c, q, r * 0.08, pale)
		"mirror":
			c.draw_line(foot, tip, stem, r * 0.08, true)
			for s in [-1.0, 1.0]:
				var leaf := PackedVector2Array([foot + Vector2(0, -r * 0.1), at + Vector2(s * 0.56, 0.08) * r, at + Vector2(s * 0.4, -0.5) * r, at + Vector2(s * 0.05, -0.18) * r])
				c.draw_colored_polygon(leaf, col.darkened(0.12 if s < 0 else 0.3))
				c.draw_line(at + Vector2(s * 0.42, -0.36) * r, at + Vector2(s * 0.2, 0.1) * r, pale, r * 0.06, true)
		"elder":
			for p in [Vector2(-0.3, 0.38), Vector2(0.3, 0.38), Vector2(0, 0.24)]:
				_oval(c, at + p * r, Vector2(r * 0.4, r * 0.26), 0, deep)
			_oval(c, at + Vector2(0, 0.32) * r, Vector2(r * 0.42, r * 0.22), 0, col.darkened(0.12))
			for p in [Vector2(-0.34, -0.12), Vector2(0.02, -0.42), Vector2(0.34, -0.06)]:
				var q: Vector2 = at + p * r + Vector2(sway * r * 0.08, 0)
				c.draw_line(at + Vector2(p.x * 0.7, 0.24) * r, q, col, r * 0.06, true)
				_dot(c, q, r * 0.12, pale)

static func pot(c: CanvasItem, at: Vector2, r: float) -> void:
	var clay := Color("b9775a")
	var body := PackedVector2Array([at + Vector2(-0.8, -0.3) * r, at + Vector2(0.8, -0.3) * r, at + Vector2(0.55, 0.75) * r, at + Vector2(-0.55, 0.75) * r])
	c.draw_colored_polygon(body, clay.darkened(0.2))
	body.append(body[0])
	c.draw_polyline(body, clay.darkened(0.2), 2.0, true)
	c.draw_line(at + Vector2(-0.95, -0.4) * r, at + Vector2(0.95, -0.4) * r, clay, r * 0.36, true)

static func moon(c: CanvasItem, kind: String, at: Vector2, r: float) -> void:
	var col: Color = MOON[kind]
	glow(c, at, r * 2.6, col, 0.8)
	_dot(c, at, r, col)
	match kind:
		"harvest":
			_dot(c, at + Vector2(-0.3, -0.25) * r, r * 0.26, col.darkened(0.16))
			_dot(c, at + Vector2(0.35, 0.3) * r, r * 0.2, col.darkened(0.16))
		"wide": c.draw_arc(at, r * 1.45, 0, TAU, 32, Color(col, 0.7), 2.0, true)
		"beam": c.draw_polygon(PackedVector2Array([at + Vector2(-0.8, 0) * r, at + Vector2(0.8, 0) * r, at + Vector2(1.2, 2.6) * r, at + Vector2(-1.2, 2.6) * r]), PackedColorArray([Color(col, 0.7), Color(col, 0.7), Color(col, 0), Color(col, 0)]))

## A small star with four points.
static func spark(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8: pts.append(at + Vector2(0, -r if i % 2 == 0 else -r * 0.35).rotated(PI * i / 4.0 + PI / 4.0))
	c.draw_colored_polygon(pts, col)

static func moth(c: CanvasItem, at: Vector2, r: float, t: float, a: float) -> void:
	var flap := 0.55 + 0.45 * absf(sin(t * 14.0))
	glow(c, at, r * 3.0, Color("fff3cf"), 0.35 * a)
	for s in [-1.0, 1.0]:
		_oval(c, at + Vector2(s * r * 0.55 * flap, -r * 0.2), Vector2(r * 0.6 * flap, r * 0.5), s * 0.5, Color(1, 0.96, 0.85, a))
		_oval(c, at + Vector2(s * r * 0.4 * flap, r * 0.35), Vector2(r * 0.4 * flap, r * 0.32), -s * 0.4, Color(0.93, 0.86, 0.74, a))
	_oval(c, at, Vector2(r * 0.13, r * 0.55), 0, Color(0.45, 0.36, 0.35, a))
