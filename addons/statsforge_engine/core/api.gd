# Archivo: res://addons/statsforge_engine/core/stats_forge_api.gd
@tool
class_name StatsForgeEngine
extends Node

const STATSFORGE_CORE_PATH = "res://addons/statsforge_engine/core/statsforge_engine.gd"

## Arrastra aquí el archivo .json exportado desde tu panel de StatsForge
@export_file("*.json") var json_config_path: String = "":
	set(value):
		json_config_path = value
		_initialize_engine()

# Diccionario dinámico en memoria RAM que guardará CUALQUIER cantidad de estadísticas del JSON
var _stats_cache: Dictionary = {}
var _clase_detectada: String = "Ninguna"

var entity_id: String = ""
var is_ready_for_gameplay: bool = false
var _core = null

func _ready() -> void:
	_initialize_engine()

func _initialize_engine() -> void:
	if json_config_path.is_empty() or not FileAccess.file_exists(json_config_path):
		_clear_properties()
		return
		
	var core_script = load(STATSFORGE_CORE_PATH)
	if not core_script: return
	
	_core = core_script.new()
	if _core.initialize(json_config_path):
		is_ready_for_gameplay = true
		entity_id = _core.entity_id
		_clase_detectada = _core.entity_id.capitalize()
		_sync_live_properties_to_inspector()

# Sincroniza dinámicamente cualquier cantidad de estadísticas calculadas por el Core
func _sync_live_properties_to_inspector() -> void:
	if _core == null: return
	
	# Recorremos todas las estadísticas reales que vinieron en tu archivo JSON
	for stat_id in _core.base_stats:
		_stats_cache[stat_id] = get_stat(stat_id)
	
	# Fuerza al canal de red de Godot a actualizar la grilla del Inspector (Local o Remoto)
	notify_property_list_changed()

func _clear_properties() -> void:
	is_ready_for_gameplay = false
	entity_id = ""
	_clase_detectada = "Ninguna"
	_stats_cache.clear()
	notify_property_list_changed()

# --- SISTEMA DINÁMICO DE PROPIEDADES VIRTUALES (COMPATIBLE CON REMOTO) ---

func _get_property_list() -> Array[Dictionary]:
	var properties: Array[Dictionary] = []
	
	properties.append({
		"name": "Estadísticas de la Clase (StatsForge)",
		"type": TYPE_NIL,
		"usage": PROPERTY_USAGE_GROUP
	})
	properties.append({
		"name": "clase_detectada",
		"type": TYPE_STRING,
		"usage": PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY
	})
	
	# Registramos dinámicamente cada estadística encontrada en la grilla del Inspector
	for stat_id in _stats_cache:
		properties.append({
			"name": "Stats/" + stat_id.capitalize(), # Agrupa y capitaliza el nombre automáticamente
			"type": TYPE_FLOAT,
			"usage": PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY
		})
		
	return properties

# Permite a Godot leer el valor de las propiedades dinámicas desde la RAM
func _get(property: StringName):
	if property == &"clase_detectada": 
		return _clase_detectada
		
	var prop_str = String(property)
	if prop_str.begins_with("Stats/"):
		var stat_id = prop_str.replace("Stats/", "").to_lower()
		return _stats_cache.get(stat_id, 0.0)
		
	return null

func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if json_config_path.is_empty():
		warnings.append("Por favor, asigna un archivo .json de StatsForge en el Inspector.")
	return warnings

## ─── API PÚBLICA PARA EL DESARROLLADOR FINAL (GAMEPLAY) ───

func get_stat(stat_id: String) -> float:
	if _core == null: return 0.0
	return _core.calculate_stat(stat_id)

func get_stat_min(stat_id: String) -> float:
	if _core == null or not _core.base_stats.has(stat_id): return 0.0
	return _core.base_stats[stat_id]["min"]

func get_stat_max(stat_id: String) -> float:
	if _core == null or not _core.base_stats.has(stat_id): return 0.0
	return _core.base_stats[stat_id]["max"]

func equip_item(item_id: String) -> void:
	if _core != null: 
		_core.equip_item(item_id)
		_sync_live_properties_to_inspector() # ◄ ACTUALIZA EN CALIENTE CUALQUIER CANTIDAD EN GAMEPLAY

func unequip_item(item_id: String) -> void:
	if _core != null: 
		_core.unequip_item(item_id)
		_sync_live_properties_to_inspector() # ◄ ACTUALIZA EN CALIENTE CUALQUIER CANTIDAD EN GAMEPLAY

func set_modifier_state(mod_id: String, active: bool) -> void:
	if _core != null: 
		_core.set_modifier(mod_id, active)
		_sync_live_properties_to_inspector() # ◄ ACTUALIZA EN CALIENTE CUALQUIER CANTIDAD EN GAMEPLAY
