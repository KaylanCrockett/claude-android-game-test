extends Node
## The fixed part of the app. It starts the newest good game pack, then looks for
## a newer one in the background. Changes here only reach phones with a new APK.

const Packs := preload("res://boot/packs.gd")
const SHELL := 1
const FEED := "https://github.com/KaylanCrockett/claude-android-game-test/releases/download/channels/%s.json"
const PACK_HOME := "https://github.com/KaylanCrockett/claude-android-game-test/releases/download/"

var _builtin := 0

func _ready() -> void:
	_builtin = _version_now()
	var version := 0 if OS.has_feature("editor") else Packs.choose(_builtin)
	if version > 0 and not ProjectSettings.load_resource_pack(Packs.path(version), true):
		_failed()
		return
	var scene = load("res://game/main.tscn")
	var game: Node = scene.instantiate() if scene is PackedScene else null
	# A script that failed to load leaves a plain node without this method.
	if game == null or not game.has_method("is_alive"):
		_failed()
		return
	add_child(game)
	print("GLOAM started version ", _version_now(), " from ", "pack" if version > 0 else "app")
	await get_tree().create_timer(1.0).timeout
	if not game.is_alive(): return
	Packs.healthy()
	print("GLOAM healthy")
	if not OS.has_feature("editor"): _look_for_update()

func _version_now() -> int:
	return FileAccess.get_file_as_string("res://game/version.txt").strip_edges().to_int()

func _failed() -> void:
	var s := Packs.read()
	Packs.give_up_on_current(s)
	Packs.write(s)
	var b := Button.new()
	b.text = "That update didn't work, so the\nlast good version is back.\n\nTap to close, then open the game again."
	b.add_theme_font_size_override("font_size", 30)
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.pressed.connect(func(): get_tree().quit())
	add_child(b)

func _fetch(url: String) -> PackedByteArray:
	var h := HTTPRequest.new()
	h.timeout = 60.0
	add_child(h)
	var out := PackedByteArray()
	if h.request(url) == OK:
		var r = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200: out = r[3]
	h.queue_free()
	return out

func _look_for_update() -> void:
	var channel := "test" if FileAccess.file_exists("user://test_channel") else "stable"
	var m = JSON.parse_string((await _fetch(FEED % channel)).get_string_from_utf8())
	if not (m is Dictionary) or int(m.get("shell", 0)) != SHELL: return
	var version := int(m.get("version", 0))
	var url := str(m.get("url", ""))
	if not url.begins_with(PACK_HOME) or not Packs.wants(version, _builtin): return
	if Packs.install(version, await _fetch(url), str(m.get("sha256", ""))):
		print("GLOAM installed version ", version, " for next launch")
