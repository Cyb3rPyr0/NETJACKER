extends Object
## One shared chip body. Each implant adds its own colour and symbol.

const BODY := Color("1a1824")
const PLATE := Color("2a2836")
const PIN := Color("c4b48a")
const INK := Color("0c0c12")
const TRACE := Color("3a3848")
const RIM := Color("101018")

## Function colours. The symbol stays unique per implant.
const TINT: Dictionary = {
	"hot_rounds": Color("e23b3b"),
	"heavy_barrel": Color("e23b3b"),
	"glass_rounds": Color("e23b3b"),
	"leech_coil": Color("3d8cff"),
	"blood_pump": Color("3d8cff"),
	"extended_mag": Color("3dcc6a"),
	"drum_mag": Color("3dcc6a"),
	"cooling_rig": Color("3dcc6a"),
	"grip_tape": Color("3dcc6a"),
	"steady_hands": Color("3dcc6a"),
	"volt_cell": Color("f0c43a"),
	"twin_servos": Color("f0c43a"),
	"servo_legs": Color("f0c43a"),
	"light_frame": Color("f0c43a"),
	"panic_servo": Color("f0c43a"),
	"bargain_chip": Color("e0a020"),
	"scavenger_chip": Color("e0a020"),
	"pierce_rounds": Color("c45cff"),
	"seeker_rounds": Color("c45cff"),
	"pulse_coil": Color("3ad0e8"),
	"spare_cell": Color("3ad0e8"),
	"arc_relay": Color("3ad0e8"),
	"surge_coil": Color("3ad0e8"),
	"wideband_emitter": Color("3ad0e8"),
	"heavy_capacitor": Color("3ad0e8"),
	"tight_beam": Color("3ad0e8"),
	"quick_discharge": Color("3ad0e8"),
	"overload_cell": Color("3ad0e8"),
	"echo_pulse": Color("3ad0e8"),
	"hold_charge": Color("3ad0e8"),
	"beam_cast": Color("e23b3b"),
	"ghost_mode": Color("3d8cff"),
	"cold_snap": Color("7ad8ff"),
	"pull_request": Color("c45cff"),
	"mine": Color("e0a020"),
	"aftershock": Color("3ad0e8"),
	"brace_driver": Color("f0c43a"),
	"long_buffer": Color("3dcc6a"),
	"slip_rounds": Color("c45cff"),
	"lock_routine": Color("c45cff"),
	"haggle_script": Color("e0a020"),
	"triage_script": Color("3d8cff"),
	"sprint_cache": Color("f0c43a"),
	"soft_broadcast": Color("3ad0e8"),
	"hard_pulse": Color("3ad0e8"),
	"fork_call": Color("3ad0e8"),
	"linger_cell": Color("3ad0e8"),
	"close_burst": Color("3ad0e8"),
}

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var tint: Color = TINT.get(id, Color("3ad0e8"))
	_board(root, tint)
	_symbol(root, id, tint)
	return root

