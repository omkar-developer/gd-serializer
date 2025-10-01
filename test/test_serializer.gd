# Attach this to a Node2D in your scene
extends Node2D

func _ready() -> void:
	print("=== SerializerGD Test Suite ===\n")
	
	test_builtin_types_serialization()
	test_basic_serialization()
	test_derived_classes()
	test_nested_objects()
	test_binary_serialization()
	test_copy_with()
	test_exclude_properties()
	test_packed_arrays()
	
	print("\n=== All Tests Complete ===")

func test_packed_arrays() -> void:
	print("--- Test 7: Packed Arrays ---")
	
	var sample = {
		"bytes": PackedByteArray([1, 2, 3, 255]),
		"ints": PackedInt32Array([10, 20, 30]),
		"int64s": PackedInt64Array([10000000000, -5000000000]),
		"floats": PackedFloat32Array([1.1, 2.2, 3.3]),
		"float64s": PackedFloat64Array([0.0001, -1234.5678]),
		"strings": PackedStringArray(["hello", "world"]),
		"vec2s": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)]),
		"vec3s": PackedVector3Array([Vector3(1, 2, 3), Vector3(4, 5, 6)]),
		"colors": PackedColorArray([Color.RED, Color(0.1, 0.2, 0.3, 0.4)])
	}
	
	# Serialize to binary
	var bytes = GDSerializer.to_binary(sample, {"compress": true})
	print("Binary size: %d bytes" % bytes.size())

	# Deserialize from binary
	var restored_bin = GDSerializer.from_binary(bytes)

	# Check all values again
	assert(restored_bin.bytes == sample.bytes, "Binary: PackedByteArray mismatch!")
	assert(restored_bin.ints == sample.ints, "Binary: PackedInt32Array mismatch!")
	assert(restored_bin.int64s == sample.int64s, "Binary: PackedInt64Array mismatch!")
	assert(restored_bin.floats == sample.floats, "Binary: PackedFloat32Array mismatch!")
	assert(restored_bin.float64s == sample.float64s, "Binary: PackedFloat64Array mismatch!")
	assert(restored_bin.strings == sample.strings, "Binary: PackedStringArray mismatch!")
	assert(restored_bin.vec2s == sample.vec2s, "Binary: PackedVector2Array mismatch!")
	assert(restored_bin.vec3s == sample.vec3s, "Binary: PackedVector3Array mismatch!")
	assert(restored_bin.colors == sample.colors, "Binary: PackedColorArray mismatch!")

	print("✓ Binary round-trip PASSED\n")

	
func test_builtin_types_serialization() -> void:
	print("--- Test 0: Built-in Types Serialization ---")
	
	var sample = {
		"v2": Vector2(1.5, -2.5),
		"v3": Vector3(3, 4, 5),
		"v4": Vector4(1, 2, 3, 4),
		"rect2": Rect2(Vector2(10, 20), Vector2(30, 40)),
		"rect2i": Rect2i(Vector2i(5, 6), Vector2i(7, 8)),
		"t2d": Transform2D(0.5, Vector2(2, 3)),
		"basis": Basis(Vector3(1,0,0), Vector3(0,1,0), Vector3(0,0,1)),
		"t3d": Transform3D(Basis(), Vector3(9, 10, 11)),
		"quat": Quaternion(0, 0.707, 0, 0.707),
		"aabb": AABB(Vector3(1, 2, 3), Vector3(4, 5, 6)),
		"plane": Plane(Vector3(0, 1, 0), -5),
		"color": Color(0.2, 0.4, 0.6, 0.8)
	}
	
	# Serialize to JSON
	var json = GDSerializer.to_json(sample, {"pretty": true})
	print("Serialized JSON:")
	print(json)
	
	# Deserialize back
	var restored = GDSerializer.from_json(json)
	
	print("\nRestored values:")
	assert(restored.v2 == sample.v2, "Vector2 mismatch!")
	print("  v2: %s" % str(restored.v2))
	assert(restored.v3 == sample.v3, "Vector3 mismatch!")
	print("  v3: %s" % str(restored.v3))
	assert(restored.v4 == sample.v4, "Vector4 mismatch!")
	print("  v4: %s" % str(restored.v4))
	assert(restored.rect2 == sample.rect2, "Rect2 mismatch!")
	print("  rect2: %s" % str(restored.rect2))
	assert(restored.rect2i == sample.rect2i, "Rect2i mismatch!")
	print("  rect2i: %s" % str(restored.rect2i))
	assert(restored.t2d.is_equal_approx(sample.t2d), "Transform2D mismatch!")
	print("  t2d: %s" % str(restored.t2d))
	assert(restored.basis.is_equal_approx(sample.basis), "Basis mismatch!")
	print("  basis: %s" % str(restored.basis))
	assert(restored.t3d.is_equal_approx(sample.t3d), "Transform3D mismatch!")
	print("  t3d: %s" % str(restored.t3d))
	assert(restored.quat.is_equal_approx(sample.quat), "Quat mismatch!")
	print("  quat: %s" % str(restored.quat))
	assert(restored.aabb == sample.aabb, "AABB mismatch!")
	print("  aabb: %s" % str(restored.aabb))
	assert(restored.plane == sample.plane, "Plane mismatch!")
	print("  plane: %s" % str(restored.plane))
	assert(restored.color == sample.color, "Color mismatch!")
	print("  color: %s" % str(restored.color))
	
	print("✓ PASSED\n")


