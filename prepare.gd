extends Node

const PREFIX := "[Defilade Mac]"
const START_SCENE := "res://mod_start/boot.tscn"
const PROJECT_FILE := "res://project.binary"
const EARLY_METADATA := [
	".godot/global_script_class_cache.cfg",
	".godot/uid_cache.bin",
	".godot/scene_groups_cache.cfg",
	".godot/extension_list.cfg",
]

var resources_dir: String

func _ready() -> void:
	resources_dir = OS.get_executable_path().get_base_dir().path_join("../Resources").simplify_path()
	var pack := resources_dir.path_join("Base/Defilade.pck")
	if not ProjectSettings.load_resource_pack(pack):
		fail("Das originale Defilade-Spielpaket konnte nicht geladen werden.")
		return
	for relative in EARLY_METADATA:
		if FileAccess.file_exists("res://" + relative) and not copy_resource(relative):
			return
	var extension_list := "res://.godot/extension_list.cfg"
	if FileAccess.file_exists(extension_list):
		for entry in FileAccess.get_file_as_string(extension_list).split("\n", false):
			var path := entry.strip_edges()
			if path.begins_with("res://") and path.ends_with(".gdextension"):
				if not copy_resource(path.trim_prefix("res://")):
					return
	if not prepare_project():
		return
	print(PREFIX, " PREPARED")
	get_tree().quit(0)

func copy_resource(relative: String) -> bool:
	var target := resources_dir.path_join(relative)
	if DirAccess.make_dir_recursive_absolute(target.get_base_dir()) != OK:
		return fail("Ordner für " + relative + " konnte nicht erstellt werden.")
	var src := FileAccess.open("res://" + relative, FileAccess.READ)
	var dst := FileAccess.open(target, FileAccess.WRITE)
	if not src or not dst:
		return fail("Metadaten konnten nicht kopiert werden: " + relative)
	dst.store_buffer(src.get_buffer(src.get_length()))
	if dst.get_error() != OK:
		return fail("Metadaten konnten nicht geschrieben werden: " + relative)
	return true

func prepare_project() -> bool:
	var src := FileAccess.open(PROJECT_FILE, FileAccess.READ)
	if not src or src.get_buffer(4).get_string_from_ascii() != "ECFG":
		return fail("Unbekanntes Format der Godot-Projekteinstellungen.")
	var entries: Dictionary = {}
	var count := src.get_32()
	if count > 100000:
		return fail("Ungültige Anzahl von Projekteinstellungen.")
	for i in count:
		var key := src.get_buffer(src.get_32()).get_string_from_utf8()
		var size := src.get_32()
		if size > src.get_length() - src.get_position():
			return fail("Unvollständige Projekteinstellungen.")
		entries[key] = src.get_buffer(size)
	var key := "application/run/main_scene"
	if not entries.has(key):
		return fail("In den Spieldaten ist keine Hauptszene angegeben.")
	var original_scene: Variant = bytes_to_var(entries[key])
	if not original_scene is String or original_scene.is_empty():
		return fail("Unlesbarer Pfad zur Hauptszene.")
	var splash_key := "application/boot_splash/image"
	if entries.has(splash_key):
		var splash: Variant = bytes_to_var(entries[splash_key])
		if splash is String and splash.begins_with("res://") and FileAccess.file_exists(splash):
			if not copy_resource(splash.trim_prefix("res://")):
				return false
	var scene_info := FileAccess.open(resources_dir.path_join("mod_start/original_scene.txt"), FileAccess.WRITE)
	if not scene_info:
		return fail("Der Pfad zur Hauptszene konnte nicht gespeichert werden.")
	scene_info.store_line(original_scene)
	scene_info.close()
	entries[key] = var_to_bytes(START_SCENE)
	entries["application/config/use_custom_user_dir"] = var_to_bytes(true)
	entries["application/config/custom_user_dir_name"] = var_to_bytes("Defilade-Mods")
	var target := resources_dir.path_join("project.binary")
	var dst := FileAccess.open(target + ".new", FileAccess.WRITE)
	if not dst:
		return fail("Die Einstellungen der Mod-Ausgabe konnten nicht geschrieben werden.")
	dst.store_buffer("ECFG".to_ascii_buffer())
	dst.store_32(entries.size())
	for name: String in entries:
		var bytes := name.to_utf8_buffer()
		var value: PackedByteArray = entries[name]
		dst.store_32(bytes.size())
		dst.store_buffer(bytes)
		dst.store_32(value.size())
		dst.store_buffer(value)
	dst.close()
	if DirAccess.rename_absolute(target + ".new", target) != OK:
		return fail("Die Einstellungen der Mod-Ausgabe konnten nicht aktiviert werden.")
	return true

func fail(message: String) -> bool:
	push_error(PREFIX + " " + message)
	get_tree().quit(1)
	return false
