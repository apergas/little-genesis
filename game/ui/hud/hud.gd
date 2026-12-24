extends CanvasLayer

signal reset_requested()

func _ready() -> void:
	$Recenter.pressed.connect(_on_recenter_pressed)

func _on_recenter_pressed() -> void:
	reset_requested.emit()
