extends Node
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var ps: PackedScene = load("res://ui/hud/hud.tscn")
	print("SCENE_LOADED=", ps != null)
	if ps != null:
		var inst := ps.instantiate()   # БЕЗ добавления в дерево - _ready не звать
		var rtl := inst.get_node_or_null("Resources/StalkerCountLabel")
		print("STALKER_RTL=", rtl is RichTextLabel, " bbcode=", rtl.bbcode_enabled if rtl else false)
		var el := inst.get_node_or_null("Resources/EnergyLabel")
		print("ENERGY_RTL=", el is RichTextLabel)
		inst.queue_free()
	get_tree().quit()
