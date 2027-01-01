extends SceneTree
var failures: int=0
func check(value: bool,label: String) -> void:
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func _initialize() -> void:
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="gl_compatibility","Default rendering requires OpenGL 3.3 rather than DirectX 12")
	check(not ProjectSettings.get_setting("application/boot_splash/show_image"),"The Godot splash image is disabled")
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://scenes/boot.tscn","A lightweight visible loading scene precedes 3D resource loading")
	check(ProjectSettings.get_setting("application/config/version")=="0.3.0","Application reports v0.3.0")
	var config:=ConfigFile.new();config.load("res://export_presets.cfg")
	check(config.get_value("preset.0.options","binary_format/embed_pck",false),"Windows export embeds its game data inside the EXE")
	print("RESULT: startup configuration failures=",failures);quit(failures)
