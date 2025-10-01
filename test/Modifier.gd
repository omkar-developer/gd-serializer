class_name Modifier
extends Resource

var amount: float = 0.0

func get_serialize_properties() -> Array:
	return ["amount"]

func to_dict() -> Dictionary:
	return {"amount": amount}

func from_dict(data: Dictionary) -> void:
	amount = data.get("amount", 0.0)
