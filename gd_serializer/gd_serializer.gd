class_name GDSerializer
extends RefCounted

## Static serialization system for Godot 4.
##
## GDSerializer provides JSON and binary serialization for any Godot object type
## including RefCounted, Resources, and custom classes. It automatically handles
## built-in types (Vector2, Transform3D, etc.) and provides control over what
## properties get serialized through constants and metadata.
##
## Basic usage:
## [codeblock]
## # Serialize to JSON
## var json = GDSerializer.to_json(my_object, {"pretty": true})
## 
## # Deserialize from JSON
## var restored = GDSerializer.from_json(json)
## 
## # Binary serialization with compression
## var bytes = GDSerializer.to_binary(my_object, {"compress": true})
## var restored = GDSerializer.from_binary(bytes)
## [/codeblock]

static var _factory: InstanceFactory = InstanceFactory.new()
static var _property_cache: Dictionary = {}

const TYPE_NAMES := {
	TYPE_PACKED_BYTE_ARRAY: "PackedByteArray",
	TYPE_PACKED_INT32_ARRAY: "PackedInt32Array",
	TYPE_PACKED_INT64_ARRAY: "PackedInt64Array",
	TYPE_PACKED_FLOAT32_ARRAY: "PackedFloat32Array",
	TYPE_PACKED_FLOAT64_ARRAY: "PackedFloat64Array",
	TYPE_PACKED_STRING_ARRAY: "PackedStringArray",
	TYPE_PACKED_VECTOR2_ARRAY: "PackedVector2Array",
	TYPE_PACKED_VECTOR3_ARRAY: "PackedVector3Array",
	TYPE_PACKED_COLOR_ARRAY: "PackedColorArray"
}

#region Public API

## Serializes an object to JSON string.
##
## Returns a JSON string representation of the object. All properties marked
## for serialization will be included.
## [br][br]
## Options:
## [codeblock]
## {
##     "pretty": false,              # Enable pretty printing with indentation
##     "serialize_private": false,   # Include properties starting with '_'
##     "save_external_resources": true,  # Save resources by path reference
##     "save_subresources": false    # Serialize sub-resources (::) inline
## }
## [/codeblock]
static func to_json(obj, options: Dictionary = {}) -> String:
	var pretty = options.get("pretty", false)
	var data = _serialize(obj, options)
	return JSON.stringify(data, "\t" if pretty else "")

