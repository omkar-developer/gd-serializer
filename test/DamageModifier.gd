class_name DamageModifier
extends Modifier

var damage_type: String = "physical"

func get_serialize_properties() -> Array:
	return ["amount", "damage_type"]

func to_dict() -> Dictionary:
	return {"amount": amount, "damage_type": damage_type}

func from_dict(data: Dictionary) -> void:
	amount = data.get("amount", 0.0)
	damage_type = data.get("damage_type", "physical")