class_name InstanceFactory 
extends RefCounted

var _factories: Dictionary = {}
var _type_cache: Dictionary = {}
var _initialized: bool = false

func _init():
	_initialize_type_cache()

func _initialize_type_cache() -> void:
	if _initialized:
		return
	
	var global_classes = ProjectSettings.get_global_class_list()
	for gc in global_classes:
		_type_cache[gc["class"]] = gc["path"]
	
	_initialized = true

func register(type_name: String, factory_func: Callable) -> void:
	_factories[type_name] = factory_func

func create(type_name: String) -> Object:
	# Priority 1: Custom factory
	if _factories.has(type_name):
		return _factories[type_name].call()
	
	# Priority 2: Global class list
	if _type_cache.has(type_name):
		var script = load(_type_cache[type_name])
		if script:
			return script.new()
	
	# Priority 3: Try as resource path
	if type_name.begins_with("res://"):
		var script = load(type_name)
		if script:
			return script.new()
	
	# Priority 4: Built-in classes
	var obj = _try_builtin_class(type_name)
	if obj != null:
		return obj
	
	return null

func _try_builtin_class(type_name: String) -> Object:
	# Try to instantiate built-in Godot classes
	if ClassDB.class_exists(type_name):
		if ClassDB.can_instantiate(type_name):
			return ClassDB.instantiate(type_name)
	return null

func get_cached_types() -> Array:
	return _type_cache.keys()
