extends Node
## What the game knows about new versions of itself. The shell around it (boot/) fetches them and starts
## the newest at the next launch, but says nothing and looks only once. So this asks it to look again
## when the player comes back, notices when a new version is there, and starts the app anew for it.

const STATE := "user://packs/state.json"     # Written by boot/packs.gd, only read here.
const PACK := "user://packs/%d.pck"

var shell: Node                # Stays null where the game runs without one, as in the tests.
var version := FileAccess.get_file_as_string("res://game/version.txt").strip_edges().to_int()
var waiting := 0               # A newer version that is on this phone and starts at the next launch, or 0.
var offered := 0               # The version the last look found online, or 0 if it found out nothing.
var _asked := false
var _age := 0.0
var _next := 0.0

func _ready() -> void:
	var around := get_parent().get_parent()
	if around != null and around.has_method("_look_for_update") and not OS.has_feature("editor"): shell = around
	if shell != null: shell.child_entered_tree.connect(_listen)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED: look()

## Looks for a newer version as soon as that is possible. In its first seconds the shell does that by itself.
func look() -> void:
	_asked = _age > 2.0

func _process(dt: float) -> void:
	_age += dt
	if _age < _next: return
	_next = _age + 0.5
	if waiting == 0: waiting = _on_this_phone()
	# Never two looks at once, and none while a version waits: the shell keeps two versions,
	# and one of them has to be the one that runs now, or there is nothing good to go back to.
	if _asked and shell != null and waiting == 0 and not looking():
		_asked = false
		shell._look_for_update()

func looking() -> bool:
	return shell != null and shell.get_children().any(func(n): return n is HTTPRequest)

func _on_this_phone() -> int:
	if not FileAccess.file_exists(STATE): return 0
	var d = JSON.parse_string(FileAccess.get_file_as_string(STATE))
	var next := int(d.get("current", 0)) if d is Dictionary else 0
	return next if next > version and FileAccess.file_exists(PACK % next) else 0

## Every download of the shell passes by here. The first of a look is a few words about the newest version, the second that version.
func _listen(n: Node) -> void:
	if n is HTTPRequest: n.request_completed.connect(_heard)

func _heard(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if body.size() > 2000: return
	var d = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	offered = int(d.get("version", 0)) if d is Dictionary else 0
	print("GLOAM found version ", offered, " online")  # The emulator test waits for this.

## In words, for the menu.
func status() -> String:
	if offered > version and looking(): return "Version %d, version %d is on its way" % [version, offered]
	return "Version %d%s" % [version, ", the newest" if offered > 0 and offered <= version else ""]

## Closes the app and opens it again, which starts the version that waits. Save before.
func restart() -> void:
	if OS.has_feature("mobile"):
		# Android opens it again by itself. If it doesn't, closing it is what's left, and the screen has said so.
		if OS.create_instance([]) >= 0: await get_tree().create_timer(5.0).timeout
	else: OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()
