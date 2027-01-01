extends SceneTree
var checks: int=0
var failures: int=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	game._start_round();await process_frame;await process_frame
	game.set_process(false);game.hud.set_process(false)
	game.condition.heat=.5
	for i in range(30): game.hud.spawn_sweat()
	check(game.hud.sweat.is_empty(),"Half stamina does not spray duplicate droplets")
	game.condition.heat=.9
	for i in range(100): game.hud.spawn_sweat()
	check(game.hud.sweat.size()==2,"A hot clap emits just one droplet per hand and repeated calls are throttled")
	game.hud._process(.33);game.hud.spawn_sweat()
	check(game.hud.sweat.size()<=4,"Overlapping bursts remain capped at four droplets")
	game.hud._process(.5)
	check(game.hud.sweat.is_empty(),"Sweat expires promptly without new claps")
	for i in range(30):
		var motion:=InputEventMouseMotion.new();motion.position=Vector2(100+i*20,280)
		Input.parse_input_event(motion)
	check(game.hud.sweat.is_empty(),"Moving the mouse alone creates no droplets")
	for i in range(10): game.make_afterimage()
	check(game.afterimages.size()==3,"Dodge echoes are capped at three active insect silhouettes")
	var material: ShaderMaterial=game.afterimages[0].find_children("*","MeshInstance3D",true,false)[0].material_override
	await create_timer(.1).timeout
	var alpha: float=material.get_shader_parameter("opacity")
	check(alpha>0 and alpha<.34,"Dodge echoes visibly fade during their 220ms lifetime")
	await create_timer(.2).timeout
	var alive: int=0
	for ghost in game.afterimages:
		if is_instance_valid(ghost) and ghost.visible: alive+=1
	check(alive==0 and game.combat_fx.echoes.size()==3,"Dash echoes disappear and retain a fixed three-node pool")
	game.afterimages.clear()
	game.reduced_motion=true;game.make_afterimage()
	check(game.afterimages.is_empty(),"Reduced motion suppresses blue echoes")
	game.hud.sweat_cooldown=0;game.hud.spawn_sweat()
	check(game.hud.sweat.is_empty(),"Reduced motion suppresses sweat bursts")
	game.queue_free();await process_frame;await process_frame
	print("RESULT: %d feedback checks, %d failures"%[checks,failures]);quit(0 if failures==0 else 1)
