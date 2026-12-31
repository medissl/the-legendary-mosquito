extends SceneTree
var failures: int=0
func _initialize() -> void:
	var won: int=0
	for fps in [30,60]:
		for seed_value in range(1,21):
			var b:=MosquitoBrain.new(seed_value)
			var aim:=Vector2(.5,.62);var react: float=0;var followup: float=0
			var dt: float=1.0/fps
			for frame in range(fps*70):
				var next: Vector2=aim.move_toward(b.position,.23*dt)
				var speed: float=next.distance_to(aim)/dt;aim=next
				if b.phase==MosquitoBrain.Phase.OPENING:
					react+=dt
					if react>.10 and not b.held and b.in_palms(aim): b.press(aim,speed)
				else: react=0
				if b.phase==MosquitoBrain.Phase.CAUGHT:
					followup+=dt
					if followup>.12 and b.held: b.release()
					if followup>.19: b.press(aim,speed);followup=0
				elif b.held and b.pending_contact<0: b.release()
				b.step(dt,aim,speed)
				if b.phase==MosquitoBrain.Phase.DEAD: won+=1;break
			if b.phase!=MosquitoBrain.Phase.DEAD: failures+=1;push_error("No attainable win for seed %d at %d FPS"%[seed_value,fps])
	print("RESULT: %d/40 seeded wins using slow tracking, 100ms reaction and real delayed contact"%won)
	quit(0 if failures==0 else 1)
