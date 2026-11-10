# inbox/fx_test/test_hunt_capture.gd
# Репродукция белого тумана в ОХОТЕ (жалоба владельца 11.11): старт охоты,
# кадр мира в PNG + сбор SCRIPT ERROR. Окно живёт ~25 с, выход по PID.
extends Node

var _capturer: Node = null

func _ready() -> void:
	# переживальщик смены сцены - в ROOT, вне main-сцены
	_capturer = Node.new()
	_capturer.set_script(load("res://inbox/fx_test/hunt_capture_worker.gd"))
	get_tree().root.add_child.call_deferred(_capturer)
	await get_tree().create_timer(1.2).timeout
	var gm = get_tree().get_first_node_in_group("game_manager")
	gm.save_locked = true
	var lab: Node = load("res://scenes/lab/lab.tscn").instantiate()
	add_child(lab)
	await get_tree().create_timer(2.0).timeout
	# старт охоты: params.hunt = true (старт боя дожмёт worker)
	gm.change_scene("run", {"hunt": true})
