class_name PlayerData
extends Resource

var health: int = 100
var mana: int = 50
var position: Vector2 = Vector2.ZERO
var inventory: Array = []
var modifiers: Array = []
var _parent_node: Node = null
var _temp_cache: Dictionary = {}

const SERIALIZE_EXCLUDE = ["_parent_node", "_temp_cache"]

const SERIALIZE_META = {
	"health": {"default": 100, "type": TYPE_INT},
	"mana": {"default": 50, "type": TYPE_INT},
	"inventory": {"default": []},
	"modifiers": {"default": []}
}