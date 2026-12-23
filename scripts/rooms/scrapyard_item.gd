class_name ScrapyardItem
extends ItemRoom
## Scrapyard reward room. Plinths are placed on open floor after the room is built.

func build_scrapyard(kind: String, seed_value: int, shape: String, open: Array[Vector2i], is_start: bool) -> void:
	ScrapyardBuilder.build(self, kind, seed_value, shape, open, is_start)


func get_choice_slots() -> Array[Vector2]:
	return ScrapyardBuilder.choice_slots(self)


func get_reward_position() -> Vector2:
	return ScrapyardBuilder.reward_position(self)
