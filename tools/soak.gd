extends Node
## Automated stress test: every character in every area with every monster and boss, random actions.
##   godot --headless --path . --fixed-fps 60 res://tools/soak.tscn
## It changes the progress saved on this machine (user://progress.cfg).
const KINDS := ["zombie","dog","mutant","baby","fury_baby","robot","drone","spitter","mimic","patient","screamer","skeleton","wraith","skeleton_mage","mech_spider","rogue_wolf","rogue_turret","rogue_mine","death",
 "boss","banshee_boss","prisoner_boss","foreman","ravener","queen","doctor","lich","conquest","war","famine","pale_rider","purple_boss","green_boss","white_boss"]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	get_parent().remove_child.call_deferred(self); await tree_exited
	Engine.get_main_loop().root.add_child(self)
	seed(3)
	Game.rivals = {"green": Game.BEATEN, "white": Game.BEATEN}  # a locked character would be played as Red
	Game.purple_unlocked = true
	Game.gold_unlocked = true
	Game.credits = 100000
	var chars := ["red","green","white","purple","gold"]
	var all: Array[float] = []
	for ci in chars.size():
		Game.character = chars[ci]; Game.start_run(7)
		await get_tree().process_frame
		for area in Game.AREA_ORDER + ["city"]:
			if area != Game.current_area: Game.show_area(area)
			var w := Game.get_area(area)
			if w.players.is_empty(): w.player = w.add_player(1, chars[ci], {})
			Game.level = 4
			while w.view == null or w.view._cover != null: await get_tree().process_frame
			var ri := w.gen.boss_room if w.gen.boss_room >= 0 else 1
			w.player.global_position = w.room_rect_px(ri).get_center() + Vector2(0, 40)
			var ai := Game.AREA_ORDER.find(area)
			for k in KINDS.size():
				if k % 8 == ai: w.spawn_enemy(w.player.global_position + Vector2(60, -30).rotated(k), KINDS[k])
			var t: Array[float] = []
			for f in 420:
				w.player.hp = w.player.max_hp; w.player.dead = false; w.player.stock.fill(9)
				if f % 40 == 0: w.player.select_weapon((f / 40) % 4); Input.action_release("fire")
				if f % 40 == 4: Input.action_press("fire")
				if f % 60 == 0:
					for a in ["move_left","move_right","move_up","move_down"]: Input.action_release(a)
					Input.action_press(["move_left","move_right","move_up","move_down"][randi() % 4])
				w.player.aim = Vector2.from_angle(f * .03)
				if f == 300:
					for e in w.enemies.duplicate():
						if randf() < .6 and not e.dead: e.take_damage(500, Vector2.RIGHT, 10)
				var u := Time.get_ticks_usec()
				await get_tree().process_frame
				if Time.get_ticks_usec() - u > 9000: print("ZZ slow frame ", f, " ", (Time.get_ticks_usec() - u) / 1000)
				t.append((Time.get_ticks_usec() - u) / 1000.0)
			t.sort(); all.append_array(t)
			print("ZZ %s %s: %d mobs, median %.1f  99%% %.1f  worst %.1f ms" % [chars[ci], area, w.enemies.size(), t[210], t[415], t[419]])
	all.sort(); print("ZZ all: median %.2f 95%% %.2f 99%% %.2f worst %.1f" % [all[all.size()/2], all[int(all.size()*.95)], all[int(all.size()*.99)], all[-1]])
	get_tree().quit()
