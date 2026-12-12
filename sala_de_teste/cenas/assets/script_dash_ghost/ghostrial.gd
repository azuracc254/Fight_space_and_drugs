extends Node2D

@export var tempo = 0.15
func _ready():
	var tween = create_tween()
	tween.parallel().tween_property(self, "modulate:a", 0.0, tempo)
	tween.parallel().tween_property(self, "scale", scale * 0.4, tempo)
	await tween.finished
	queue_free()
