class_name Tuning
extends RefCounted

# Every value here is a physical parameter: the garage sliders feed these
# straight into the rigid bodies, so customisation changes how the rig drives.

const KEYS := {
	"body_len": 130.0,
	"body_h": 44.0,
	"clearance": 18.0,
	"wheelbase": 112.0,
	"wheel_r": 26.0,
	"mass": 120.0,
	"engine": 5.0,
	"grip": 1.1,
	"susp": 0.5,
	"fuel": 5.0,
	"dual": 0.0,
	"wing": 0.0,
	"hue_body": 0.03,
	"hue_rim": 0.58,
	"hue_accent": 0.55,
}

const SPECS := [
	{"key": "body_len", "name": "Body length", "min": 90.0, "max": 240.0, "step": 2.0, "unit": "px"},
	{"key": "body_h", "name": "Body height", "min": 26.0, "max": 90.0, "step": 1.0, "unit": "px"},
	{"key": "clearance", "name": "Ground clearance", "min": 6.0, "max": 60.0, "step": 1.0, "unit": "px"},
	{"key": "wheelbase", "name": "Wheelbase", "min": 50.0, "max": 232.0, "step": 2.0, "unit": "px"},
	{"key": "wheel_r", "name": "Wheel radius", "min": 12.0, "max": 48.0, "step": 1.0, "unit": "px"},
	{"key": "mass", "name": "Chassis mass", "min": 55.0, "max": 260.0, "step": 5.0, "unit": "kg"},
	{"key": "engine", "name": "Engine power", "min": 1.0, "max": 10.0, "step": 0.5, "unit": "/10"},
	{"key": "grip", "name": "Tire grip", "min": 0.5, "max": 2.0, "step": 0.05, "unit": "x"},
	{"key": "susp", "name": "Suspension give", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
	{"key": "fuel", "name": "Fuel tank", "min": 1.0, "max": 10.0, "step": 0.5, "unit": "/10"},
	{"key": "dual", "name": "Dual rear tires", "min": 0.0, "max": 1.0, "step": 1.0, "unit": ""},
	{"key": "wing", "name": "Rear wing", "min": 0.0, "max": 1.0, "step": 1.0, "unit": ""},
	{"key": "hue_body", "name": "Paint colour", "min": 0.0, "max": 1.0, "step": 0.005, "unit": ""},
	{"key": "hue_rim", "name": "Rim colour", "min": 0.0, "max": 1.0, "step": 0.005, "unit": ""},
	{"key": "hue_accent", "name": "Accent colour", "min": 0.0, "max": 1.0, "step": 0.005, "unit": ""},
]

const PRESETS := [
	{"name": "Stock", "t": {}},
	{
		"name": "Monster",
		"t": {
			"body_len": 170.0, "body_h": 66.0, "clearance": 48.0, "wheelbase": 150.0,
			"wheel_r": 44.0, "mass": 190.0, "engine": 8.0, "grip": 1.5, "susp": 0.85,
			"fuel": 7.0, "dual": 1.0, "wing": 1.0, "hue_body": 0.34,
		},
	},
	{
		"name": "Speedster",
		"t": {
			"body_len": 202.0, "body_h": 28.0, "clearance": 10.0, "wheelbase": 176.0,
			"wheel_r": 20.0, "mass": 88.0, "engine": 9.5, "grip": 1.2, "susp": 0.15,
			"fuel": 6.0, "wing": 1.0, "hue_body": 0.0, "hue_rim": 0.0,
		},
	},
	{
		"name": "Longboi",
		"t": {
			"body_len": 240.0, "body_h": 36.0, "clearance": 14.0, "wheelbase": 232.0,
			"wheel_r": 22.0, "mass": 132.0, "engine": 6.0, "grip": 1.1, "susp": 0.3,
			"fuel": 5.5, "hue_body": 0.13,
		},
	},
	{
		"name": "Lowrider",
		"t": {
			"body_len": 180.0, "body_h": 46.0, "clearance": 6.0, "wheelbase": 150.0,
			"wheel_r": 30.0, "mass": 165.0, "engine": 6.0, "grip": 1.35, "susp": 0.05,
			"fuel": 6.0, "hue_body": 0.83, "hue_rim": 0.13,
		},
	},
	{
		"name": "Tiny",
		"t": {
			"body_len": 92.0, "body_h": 30.0, "clearance": 12.0, "wheelbase": 68.0,
			"wheel_r": 18.0, "mass": 62.0, "engine": 7.0, "grip": 1.1, "susp": 0.4,
			"fuel": 4.0, "hue_body": 0.55,
		},
	},
]


static func defaults() -> Dictionary:
	return KEYS.duplicate()


static func sanitize(raw: Dictionary) -> Dictionary:
	var out := defaults()
	for k in out.keys():
		if raw.has(k):
			var v: float = float(raw[k])
			if is_nan(v) or is_inf(v):
				continue
			out[k] = v
	out["body_len"] = clampf(out["body_len"], 90.0, 240.0)
	out["body_h"] = clampf(out["body_h"], 26.0, 90.0)
	out["clearance"] = clampf(out["clearance"], 6.0, 60.0)
	out["wheel_r"] = clampf(out["wheel_r"], 12.0, 48.0)
	out["wheelbase"] = clampf(out["wheelbase"], 50.0, 232.0)
	out["wheelbase"] = minf(out["wheelbase"], out["body_len"] * 1.08)
	out["mass"] = clampf(out["mass"], 55.0, 260.0)
	out["engine"] = clampf(out["engine"], 1.0, 10.0)
	out["grip"] = clampf(out["grip"], 0.5, 2.0)
	out["susp"] = clampf(out["susp"], 0.0, 1.0)
	out["fuel"] = clampf(out["fuel"], 1.0, 10.0)
	out["dual"] = 1.0 if out["dual"] > 0.5 else 0.0
	out["wing"] = 1.0 if out["wing"] > 0.5 else 0.0
	for h in ["hue_body", "hue_rim", "hue_accent"]:
		out[h] = fposmod(out[h], 1.0)
	return out


static func apply_preset(base: Dictionary, preset: Dictionary) -> Dictionary:
	var out := base.duplicate()
	var t: Dictionary = preset["t"]
	for k in t.keys():
		out[k] = t[k]
	return sanitize(out)


static func randomize_tuning(rng: RandomNumberGenerator) -> Dictionary:
	var out := defaults()
	out["body_len"] = rng.randf_range(95.0, 235.0)
	out["body_h"] = rng.randf_range(28.0, 80.0)
	out["clearance"] = rng.randf_range(8.0, 52.0)
	out["wheel_r"] = rng.randf_range(14.0, 46.0)
	out["wheelbase"] = minf(rng.randf_range(60.0, 220.0), out["body_len"] * 1.05)
	out["mass"] = rng.randf_range(60.0, 240.0)
	out["engine"] = rng.randf_range(2.0, 10.0)
	out["grip"] = rng.randf_range(0.7, 1.9)
	out["susp"] = rng.randf_range(0.0, 1.0)
	out["fuel"] = rng.randf_range(3.0, 9.0)
	out["dual"] = 1.0 if rng.randf() < 0.35 else 0.0
	out["wing"] = 1.0 if rng.randf() < 0.5 else 0.0
	out["hue_body"] = rng.randf()
	out["hue_rim"] = rng.randf()
	out["hue_accent"] = rng.randf()
	return out


# Rough numbers for the garage read-out. They mirror the physics constants in
# car.gd, so the player can compare builds without driving them.
static func stats(t: Dictionary) -> Dictionary:
	var engine: float = t["engine"]
	var mass: float = t["mass"]
	var wheel_r: float = t["wheel_r"]
	var top_speed: float = (300.0 + engine * 46.0) * clampf(140.0 / (mass * 0.55 + 50.0), 0.72, 1.4)
	var omega: float = top_speed / maxf(wheel_r, 1.0)
	var climb: float = engine * 10.0 / (mass * 0.02 + 1.0) * (1.0 + float(t["dual"]) * 0.18) * float(t["grip"])
	var fuel_time: float = (120.0 + float(t["fuel"]) * 30.0) / 9.0
	return {
		"top_speed": top_speed,
		"omega": omega,
		"climb": climb,
		"weight": mass,
		"grip": t["grip"] * (1.0 + t["dual"] * 0.25),
		"fuel_time": fuel_time,
	}
