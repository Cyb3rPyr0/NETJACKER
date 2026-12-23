class_name ScrapyardRoom
extends Room
## Combat or boss scrapyard room. FloorManager calls build_scrapyard() before configure().

func build_scrapyard(kind: String, seed_value: int, shape: String, open: Array[Vector2i], is_start: bool) -> void:
	ScrapyardBuilder.build(self, kind, seed_value, shape, open, is_start)


func get_reward_position() -> Vector2:
	return ScrapyardBuilder.reward_position(self)