## Dark board, gold contacts, traces and a raised die. About one unit across.
static func _board(root: Node3D, tint: Color) -> void:
	_box(root, Vector3(1.02, 0.08, 1.02), Vector3.ZERO, RIM)
	_box(root, Vector3(0.94, 0.1, 0.94), Vector3(0.0, 0.01, 0.0), BODY)
	_box(root, Vector3(0.78, 0.03, 0.78), Vector3(0.0, 0.065, 0.0), PLATE)
	# Corner cuts, so the board reads as a part and not a tile.
	for corner: Vector3 in [Vector3(-0.4, 0.07, -0.4), Vector3(0.4, 0.07, -0.4), Vector3(-0.4, 0.07, 0.4), Vector3(0.4, 0.07, 0.4)]:
		_box(root, Vector3(0.1, 0.025, 0.1), corner, INK)
		_box(root, Vector3(0.035, 0.03, 0.035), corner, tint.darkened(0.25))
	# Gold fingers on the left and right edges.
	for i in 7:
		var z := -0.36 + i * 0.12
		_box(root, Vector3(0.14, 0.035, 0.055), Vector3(-0.5, 0.02, z), PIN)
		_box(root, Vector3(0.14, 0.035, 0.055), Vector3(0.5, 0.02, z), PIN)
		_box(root, Vector3(0.05, 0.02, 0.03), Vector3(-0.4, 0.075, z), PIN.darkened(0.35))
		_box(root, Vector3(0.05, 0.02, 0.03), Vector3(0.4, 0.075, z), PIN.darkened(0.35))
	# Short contacts on the front and back.
	for i in 4:
		var x := -0.24 + i * 0.16
		_box(root, Vector3(0.055, 0.03, 0.12), Vector3(x, 0.02, -0.49), PIN)
		_box(root, Vector3(0.055, 0.03, 0.12), Vector3(x, 0.02, 0.49), PIN)
	# Traces running off the die.
	_box(root, Vector3(0.62, 0.012, 0.018), Vector3(0.0, 0.082, -0.28), TRACE)
	_box(root, Vector3(0.62, 0.012, 0.018), Vector3(0.0, 0.082, 0.28), TRACE)
	_box(root, Vector3(0.018, 0.012, 0.5), Vector3(-0.28, 0.082, 0.0), TRACE)
	_box(root, Vector3(0.018, 0.012, 0.5), Vector3(0.28, 0.082, 0.0), TRACE)
	_box(root, Vector3(0.22, 0.012, 0.018), Vector3(-0.18, 0.082, -0.16), tint.darkened(0.35))
	_box(root, Vector3(0.018, 0.012, 0.18), Vector3(0.2, 0.082, 0.12), tint.darkened(0.35))
	# Small parts beside the die.
	_box(root, Vector3(0.06, 0.03, 0.04), Vector3(-0.32, 0.088, -0.32), Color("8a8470"))
	_box(root, Vector3(0.04, 0.03, 0.06), Vector3(0.32, 0.088, 0.32), Color("6a6878"))
	_box(root, Vector3(0.045, 0.028, 0.045), Vector3(0.32, 0.086, -0.32), tint.darkened(0.15))
	_box(root, Vector3(0.035, 0.026, 0.035), Vector3(-0.32, 0.084, 0.32), PIN.darkened(0.2))
	# Raised die and a dark inset the symbol sits in.
	_box(root, Vector3(0.7, 0.04, 0.7), Vector3(0.0, 0.095, 0.0), RIM)
	_box(root, Vector3(0.64, 0.035, 0.64), Vector3(0.0, 0.11, 0.0), tint.darkened(0.55))
	_box(root, Vector3(0.58, 0.02, 0.58), Vector3(0.0, 0.125, 0.0), INK)

static func _symbol(root: Node3D, id: String, tint: Color) -> void:
	var mark := Node3D.new()
	mark.scale = Vector3(2.15, 1.0, 2.15)
	root.add_child(mark)
	_draw_symbol(mark, id, tint)

