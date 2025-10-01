# GDSerializer

A flexible serialization system for Godot 4 that supports JSON and binary formats with automatic type resolution.

## Features

- ✅ **Works with any Object type** - RefCounted, Resources, Nodes, custom classes
- ✅ **Multiple formats** - JSON (human-readable) or Binary (compact)
- ✅ **Built-in type support** - Vector2/3/4, Transform2D/3D, Color, Rect2, Quaternion, etc.
- ✅ **Compression** - Optional GZIP compression for binary format
- ✅ **Fine-grained control** - Choose what properties to serialize
- ✅ **Custom serialization** - Override with `to_dict()` and `from_dict()` methods
- ✅ **Deep cloning** - Create independent copies of complex objects
- ✅ **Resource handling** - Smart handling of external and sub-resources

## Why GDSerializer?

Godot's built-in `ResourceSaver` has limitations:
- Only works with Resources (not RefCounted or regular Objects)
- Saves in `.tres`/`.res` format that's easily editable by players
- Can accidentally save references to scene files
- No built-in compression
- Harder to version control your save format

GDSerializer gives you full control over what gets saved and how.

## Installation

1. Copy the `gdserializer` folder to your project:
   ```
   res://addons/gdserializer/
     ├── gd_serializer.gd
     └── instance_factory.gd
   ```

2. That's it! Start using it in your scripts.

## Quick Start

### Basic Serialization

```gdscript
# Define your class
class_name PlayerData
extends RefCounted

var health: int = 100
var position: Vector2 = Vector2.ZERO
var inventory: Array = []

# Serialize to JSON
var player = PlayerData.new()
player.health = 75
player.position = Vector2(100, 200)

var json = GDSerializer.to_json(player, {"pretty": true})
print(json)

# Save to file
var file = FileAccess.open("user://save.json", FileAccess.WRITE)
file.store_string(json)
file.close()

# Load from file
file = FileAccess.open("user://save.json", FileAccess.READ)
var loaded_json = file.get_as_text()
file.close()

var restored_player = GDSerializer.from_json(loaded_json)
print(restored_player.health)  # 75
```

### Binary Serialization with Compression

```gdscript
# Save as compressed binary
var bytes = GDSerializer.to_binary(player, {"compress": true})
var file = FileAccess.open("user://save.dat", FileAccess.WRITE)
file.store_buffer(bytes)
file.close()

# Load binary
file = FileAccess.open("user://save.dat", FileAccess.READ)
var loaded_bytes = file.get_buffer(file.get_length())
file.close()

var restored_player = GDSerializer.from_binary(loaded_bytes)
```

## Controlling What Gets Serialized

### Method 1: SERIALIZE_PROPERTIES Constant

Explicitly list properties to serialize:

```gdscript
class_name PlayerData
extends RefCounted

const SERIALIZE_PROPERTIES = ["health", "mana", "position", "inventory"]

var health: int = 100
var mana: int = 50
var position: Vector2
var inventory: Array
var _temp_cache: Dictionary  # Won't be serialized
```

**Note:** Constants can't be overridden in derived classes. For inheritance support, use Method 4 below.

### Method 2: SERIALIZE_EXCLUDE Constant

Exclude specific properties:

```gdscript
class_name PlayerData
extends RefCounted

const SERIALIZE_EXCLUDE = ["_temp_cache", "_parent_node"]

var health: int = 100
var _temp_cache: Dictionary  # Excluded
var _parent_node: Node  # Excluded
```

### Method 3: SERIALIZE_META Dictionary

Advanced control with custom getters/setters:

```gdscript
class_name PlayerData
extends RefCounted

const SERIALIZE_META = {
	"health": {
		"serialize": true,
		"type": TYPE_INT,
		"default": 100
	},
	"position": {
		"get": func(obj): return obj.global_position,
		"set": func(obj, val): obj.global_position = val
	},
	"special_resource": {
		"allow_resource_ref": true  # Allow resource path references
	}
}
```

### Method 4: Getter Methods (For Inheritance)

Override methods to support inheritance:

```gdscript
class_name BaseCharacter
extends RefCounted

var health: int = 100
var mana: int = 50

func get_serialize_properties() -> Array:
	return ["health", "mana"]

# Derived class can override
class_name Player
extends BaseCharacter

var experience: int = 0
var level: int = 1

func get_serialize_properties() -> Array:
	# Add parent properties + new ones
	var props = super.get_serialize_properties()
	props.append_array(["experience", "level"])
	return props
```

**Available getter methods:**
- `get_serialize_properties() -> Array` - Return properties to serialize
- `get_serialize_exclude() -> Array` - Return properties to exclude
- `get_serialize_meta() -> Dictionary` - Return metadata dictionary

