extends Node3D

signal finished

const HOME := Vector3(-0.65, 1.17, 2.08)
const BEND := Vector3(-2.02, 1.15, 2.09)
const LEG := 1.25
const WALK := 2.0 * LEG
const CHOP := 2.4
const END := WALK * 2.0 + CHOP

var elapsed := 0.0
var reduced_motion := false
var active := false
var tree: Vector3
var stop: Vector3
@onready var model := $Model
@onready var axe := $Model/Axe
@onready var log_mesh := $Model/Log

func _ready() -> void:
	position = HOME
	axe.reparent($Model/RightArm)
	axe.rotation.z = PI
	pose(0.0, false)

func start(target: Vector3) -> void:
	if active:
		return
	tree = target
	stop = Vector3(tree.x + 0.237, 1.10, tree.z + 0.68)
	elapsed = 0.0
	active = true
	_process(0.0)

func pose(stride: float, carrying: bool) -> void:
	model.position.y = 0.0 if reduced_motion else absf(stride) * 0.045
	$Model/LeftLeg.rotation.x = stride * 0.55
	$Model/RightLeg.rotation.x = -stride * 0.55
	$Model/RightArm.rotation.x = -1.55 if carrying else -0.25 + stride * 0.32
	$Model/LeftArm.rotation.x = -1.55 if carrying else -stride * 0.32
	axe.visible = not carrying
	axe.rotation.x = 0.0
	log_mesh.visible = carrying

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	if elapsed >= END:
		active = false
		position = HOME
		rotation = Vector3.ZERO
		pose(0.0, false)
		finished.emit()
		return
	if elapsed >= WALK and elapsed < WALK + CHOP:
		position = stop
		rotation.y = PI
		pose(0.0, false)
		axe.rotation.x = 0.96
		var cycle := fmod((elapsed - WALK) * 3.0 / CHOP, 1.0)
		var swing := smoothstep(0.0, 0.68, cycle) - smoothstep(0.68, 0.91, cycle)
		$Model/RightArm.rotation.x = -1.05 - (0.35 if reduced_motion else 1.65) * swing
		return
	var carrying := elapsed >= WALK + CHOP
	var t := END - elapsed if carrying else elapsed
	var a := HOME if t < LEG else BEND
	var b := BEND if t < LEG else stop
	position = a.lerp(b, (t if t < LEG else t - LEG) / LEG)
	var direction := a - b if carrying else b - a
	look_at(position + Vector3(direction.x, 0, direction.z), Vector3.UP, true)
	pose(sin(t * TAU * 2.0), carrying)
