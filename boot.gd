extends Node

const PREFIX := "[Defilade Mac]"
const MOD_FILES := [
	"DefiladeSE/core/DefiladeSE.gd",
	"DefiladeSE/core/DefiladeAPI.gd",
	"DefiladeSE/ui/ModMenu.gd",
	"no_ticket_loss/mod.json",
	"no_ticket_loss/main.gd",
]

func _ready() -> void:
	call_deferred("start_game")

func start_game() -> void:
	var executable_dir := OS.get_executable_path().get_base_dir()
	var resources := executable_dir.path_join("../Resources").simplify_path()
	var original_scene := FileAccess.get_file_as_string(resources.path_join("mod_start/original_scene.txt")).strip_edges()
	if original_scene.is_empty() or not ProjectSettings.load_resource_pack(resources.path_join("Base/Defilade.pck")):
		fail("Das originale Defilade-Spielpaket konnte nicht geladen werden.")
		return
	var mods_dir := OS.get_user_data_dir().path_join("mods")
	if not prepare_mod_files(resources.path_join("mod_payload"), mods_dir):
		return
	var source := mods_dir.path_join(MOD_FILES[0])
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string(source)
	if script.source_code.is_empty() or script.reload() != OK:
		fail("DefiladeSE konnte nicht geladen werden.")
		return
	var extender: Node = script.new()
	extender.name = "DefiladeSE"
	get_tree().root.add_child(extender)
	# DefiladeSE's “Open mods folder” action uses the first search directory.
	var search_dirs: Variant = extender.get("mod_search_dirs")
	if search_dirs is Array and search_dirs.has(mods_dir):
		search_dirs.erase(mods_dir)
		search_dirs.push_front(mods_dir)
	var scene := ResourceLoader.load(original_scene, "PackedScene") as PackedScene
	if not scene or get_tree().change_scene_to_packed(scene) != OK:
		fail("Die Defilade-Hauptszene konnte nicht gestartet werden.")
		return
	print(PREFIX, " STARTED ", original_scene)

func prepare_mod_files(payload: String, mods_dir: String) -> bool:
	var receipt := ConfigFile.new()
	var receipt_path := OS.get_user_data_dir().path_join("starter-seed.cfg")
	if FileAccess.file_exists(receipt_path) and receipt.load(receipt_path) != OK:
		push_warning(PREFIX + " Could not read the previous mod hashes. Preserving existing files.")
	var changed := false
	for name: String in MOD_FILES:
		var target := mods_dir.path_join(name)
		var source := payload.path_join(name)
		if not FileAccess.file_exists(source):
			fail("Missing bundled mod file: " + name)
			return false
		var incoming := FileAccess.get_sha256(source)
		var previous: String = receipt.get_value("hashes", name, "")
		if FileAccess.file_exists(target):
			var current := FileAccess.get_sha256(target)
			if current == incoming:
				if previous != incoming:
					receipt.set_value("hashes", name, incoming)
					changed = true
				continue
			if current != previous:
				continue
		if DirAccess.make_dir_recursive_absolute(target.get_base_dir()) != OK:
			fail("Cannot create the mod directory for " + name)
			return false
		var temporary := target + ".install-" + str(OS.get_process_id())
		if DirAccess.copy_absolute(source, temporary) != OK or DirAccess.rename_absolute(temporary, target) != OK:
			DirAccess.remove_absolute(temporary)
			fail("Cannot install " + name)
			return false
		receipt.set_value("hashes", name, incoming)
		changed = true
	if changed:
		var temporary := receipt_path + ".new-" + str(OS.get_process_id())
		if receipt.save(temporary) != OK or DirAccess.rename_absolute(temporary, receipt_path) != OK:
			DirAccess.remove_absolute(temporary)
			push_warning(PREFIX + " Could not save the installed mod hashes.")
	return true

func fail(message: String) -> void:
	push_error(PREFIX + " " + message)
	get_tree().quit(1)
