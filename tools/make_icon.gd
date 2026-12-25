extends SceneTree
## Redraws the app icons: xvfb-run godot -s tools/make_icon.gd
const Art := preload("res://game/art.gd")
class Pic extends Node2D:
	var full := true
	func _draw() -> void:
		if full: draw_rect(Rect2(0, 0, 432, 432), Color("1d2347"))
		if full: draw_circle(Vector2(216, 560), 260, Color("2a3259"), true, -1.0, true)
		Art.plant(self, "candle", Vector2(216, 222), 118 if not full else 150)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	for spec in [["icon.png", true], ["icon_front.png", false]]:
		var v := SubViewport.new()
		v.size = Vector2i(432, 432)
		v.transparent_bg = not spec[1]
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var p := Pic.new(); p.full = spec[1]; v.add_child(p)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("res://" + spec[0])
	var b := Image.create(432, 432, false, Image.FORMAT_RGB8); b.fill(Color("1d2347")); b.save_png("res://icon_back.png")
	quit()