## Deserializes an object from JSON string.
##
## Parses the JSON string and reconstructs the object with all its properties.
## Returns [code]null[/code] if parsing fails.
static func from_json(json_string: String):
	var json = JSON.new()
	var error = json.parse(json_string)
	if error != OK:
		push_error("Serializer: JSON parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return null
	return _deserialize(json.data, {})

## Serializes an object to binary format.
##
## Creates a binary representation that's more compact than JSON. Supports
## optional GZIP compression for even smaller file sizes.
## [br][br]
## Options:
## [codeblock]
## {
##     "compress": false  # Enable GZIP compression
## }
## [/codeblock]
static func to_binary(obj, options: Dictionary = {}) -> PackedByteArray:
	var compress = options.get("compress", false)
	var data = _serialize(obj, options)
	var bytes = var_to_bytes(data)
	if compress:
		bytes = bytes.compress(FileAccess.COMPRESSION_GZIP)
	return bytes

## Deserializes an object from binary format.
##
## Automatically detects and handles GZIP compression. Returns [code]null[/code]
## if deserialization fails.
static func from_binary(bytes: PackedByteArray):
	# Try decompress first, fallback to raw if it fails
	var decompressed = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if decompressed.size() > 0:
		bytes = decompressed
	var data = bytes_to_var(bytes)
	if data == null:
		push_error("Serializer: Failed to deserialize binary data")
		return null
	return _deserialize(data, {})

## Creates a copy of an object with overridden properties.
##
## Useful for creating modified versions without affecting the original.
## [codeblock]
## var player = PlayerData.new()
## player.health = 100
## var modified = GDSerializer.copy_with(player, {"health": 50})
## # modified has health=50, original unchanged
## [/codeblock]
static func copy_with(obj, overrides: Dictionary):
	var data = _serialize(obj, {})
	if typeof(data) == TYPE_DICTIONARY:
		for key in overrides:
			data[key] = overrides[key]
	return _deserialize(data, {})

## Creates a deep clone of an object.
##
## All nested objects and arrays are also cloned, creating a completely
## independent copy.
static func deep_clone(obj):
	return _deserialize(_serialize(obj, {}), {})

## Registers a custom factory function for creating instances.
##
## Use this when you need custom instantiation logic for a class.
## [codeblock]
## GDSerializer.register_factory("MyClass", func(): return MyClass.new())
## [/codeblock]
static func register_factory(type_name: String, factory_func: Callable) -> void:
	_factory.register(type_name, factory_func)

## Returns the internal InstanceFactory for advanced usage.
static func get_factory() -> InstanceFactory:
	return _factory

## Clears the internal property cache.
##
## Call this if you're dynamically loading scripts and want to ensure
## fresh property lists are retrieved.
static func clear_property_cache() -> void:
	_property_cache.clear()

#endregion

#region Serialization

static func _serialize(obj, options: Dictionary = {}):
	var serialize_private = options.get("serialize_private", false)
	var save_external_resources = options.get("save_external_resources", true)
	var save_subresources = options.get("save_subresources", false)
	
	if obj == null:
		return null
	
	var type = typeof(obj)
	
	# Handle built-in types with structured format
	match type:
		TYPE_VECTOR2:
			return {"__type__": "Vector2", "x": obj.x, "y": obj.y}
		TYPE_VECTOR2I:
			return {"__type__": "Vector2i", "x": obj.x, "y": obj.y}
		TYPE_VECTOR3:
			return {"__type__": "Vector3", "x": obj.x, "y": obj.y, "z": obj.z}
		TYPE_VECTOR3I:
			return {"__type__": "Vector3i", "x": obj.x, "y": obj.y, "z": obj.z}
		TYPE_VECTOR4:
			return {"__type__": "Vector4", "x": obj.x, "y": obj.y, "z": obj.z, "w": obj.w}
		TYPE_VECTOR4I:
			return {"__type__": "Vector4i", "x": obj.x, "y": obj.y, "z": obj.z, "w": obj.w}
		TYPE_RECT2:
			return {"__type__": "Rect2", "x": obj.position.x, "y": obj.position.y, "w": obj.size.x, "h": obj.size.y}
		TYPE_RECT2I:
			return {"__type__": "Rect2i", "x": obj.position.x, "y": obj.position.y, "w": obj.size.x, "h": obj.size.y}
		TYPE_TRANSFORM2D:
			return {"__type__": "Transform2D", "x": _serialize(obj.x, options), "y": _serialize(obj.y, options), "origin": _serialize(obj.origin, options)}
		TYPE_TRANSFORM3D:
			return {"__type__": "Transform3D", "basis": _serialize(obj.basis, options), "origin": _serialize(obj.origin, options)}
		TYPE_BASIS:
			return {"__type__": "Basis", "x": _serialize(obj.x, options), "y": _serialize(obj.y, options), "z": _serialize(obj.z, options)}
		TYPE_QUATERNION:
			return {"__type__": "Quaternion", "x": obj.x, "y": obj.y, "z": obj.z, "w": obj.w}
		TYPE_PLANE:
			return {"__type__": "Plane", "x": obj.normal.x, "y": obj.normal.y, "z": obj.normal.z, "d": obj.d}
		TYPE_AABB:
			return {"__type__": "AABB", "position": _serialize(obj.position, options), "size": _serialize(obj.size, options)}
		TYPE_PROJECTION:
			return {"__type__": "Projection", "x": _serialize(obj.x, options), "y": _serialize(obj.y, options), "z": _serialize(obj.z, options), "w": _serialize(obj.w, options)}
		TYPE_COLOR:
			return {"__type__": "Color", "r": obj.r, "g": obj.g, "b": obj.b, "a": obj.a}
		TYPE_STRING_NAME:
			return {"__type__": "StringName", "value": String(obj)}
		TYPE_NODE_PATH:
			return {"__type__": "NodePath", "value": String(obj)}
		TYPE_RID:
			# RIDs can't be serialized - return null with warning
			push_warning("GDSerializer: RIDs cannot be serialized (session-only handles). Storing as null.")
			return null
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY:
			var arr = []
			for item in obj:
				arr.append(_serialize(item, options))
			return {
				"__type__": TYPE_NAMES[typeof(obj)],
				"values": arr
			}
	
	# Handle arrays
	if type == TYPE_ARRAY:
		var arr = []
		for item in obj:
			arr.append(_serialize(item, options))
		return arr
	
	# Handle dictionaries
	if type == TYPE_DICTIONARY:
		var dict = {}
		for key in obj:
			# Preserve key type information
			var key_str = str(key)
			var key_type = typeof(key)
			if key_type != TYPE_STRING:
				key_str = "__key_%s_%s__" % [key_type, key_str]
			dict[key_str] = _serialize(obj[key], options)
		return dict
	
	# Handle resources
	if obj is Resource:
		var path = obj.resource_path
		
		# Sub-resources (contain "::") - only save if explicitly enabled
		if path != "" and "::" in path:
			if save_subresources:
				# Serialize the sub-resource content
				pass  # Fall through to object serialization
			else:
				return {"__subresource_path__": path}
		
		# External resources - save as path if enabled
		elif save_external_resources and path != "" and ResourceLoader.exists(path):
			return {"__resource_path__": path}
		
		# Otherwise serialize the resource object itself
	
	# Handle primitives and built-in types
	if _is_primitive(type):
		return obj
	
	# Handle objects with serialization
	if obj is Object:
		return _serialize_object(obj, serialize_private, options)
	
	return obj

static func _serialize_object(obj: Object, serialize_private: bool, options: Dictionary) -> Dictionary:
	var data = {}
	
	# Store type information
	var type_name = _get_type_name(obj)
	if type_name != "":
		data["__class__"] = type_name
	
	# Check for custom serialization
	if obj.has_method("to_dict"):
		var custom_data = obj.to_dict()
		if typeof(custom_data) == TYPE_DICTIONARY:
			data.merge(custom_data, true)
			return data
	
	# Get properties to serialize (cached)
	var properties = _get_serialize_properties_cached(obj)
	var exclude_list = _get_serialize_exclude(obj)
	var meta = _get_serialize_meta(obj)
	
	for prop in properties:
		# Priority 1: Check exclude list (highest priority)
		if prop in exclude_list:
			continue
		
		# Priority 2: Check serialize flag in meta
		var prop_meta = meta.get(prop, {})
		if prop_meta.get("serialize", true) == false:
			continue
		
		# Skip private properties unless enabled
		if not serialize_private and prop.begins_with("_"):
			continue
		
		var value = null
		var has_value = false
		
		# Use custom getter if available
		if prop_meta.has("get"):
			value = prop_meta["get"].call(obj)
			has_value = true
		else:
			# Check if property exists using property list
			for p in obj.get_property_list():
				if p.name == prop:
					value = obj.get(prop)
					has_value = true
					break
		
		# If no value found, try default from meta
		if not has_value:
			if prop_meta.has("default"):
				value = prop_meta["default"]
			else:
				continue
		
		# Skip Resources with paths (external/sub-resources) unless explicitly allowed
		if value is Resource and value.resource_path != "":
			if not prop_meta.get("allow_resource_ref", false):
				# Check if sub-resource and if we're saving them
				if "::" in value.resource_path and not options.get("save_subresources", false):
					continue
		
		data[prop] = _serialize(value, options)
	
	return data

static func _get_serialize_properties_cached(obj: Object) -> Array:
	var type_name = _get_type_name(obj)
	
	# Check cache first
	if _property_cache.has(type_name):
		return _property_cache[type_name]
	
	var props = _get_serialize_properties(obj)
	_property_cache[type_name] = props
	return props

static func _get_serialize_properties(obj: Object) -> Array:
	# Priority 1: Check for get_serialize_properties() method (allows inheritance)
	if obj.has_method("get_serialize_properties"):
		return obj.get_serialize_properties()
	
	# Priority 2: Check for SERIALIZE_PROPERTIES constant
	if "SERIALIZE_PROPERTIES" in obj:
		return obj.SERIALIZE_PROPERTIES
	
	# Priority 3: Fallback to all script properties
	var props = []
	for prop in obj.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			props.append(prop.name)
	return props

static func _get_serialize_exclude(obj: Object) -> Array:
	# Priority 1: Check for get_serialize_exclude() method (allows inheritance)
	if obj.has_method("get_serialize_exclude"):
		return obj.get_serialize_exclude()
	
	# Priority 2: Check for SERIALIZE_EXCLUDE constant
	if "SERIALIZE_EXCLUDE" in obj:
		return obj.SERIALIZE_EXCLUDE
	return []

static func _get_serialize_meta(obj: Object) -> Dictionary:
	# Priority 1: Check for get_serialize_meta() method (allows inheritance)
	if obj.has_method("get_serialize_meta"):
		return obj.get_serialize_meta()
	
	# Priority 2: Check for SERIALIZE_META constant
	if "SERIALIZE_META" in obj:
		return obj.SERIALIZE_META
	return {}

#endregion

#region Deserialization

static func _deserialize(data, options: Dictionary):
	if data == null:
		return null
	
	var type = typeof(data)
	
	if type == TYPE_DICTIONARY and data.has("__type__"):
		match data["__type__"]:
			"Vector2":
				return Vector2(data["x"], data["y"])
			"Vector2i":
				return Vector2i(data["x"], data["y"])
			"Vector3":
				return Vector3(data["x"], data["y"], data["z"])
			"Vector3i":
				return Vector3i(data["x"], data["y"], data["z"])
			"Vector4":
				return Vector4(data["x"], data["y"], data["z"], data["w"])
			"Vector4i":
				return Vector4i(data["x"], data["y"], data["z"], data["w"])
			"Rect2":
				return Rect2(Vector2(data["x"], data["y"]), Vector2(data["w"], data["h"]))
			"Rect2i":
				return Rect2i(Vector2i(data["x"], data["y"]), Vector2i(data["w"], data["h"]))
			"Transform2D":
				return Transform2D(
					_deserialize(data["x"], options),
					_deserialize(data["y"], options),
					_deserialize(data["origin"], options)
				)
			"Transform3D":
				return Transform3D(
					_deserialize(data["basis"], options),
					_deserialize(data["origin"], options)
				)
			"Basis":
				return Basis(
					_deserialize(data["x"], options),
					_deserialize(data["y"], options),
					_deserialize(data["z"], options)
				)
			"Quaternion":
				return Quaternion(data["x"], data["y"], data["z"], data["w"])
			"Plane":
				return Plane(Vector3(data["x"], data["y"], data["z"]), data["d"])
			"AABB":
				return AABB(
					_deserialize(data["position"], options),
					_deserialize(data["size"], options)
				)
			"Projection":
				return Projection(
					_deserialize(data["x"], options),
					_deserialize(data["y"], options),
					_deserialize(data["z"], options),
					_deserialize(data["w"], options)
				)
			"Color":
				return Color(data["r"], data["g"], data["b"], data.get("a", 1.0))
			"StringName":
				return StringName(data["value"])
			"NodePath":
				return NodePath(data["value"])
			"PackedByteArray":
				return PackedByteArray(data["values"])
			"PackedInt32Array":
				return PackedInt32Array(data["values"])
			"PackedInt64Array":
				return PackedInt64Array(data["values"])
			"PackedFloat32Array":
				return PackedFloat32Array(data["values"])
			"PackedFloat64Array":
				return PackedFloat64Array(data["values"])
			"PackedStringArray":
				return PackedStringArray(data["values"])
			"PackedVector2Array":
				return PackedVector2Array(_deserialize(data["values"], options))
			"PackedVector3Array":
				return PackedVector3Array(_deserialize(data["values"], options))
			"PackedColorArray":
				return PackedColorArray(_deserialize(data["values"], options))
	
	# Handle arrays
	if type == TYPE_ARRAY:
		var arr = []
		for item in data:
			arr.append(_deserialize(item, options))
		return arr
	
	# Handle dictionaries
	if type == TYPE_DICTIONARY:
		# Check for special markers
		if data.has("__resource_path__"):
			return load(data["__resource_path__"])
		
		if data.has("__subresource_path__"):
			# Sub-resources can't be loaded directly - return null
			push_warning("GDSerializer: Cannot deserialize sub-resource '%s'. Use custom getter/setter in SERIALIZE_META if needed." % data["__subresource_path__"])
			return null
		
		if data.has("__class__"):
			return _deserialize_object(data, options)
		
		# Regular dictionary - restore key types
		var dict = {}
		for key in data:
			var actual_key = key
			
			# Check if key has type info
			if key.begins_with("__key_") and "__" in key.substr(6):
				var parts = key.split("__")
				if parts.size() >= 3:
					var key_type = int(parts[1].substr(4))  # Extract type number
					var key_value = key.substr(key.find("__", 6) + 2)
					
					# Convert back to original type
					match key_type:
						TYPE_INT:
							actual_key = int(key_value)
						TYPE_FLOAT:
							actual_key = float(key_value)
						TYPE_BOOL:
							actual_key = key_value == "true"
						_:
							actual_key = key_value
			
			dict[actual_key] = _deserialize(data[key], options)
		return dict
	
	# Primitives
	return data

static func _deserialize_object(data: Dictionary, options: Dictionary):
	var type_name = data.get("__class__", "")
	if type_name == "":
		push_error("GDSerializer: No class name found in data")
		return null
	
	# Create instance
	var obj = _factory.create(type_name)
	if obj == null:
		push_error("GDSerializer: Failed to create instance of class '%s'" % type_name)
		return null
	
	# Check for custom deserialization
	if obj.has_method("from_dict"):
		obj.from_dict(data)
		return obj
	
	# Deserialize properties
	var meta = _get_serialize_meta(obj)
	
	for key in data:
		if key == "__class__":
			continue
		
		var prop_meta = meta.get(key, {})
		var value = _deserialize(data[key], options)
		
		# Apply default if value is null and default exists
		if value == null and prop_meta.has("default"):
			value = prop_meta["default"]
		
		# Type conversion
		if prop_meta.has("type"):
			value = _try_convert_type(value, prop_meta["type"])
		
		# Use custom setter if available
		if prop_meta.has("set"):
			prop_meta["set"].call(obj, value)
		else:
			# Check if property exists before setting
			var prop_exists = false
			for p in obj.get_property_list():
				if p.name == key:
					prop_exists = true
					break
			
			if prop_exists:
				obj.set(key, value)
	
	return obj

static func _try_convert_type(value, target_type: int):
	if value == null:
		return null
	
	var current_type = typeof(value)
	if current_type == target_type:
		return value
	
	# Try to convert
	match target_type:
		TYPE_INT:
			return int(value) if typeof(value) in [TYPE_FLOAT, TYPE_STRING, TYPE_BOOL] else value
		TYPE_FLOAT:
			return float(value) if typeof(value) in [TYPE_INT, TYPE_STRING, TYPE_BOOL] else value
		TYPE_STRING:
			return str(value)
		TYPE_BOOL:
			if typeof(value) == TYPE_STRING:
				return value.to_lower() in ["true", "1", "yes"]
			return bool(value)
		TYPE_VECTOR2:
			if typeof(value) == TYPE_VECTOR2I:
				return Vector2(value)
			return value
		TYPE_VECTOR2I:
			if typeof(value) == TYPE_VECTOR2:
				return Vector2i(value)
			return value
		TYPE_VECTOR3:
			if typeof(value) == TYPE_VECTOR3I:
				return Vector3(value)
			return value
		TYPE_VECTOR3I:
			if typeof(value) == TYPE_VECTOR3:
				return Vector3i(value)
			return value
		_:
			return value

#endregion

#region Helpers

static func _is_primitive(type: int) -> bool:
	return type in [
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING,
		TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_RECT2, TYPE_RECT2I,
		TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_VECTOR4, TYPE_VECTOR4I,
		TYPE_TRANSFORM2D, TYPE_TRANSFORM3D, TYPE_PLANE, TYPE_QUATERNION,
		TYPE_AABB, TYPE_BASIS, TYPE_PROJECTION, TYPE_COLOR,
		TYPE_STRING_NAME, TYPE_NODE_PATH, TYPE_RID,
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY,
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY,
		TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY,
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY,
		TYPE_PACKED_COLOR_ARRAY
	]

static func _get_type_name(obj: Object) -> String:
	# Try script's class_name first
	var script = obj.get_script()
	if script != null:
		# For custom scripts with class_name
		var script_path = script.resource_path
		if script_path != "":
			# Check global class list for this script path
			for gc in ProjectSettings.get_global_class_list():
				if gc["path"] == script_path:
					return gc["class"]
	
	# Try resource path for Resources
	if obj is Resource and obj.resource_path != "":
		return obj.resource_path
	
	# Fallback to native class name
	return obj.get_class()

#endregion