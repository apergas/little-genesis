extends CanvasLayer

signal reset_requested()

func _ready() -> void:
	get_viewport().size_changed.connect(layout)
	layout()
	$Recenter.pressed.connect(_on_recenter_pressed)

func _on_recenter_pressed() -> void:
	reset_requested.emit()

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var margin := Vector4(16, 16, 16, 16)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_factor := size / Vector2(get_window().size)
		var start := Vector2(safe.position) * scale_factor
		var end := size - Vector2(safe.end) * scale_factor
		margin += Vector4(start.x, start.y, end.x, end.y)
	$Caption.position = Vector2(margin.x, margin.y)
	$Recenter.position = Vector2(size.x - margin.z - $Recenter.size.x, margin.y)
	$Caption.visible = $Caption.position.x + $Caption.size.x < $Recenter.position.x
	$Reduce.add_theme_constant_override("h_separation", 12)
	var bottom := size.y - margin.w
	$Reduce.position = Vector2(margin.x, bottom - $Reduce.size.y)
	if size.x - margin.x - margin.z < 660:
		$Reduce.position.x = (size.x - $Reduce.size.x) / 2.0
		bottom -= $Reduce.size.y + 8
	$Chop.position.y = bottom - $Chop.size.y
	$Selection.position.y = $Chop.position.y - $Selection.size.y - 8