static func _draw_symbol(root: Node3D, id: String, tint: Color) -> void:
	var y := 0.145
	match id:
		"hot_rounds":
			_box(root, Vector3(0.06, 0.02, 0.26), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.26, 0.02, 0.06), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.05), Vector3(0.0, y, 0.0), tint.lightened(0.25))
		"heavy_barrel":
			_box(root, Vector3(0.28, 0.02, 0.08), Vector3(-0.02, y, 0.0), tint)
			_box(root, Vector3(0.08, 0.02, 0.16), Vector3(0.12, y, 0.0), tint)
			_box(root, Vector3(0.06, 0.02, 0.06), Vector3(-0.12, y, 0.0), INK)
		"glass_rounds":
			_box(root, Vector3(0.05, 0.02, 0.26), Vector3(-0.07, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.26), Vector3(0.07, y, 0.03), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(0.0, y, -0.1), tint.lightened(0.2))
		"leech_coil":
			_ring(root, 0.12, y, tint)
			_box(root, Vector3(0.045, 0.02, 0.14), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.1, 0.02, 0.045), Vector3(0.0, y, 0.0), tint)
		"blood_pump":
			_box(root, Vector3(0.2, 0.02, 0.06), Vector3(0.0, y, -0.04), tint)
			_box(root, Vector3(0.06, 0.02, 0.18), Vector3(0.0, y, 0.03), tint)
			_box(root, Vector3(0.1, 0.02, 0.06), Vector3(-0.07, y, 0.1), tint)
			_box(root, Vector3(0.1, 0.02, 0.06), Vector3(0.07, y, 0.1), tint)
		"extended_mag":
			_box(root, Vector3(0.08, 0.02, 0.26), Vector3(-0.07, y, 0.0), tint)
			_box(root, Vector3(0.08, 0.02, 0.26), Vector3(0.07, y, 0.0), tint)
			_box(root, Vector3(0.2, 0.02, 0.04), Vector3(0.0, y, 0.1), tint)
		"drum_mag":
			_ring(root, 0.13, y, tint)
			_ring(root, 0.06, y, tint)
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(0.0, y, 0.0), INK)
		"cooling_rig":
			for i in 4:
				_box(root, Vector3(0.26, 0.02, 0.035), Vector3(0.0, y, -0.12 + i * 0.08), tint)
		"grip_tape":
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, -0.08), tint)
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, 0.08), tint)
			_box(root, Vector3(0.045, 0.02, 0.2), Vector3(0.0, y, 0.0), tint.lightened(0.15))
		"steady_hands":
			_box(root, Vector3(0.04, 0.02, 0.24), Vector3(-0.09, y, 0.0), tint)
			_box(root, Vector3(0.04, 0.02, 0.16), Vector3(0.0, y, 0.03), tint)
			_box(root, Vector3(0.04, 0.02, 0.24), Vector3(0.09, y, 0.0), tint)
		"volt_cell":
			_box(root, Vector3(0.06, 0.02, 0.16), Vector3(-0.05, y, -0.05), tint)
			_box(root, Vector3(0.16, 0.02, 0.05), Vector3(0.01, y, 0.0), tint)
			_box(root, Vector3(0.06, 0.02, 0.16), Vector3(0.06, y, 0.06), tint)
		"twin_servos":
			_ring(root, 0.07, y, tint, Vector3(-0.09, 0.0, 0.0))
			_ring(root, 0.07, y, tint, Vector3(0.09, 0.0, 0.0))
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(-0.09, y, 0.0), INK)
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(0.09, y, 0.0), INK)
		"servo_legs":
			_box(root, Vector3(0.05, 0.02, 0.2), Vector3(-0.08, y, 0.02), tint)
			_box(root, Vector3(0.05, 0.02, 0.2), Vector3(0.08, y, -0.02), tint)
			_box(root, Vector3(0.12, 0.02, 0.045), Vector3(-0.04, y, -0.1), tint)
			_box(root, Vector3(0.12, 0.02, 0.045), Vector3(0.04, y, 0.1), tint)
		"light_frame":
			_box(root, Vector3(0.24, 0.02, 0.04), Vector3(0.0, y, -0.08), tint)
			_box(root, Vector3(0.04, 0.02, 0.2), Vector3(-0.1, y, 0.02), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(-0.02, y, 0.1), tint)
		"panic_servo":
			_box(root, Vector3(0.055, 0.02, 0.18), Vector3(0.0, y, -0.03), tint)
			_box(root, Vector3(0.055, 0.02, 0.055), Vector3(0.0, y, 0.12), tint)
		"bargain_chip":
			_box(root, Vector3(0.22, 0.02, 0.045), Vector3(0.02, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.14), Vector3(-0.09, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.08), Vector3(0.1, y, -0.06), tint)
		"scavenger_chip":
			_box(root, Vector3(0.06, 0.02, 0.22), Vector3(-0.08, y, 0.0), tint)
			_box(root, Vector3(0.16, 0.02, 0.05), Vector3(0.04, y, -0.07), tint)
			_box(root, Vector3(0.16, 0.02, 0.05), Vector3(0.04, y, 0.07), tint)
		"pierce_rounds":
			_box(root, Vector3(0.05, 0.02, 0.24), Vector3(0.0, y, 0.02), tint)
			_box(root, Vector3(0.14, 0.02, 0.05), Vector3(0.0, y, -0.1), tint)
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(0.0, y, 0.14), tint.lightened(0.25))
		"seeker_rounds":
			_ring(root, 0.12, y, tint)
			_box(root, Vector3(0.04, 0.02, 0.16), Vector3(0.1, y, -0.04), tint)
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		"pulse_coil":
			_ring(root, 0.13, y, tint)
			_ring(root, 0.07, y, tint)
		"spare_cell":
			_box(root, Vector3(0.2, 0.02, 0.12), Vector3(-0.02, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.06), Vector3(0.12, y, 0.0), tint)
			_box(root, Vector3(0.12, 0.02, 0.04), Vector3(-0.02, y, 0.0), INK)
		"arc_relay":
			_box(root, Vector3(0.08, 0.02, 0.08), Vector3(-0.1, y, 0.06), tint)
			_box(root, Vector3(0.08, 0.02, 0.08), Vector3(0.1, y, -0.06), tint)
			_box(root, Vector3(0.2, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.04, 0.02, 0.1), Vector3(-0.02, y, 0.0), tint.lightened(0.2))
		"surge_coil":
			_box(root, Vector3(0.05, 0.02, 0.24), Vector3(-0.06, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.24), Vector3(0.06, y, 0.0), tint)
			_box(root, Vector3(0.2, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		"wideband_emitter":
			_box(root, Vector3(0.08, 0.02, 0.08), Vector3(0.0, y, 0.1), tint)
			_box(root, Vector3(0.18, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.28, 0.02, 0.04), Vector3(0.0, y, -0.1), tint)
		"heavy_capacitor":
			_box(root, Vector3(0.24, 0.02, 0.24), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.12, 0.02, 0.12), Vector3(0.0, y, 0.005), INK)
			_box(root, Vector3(0.05, 0.02, 0.05), Vector3(0.0, y, 0.01), tint)
		"tight_beam":
			_box(root, Vector3(0.045, 0.02, 0.26), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(0.0, y, 0.1), tint)
			_box(root, Vector3(0.08, 0.02, 0.04), Vector3(0.0, y, -0.1), tint)
		"quick_discharge":
			_box(root, Vector3(0.2, 0.02, 0.04), Vector3(-0.02, y, -0.06), tint)
			_box(root, Vector3(0.2, 0.02, 0.04), Vector3(0.02, y, 0.06), tint)
			_box(root, Vector3(0.04, 0.02, 0.12), Vector3(0.0, y, 0.0), tint)
		"overload_cell":
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, -0.08), tint)
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.24, 0.02, 0.045), Vector3(0.0, y, 0.08), tint)
			_box(root, Vector3(0.04, 0.02, 0.04), Vector3(0.1, y, 0.08), tint.lightened(0.3))
		"pull_request":
			_box(root, Vector3(0.04, 0.02, 0.2), Vector3(-0.08, y, 0.02), tint)
			_box(root, Vector3(0.04, 0.02, 0.2), Vector3(0.08, y, 0.02), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(0.0, y, -0.08), tint)
		"mine":
			_ring(root, 0.1, y, tint)
			_box(root, Vector3(0.05, 0.02, 0.05), Vector3(0.0, y, 0.0), tint)
		"beam_cast":
			_box(root, Vector3(0.045, 0.02, 0.26), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.1, 0.02, 0.04), Vector3(0.0, y, -0.12), tint)
		"ghost_mode":
			_ring(root, 0.12, y, tint)
			_box(root, Vector3(0.06, 0.02, 0.06), Vector3(0.0, y, 0.0), tint)
		"cold_snap":
			_box(root, Vector3(0.04, 0.02, 0.24), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.24, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		"echo_pulse":
			_ring(root, 0.06, y, tint)
			_ring(root, 0.12, y, tint)
			_box(root, Vector3(0.035, 0.02, 0.035), Vector3(0.0, y, 0.0), tint)
		"aftershock":
			_ring(root, 0.12, y, tint)
			_box(root, Vector3(0.05, 0.02, 0.14), Vector3(0.0, y, 0.02), tint)
			_box(root, Vector3(0.12, 0.02, 0.045), Vector3(0.0, y, -0.08), tint)
		"brace_driver":
			_box(root, Vector3(0.22, 0.02, 0.05), Vector3(0.0, y, -0.08), tint)
			_box(root, Vector3(0.05, 0.02, 0.18), Vector3(-0.08, y, 0.02), tint)
			_box(root, Vector3(0.05, 0.02, 0.18), Vector3(0.08, y, 0.02), tint)
		"long_buffer":
			_box(root, Vector3(0.07, 0.02, 0.26), Vector3(-0.09, y, 0.0), tint)
			_box(root, Vector3(0.07, 0.02, 0.26), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.07, 0.02, 0.26), Vector3(0.09, y, 0.0), tint)
		"slip_rounds":
			_box(root, Vector3(0.05, 0.02, 0.22), Vector3(-0.06, y, 0.02), tint)
			_box(root, Vector3(0.05, 0.02, 0.22), Vector3(0.06, y, 0.02), tint)
			_box(root, Vector3(0.16, 0.02, 0.04), Vector3(0.0, y, -0.1), tint)
		"lock_routine":
			_ring(root, 0.11, y, tint)
			_box(root, Vector3(0.04, 0.02, 0.1), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.1, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		"haggle_script":
			_box(root, Vector3(0.18, 0.02, 0.05), Vector3(0.0, y, 0.08), tint)
			_box(root, Vector3(0.05, 0.02, 0.16), Vector3(-0.07, y, -0.02), tint)
			_box(root, Vector3(0.12, 0.02, 0.05), Vector3(0.04, y, -0.06), tint)
		"triage_script":
			_box(root, Vector3(0.22, 0.02, 0.05), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.05, 0.02, 0.22), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.08, 0.02, 0.08), Vector3(0.1, y, 0.1), tint.lightened(0.2))
		"sprint_cache":
			_box(root, Vector3(0.16, 0.02, 0.045), Vector3(-0.02, y, -0.08), tint)
			_box(root, Vector3(0.2, 0.02, 0.045), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.12, 0.02, 0.045), Vector3(0.04, y, 0.08), tint)
		"soft_broadcast":
			_box(root, Vector3(0.06, 0.02, 0.06), Vector3(0.0, y, 0.1), tint)
			_box(root, Vector3(0.16, 0.02, 0.035), Vector3(0.0, y, 0.02), tint)
			_box(root, Vector3(0.26, 0.02, 0.035), Vector3(0.0, y, -0.06), tint)
			_box(root, Vector3(0.32, 0.02, 0.03), Vector3(0.0, y, -0.13), tint.darkened(0.1))
		"hard_pulse":
			_box(root, Vector3(0.22, 0.02, 0.22), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.1, 0.02, 0.1), Vector3(0.0, y, 0.005), INK)
			_box(root, Vector3(0.18, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		"fork_call":
			_box(root, Vector3(0.07, 0.02, 0.07), Vector3(0.0, y, 0.1), tint)
			_box(root, Vector3(0.07, 0.02, 0.07), Vector3(-0.1, y, -0.08), tint)
			_box(root, Vector3(0.07, 0.02, 0.07), Vector3(0.1, y, -0.08), tint)
			_box(root, Vector3(0.04, 0.02, 0.14), Vector3(-0.04, y, 0.0), tint)
			_box(root, Vector3(0.04, 0.02, 0.14), Vector3(0.04, y, 0.0), tint)
		"linger_cell":
			_ring(root, 0.13, y, tint)
			_box(root, Vector3(0.04, 0.02, 0.12), Vector3(0.0, y, 0.02), tint)
			_box(root, Vector3(0.1, 0.02, 0.04), Vector3(0.04, y, -0.02), tint)
		"close_burst":
			_box(root, Vector3(0.18, 0.02, 0.04), Vector3(0.02, y, -0.05), tint)
			_box(root, Vector3(0.1, 0.02, 0.04), Vector3(-0.02, y, 0.06), tint)
			_box(root, Vector3(0.04, 0.02, 0.12), Vector3(0.0, y, 0.0), tint)
		"hold_charge":
			_ring(root, 0.11, y, tint)
			_box(root, Vector3(0.04, 0.02, 0.16), Vector3(0.0, y, 0.0), tint)
			_box(root, Vector3(0.1, 0.02, 0.04), Vector3(0.0, y, 0.0), tint)
		_:
			_box(root, Vector3(0.16, 0.02, 0.16), Vector3(0.0, y, 0.0), tint)

static func _box(root: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = _paint(colour)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

static func _ring(root: Node3D, radius: float, y: float, colour: Color, at: Vector3 = Vector3.ZERO) -> void:
	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(radius - 0.028, 0.012)
	torus.outer_radius = radius
	torus.rings = 16
	torus.ring_segments = 10
	mesh.mesh = torus
	mesh.position = at + Vector3(0.0, y, 0.0)
	mesh.material_override = _paint(colour)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

static func _paint(colour: Color) -> ShaderMaterial:
	var key := colour.to_html(false)
	if _paints.has(key):
		return _paints[key]
	var paint := ShaderMaterial.new()
	paint.shader = CHIP
	paint.set_shader_parameter("colour", colour)
	_paints[key] = paint
	return paint

const CHIP: Shader = preload("res://scripts/render/chip_look.gdshader")
static var _paints: Dictionary = {}