func test_basic_serialization() -> void:
	print("--- Test 1: Basic Serialization ---")
	
	var player = PlayerData.new()
	player.health = 75
	player.mana = 30
	player.position = Vector2(100, 200)
	
	var json = GDSerializer.to_json(player, {"pretty": true})
	print("Serialized JSON:")
	print(json)
	
	var restored: PlayerData = GDSerializer.from_json(json)
	print("\nRestored values:")
	print("  Health: %d (expected: 75)" % restored.health)
	print("  Mana: %d (expected: 30)" % restored.mana)
	print("  Position: %s (expected: (100, 200))" % str(restored.position))
	
	assert(restored.health == 75, "Health mismatch!")
	assert(restored.mana == 30, "Mana mismatch!")
	assert(restored.position == Vector2(100, 200), "Position mismatch!")
	print("✓ PASSED\n")

func test_derived_classes() -> void:
	print("--- Test 2: Array of Derived Classes ---")
	
	var player = PlayerData.new()
	
	var dmg_mod = DamageModifier.new()
	dmg_mod.amount = 15.0
	dmg_mod.damage_type = "fire"
	
	var speed_mod = SpeedModifier.new()
	speed_mod.amount = 2.5
	speed_mod.duration = 10.0
	
	player.modifiers = [dmg_mod, speed_mod]
	
	var json = GDSerializer.to_json(player)
	print("Serialized with modifiers:")
	print(json)
	
	var restored: PlayerData = GDSerializer.from_json(json)
	print("\nRestored modifiers:")
	print("  Count: %d (expected: 2)" % restored.modifiers.size())
	
	if restored.modifiers.size() == 2:
		var restored_dmg = restored.modifiers[0]
		var restored_speed = restored.modifiers[1]
		
		print("  Modifier 1: Type=%s, amount=%.1f, damage_type=%s" % [
			restored_dmg.get_class(), 
			restored_dmg.amount,
			restored_dmg.damage_type
		])
		print("  Modifier 2: Type=%s, amount=%.1f, duration=%.1f" % [
			restored_speed.get_class(),
			restored_speed.amount,
			restored_speed.duration
		])
		
		assert(restored_dmg is DamageModifier, "Wrong type for damage modifier!")
		assert(restored_dmg.amount == 15.0, "Damage modifier amount mismatch!")
		assert(restored_dmg.damage_type == "fire", "Damage type mismatch!")
		assert(restored_speed is SpeedModifier, "Wrong type for speed modifier!")
		assert(restored_speed.amount == 2.5, "Speed modifier amount mismatch!")
		assert(restored_speed.duration == 10.0, "Duration mismatch!")
	
	print("✓ PASSED\n")

func test_nested_objects() -> void:
	print("--- Test 3: Nested Objects (Inventory) ---")
	
	var player = PlayerData.new()
	
	var sword = Item.new()
	sword.name = "Sword"
	sword.value = 100
	sword.count = 1
	
	var potion = Item.new()
	potion.name = "Health Potion"
	potion.value = 25
	potion.count = 5
	
	player.inventory = [sword, potion]
	
	var json = GDSerializer.to_json(player, {"pretty": true})
	print("Serialized inventory:")
	print(json)
	
	var restored: PlayerData = GDSerializer.from_json(json)
	print("\nRestored inventory:")
	print("  Items: %d (expected: 2)" % restored.inventory.size())
	
	if restored.inventory.size() == 2:
		var restored_sword = restored.inventory[0]
		var restored_potion = restored.inventory[1]
		
		print("  Item 1: %s x%d ($%d)" % [restored_sword.name, restored_sword.count, restored_sword.value])
		print("  Item 2: %s x%d ($%d)" % [restored_potion.name, restored_potion.count, restored_potion.value])
		
		assert(restored_sword.name == "Sword", "Sword name mismatch!")
		assert(restored_potion.count == 5, "Potion count mismatch!")
	
	print("✓ PASSED\n")

func test_binary_serialization() -> void:
	print("--- Test 4: Binary Serialization ---")
	
	var player = PlayerData.new()
	player.health = 85
	player.position = Vector2(50, 75)
	
	var bytes = GDSerializer.to_binary(player, {"compress": true})
	print("Binary size: %d bytes (compressed)" % bytes.size())
	
	var restored: PlayerData = GDSerializer.from_binary(bytes)
	print("Restored from binary:")
	print("  Health: %d (expected: 85)" % restored.health)
	print("  Position: %s (expected: (50, 75))" % str(restored.position))
	
	assert(restored.health == 85, "Health mismatch from binary!")
	assert(restored.position == Vector2(50, 75), "Position mismatch from binary!")
	print("✓ PASSED\n")

func test_copy_with() -> void:
	print("--- Test 5: copy_with() ---")
	
	var player = PlayerData.new()
	player.health = 100
	player.mana = 50
	player.position = Vector2(10, 20)
	
	var modified = GDSerializer.copy_with(player, {
		"health": 50,
		"position": Vector2(100, 200)
	})
	
	print("Original: health=%d, mana=%d, pos=%s" % [player.health, player.mana, str(player.position)])
	print("Modified: health=%d, mana=%d, pos=%s" % [modified.health, modified.mana, str(modified.position)])
	
	assert(modified.health == 50, "Modified health mismatch!")
	assert(modified.mana == 50, "Modified mana should stay same!")
	assert(modified.position == Vector2(100, 200), "Modified position mismatch!")
	assert(player.health == 100, "Original should not change!")
	print("✓ PASSED\n")

func test_exclude_properties() -> void:
	print("--- Test 6: Exclude Properties ---")
	
	var player = PlayerData.new()
	player.health = 100
	player._parent_node = self
	player._temp_cache = {"test": "data"}
	
	var json = GDSerializer.to_json(player)
	print("Serialized (should not contain _parent_node or _temp_cache):")
	print(json)
	
	assert(not "_parent_node" in json, "Should not serialize _parent_node!")
	assert(not "_temp_cache" in json, "Should not serialize _temp_cache!")
	print("✓ PASSED\n")
