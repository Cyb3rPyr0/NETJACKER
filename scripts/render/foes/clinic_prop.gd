extends Node3D
## A tool the Chief Surgeon throws. Runs `step` each frame and frees itself after `life`.

var life := 1.0
var age := 0.0
var step: Callable

func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
		return
	if step.is_valid():
		step.call(self, age / life, delta)
