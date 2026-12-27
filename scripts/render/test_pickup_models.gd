extends Object
## Scrap, hearts and the health module as small 3D icons, tipped up so the camera sees the front.

const Toon := preload("res://scripts/render/test_toon.gd")
const BRIGHTEN: float = 1.1
const SIZE: float = 2.1
const TILT: float = deg_to_rad(-40.0)

const MODELS: Dictionary = {
	"scrap": preload("res://assets/models/pickups/scrap.glb"),
	"heart": preload("res://assets/models/pickups/heart.glb"),
	"half": preload("res://assets/models/pickups/half-heart.glb"),
	"module": preload("res://assets/models/pickups/health-module.glb"),
}

const HEART: Array[String] = ["761012", "a81c1c", "ce2a28", "e84e46"]
const PINK: Array[String] = ["780c40", "b41860", "e62882", "ff5aa0"]
const TONES: Dictionary = {
	"gun": ["111118", "1e1e28", "2c2c38", "3e3e4c"],
	"metal": ["161522", "232031", "302c41", "423d55"],
	"dark": ["090911", "0e0e19", "151422", "1e1b2d"],
	"empty": ["0a0a10", "100f18", "181622", "22202e"],
	"heartshade": ["4e0a0e", "701012", "941818", "b02422"],
	## Darker than the HUD icon on purpose: the room lights bring it back to the same gold.
	"gold": ["57360c", "805314", "a2701c", "b68b38"],
	"cyan": ["1fb8da", "1fb8da", "1fb8da", "1fb8da"],
}

static func build(kind: String) -> Node3D:
	var tones: Dictionary = TONES.duplicate()
	tones["heart"] = PINK if kind == "module" else HEART
	var model: Node3D = (MODELS[kind] as PackedScene).instantiate() as Node3D
	Toon.paint(model, BRIGHTEN, 0.006, tones)
	model.scale = Vector3.ONE * SIZE
	model.position.y = -0.1 * SIZE
	var tip := Node3D.new()
	tip.rotation.x = TILT
	tip.add_child(model)
	var holder := Node3D.new()
	holder.add_child(tip)
	return holder
