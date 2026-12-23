class_name ScrapyardShop
extends ShopRoom
## Scrapyard shop. Stands are placed on open floor after the room is built.

func build_scrapyard(kind: String, seed_value: int, shape: String, open: Array[Vector2i], is_start: bool) -> void:
	KitBuilder.build(self, kind, seed_value, open, is_start)


func get_offer_slots() -> Array[Vector2]:
	return KitBuilder.offer_slots(self)


func get_reward_position() -> Vector2:
	return KitBuilder.reward_position(self)