**Priority order:** getter methods > constants > all script properties

## Custom Serialization

Override serialization for complete control:

```gdscript
class_name CustomData
extends RefCounted

var complex_data: Dictionary

func to_dict() -> Dictionary:
	return {
		"version": 1,
		"data": complex_data
	}

func from_dict(data: Dictionary) -> void:
	if data.get("version") == 1:
		complex_data = data.get("data", {})
```

## Advanced Usage

### Deep Cloning

```gdscript
var original = PlayerData.new()
var clone = GDSerializer.deep_clone(original)
# clone is completely independent
```

### Copy with Modifications

```gdscript
var player = PlayerData.new()
player.health = 100

var modified = GDSerializer.copy_with(player, {
	"health": 50,
	"position": Vector2(100, 200)
})
# Original unchanged, modified has new values
```

### Custom Factory Functions

```gdscript
# Register custom instantiation logic
GDSerializer.register_factory("MyClass", func():
	var obj = MyClass.new()
	obj.initialize_with_defaults()
	return obj
)
```

## Serialization Options

### JSON Options

```gdscript
var options = {
	"pretty": true,                    # Pretty print with indentation
	"serialize_private": false,        # Include properties starting with '_'
	"save_external_resources": true,   # Save resources as path references
	"save_subresources": false         # Serialize sub-resources inline
}

var json = GDSerializer.to_json(obj, options)
```

### Binary Options

```gdscript
var options = {
	"compress": true  # Enable GZIP compression
}

var bytes = GDSerializer.to_binary(obj, options)
```

## Supported Types

### Automatically Handled Built-in Types
- Primitives: `int`, `float`, `bool`, `String`
- Math: `Vector2/3/4`, `Vector2i/3i/4i`, `Rect2/2i`, `Transform2D/3D`, `Basis`, `Quaternion`, `Plane`, `AABB`, `Projection`
- Containers: `Array`, `Dictionary`
- Packed Arrays: `PackedByteArray`, `PackedInt32Array`, `PackedFloat32Array`, `PackedStringArray`, `PackedVector2Array`, etc.
- Special: `Color`, `StringName`, `NodePath`
- **Note:** `RID` cannot be serialized (session-only handles)

### Custom Classes
- Resources (with `class_name`)
- RefCounted (with `class_name`)
- Any Object with a script

## Best Practices

1. **Always use `class_name`** for classes you want to serialize
2. **Use SERIALIZE_PROPERTIES** to be explicit about what gets saved
3. **Test your save/load** with edge cases and empty values
4. **Use binary + compression** for production save files
5. **Use JSON** for debugging and development
6. **Version your save format** (add version field in your classes)
7. **Handle missing properties** gracefully with defaults

## Example: Complete Save System

```gdscript
class_name SaveManager
extends Node

const SAVE_PATH = "user://savegame.dat"

func save_game(player: PlayerData) -> void:
	var save_data = {
		"version": 1,
		"player": player,
		"timestamp": Time.get_unix_time_from_system()
	}
	
	var bytes = GDSerializer.to_binary(save_data, {"compress": true})
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_buffer(bytes)
		file.close()
		print("Game saved!")

func load_game() -> PlayerData:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return null
	
	var bytes = file.get_buffer(file.get_length())
	file.close()
	
	var save_data = GDSerializer.from_binary(bytes)
	if save_data and save_data.get("version") == 1:
		return save_data.get("player")
	
	return null
```

## Troubleshooting

**Q: My custom class isn't deserializing**  
A: Make sure it has a `class_name` declaration at the top of the script.

**Q: Getting "Failed to create instance" error**  
A: Register a custom factory with `GDSerializer.register_factory()` or ensure the class is globally available.

**Q: Resource references aren't working**  
A: Use `SERIALIZE_META` with `"allow_resource_ref": true` for that property.

**Q: Sub-resources (Material, AnimationLibrary) not saving**  
A: Add `"save_subresources": true` to options, or handle them with custom getters/setters.

**Q: Properties not appearing in serialized output**  
A: Check if they're in `SERIALIZE_EXCLUDE` or marked with `"serialize": false` in `SERIALIZE_META`.

## Performance Tips

- Use binary format for large saves (faster than JSON)
- Enable compression for smaller file sizes
- Cache property lists - GDSerializer does this automatically
- Use `SERIALIZE_PROPERTIES` instead of scanning all properties

## License

MIT License

Copyright (c) 2025

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Contributing

Issues and improvements welcome! This is a community tool.

---

**Made for Godot 4** | Version 1.0