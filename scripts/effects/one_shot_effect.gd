class_name OneShotEffect
extends CPUParticles2D
## One-shot particle burst that frees itself when finished.
## Set `rotation` before adding to the scene to aim the burst.


func _ready() -> void:
	one_shot = true
	emitting = true
	# Timer fallback so the effect is always freed, even if `finished` never fires.
	get_tree().create_timer(lifetime + 0.5).timeout.connect(queue_free)
