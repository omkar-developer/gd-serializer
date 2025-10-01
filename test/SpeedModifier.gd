class_name SpeedModifier
extends Modifier

var duration: float = 5.0

func get_serialize_properties() -> Array:
	return ["amount", "duration"]

func to_dict() -> Dictionary:
	return {"amount": amount, "duration": duration}

func from_dict(data: Dictionary) -> void:
	amount = data.get("amount", 0.0)
	duration = data.get("duration", 5.0)
