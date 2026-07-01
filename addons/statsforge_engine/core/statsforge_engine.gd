# Archivo: res://addons/statsforge_engine/core/statsforge_engine.gd
class_name StatsForgeCore
extends RefCounted

var entity_id: String = "unknown"
var json_path: String = ""

var base_stats: Dictionary = {}
var active_modifiers: Dictionary = {}
var equipped_items: Array = []
var all_available_items: Dictionary = {}

func initialize(path: String) -> bool:
	json_path = path
	if not FileAccess.file_exists(json_path):
		return false

	var file := FileAccess.open(json_path, FileAccess.READ)
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return false

	var root_data: Dictionary = json.data
	var entity_data: Dictionary = root_data.get("entity", {})
	
	entity_id = entity_data.get("id", "unknown")
	
	# 1. Cargar Rangos Base Estáticos de la Web
	var stats_list: Array = entity_data.get("stats", [])
	for stat in stats_list:
		base_stats[stat["id"]] = {
			"base": float(stat["baseValue"]),
			"min": float(stat["min"]),
			"max": float(stat["max"])
		}

	# 2. Guardar Catálogo de Ítems Disponibles en Memoria
	var items_list: Array = root_data.get("items", [])
	for item in items_list:
		all_available_items[item["id"]] = item

	# 3. CARGA EN BLOQUE SEGURA: Registrar modificadores nativos de la clase
	var modifiers_list: Array = entity_data.get("modifiers", [])
	for mod in modifiers_list:
		if mod.get("active", false):
			active_modifiers[mod["id"]] = mod

	# 4. Registrar IDs de ítems iniciales SIN disparar la función equip_item individual
	var initial_items: Array = entity_data.get("items", [])
	for item_id in initial_items:
		if all_available_items.has(item_id) and not item_id in equipped_items:
			equipped_items.append(item_id)
			# Inyectamos sus modificadores directamente al pool global inicial
			var item_mods: Array = all_available_items[item_id].get("modifiers", [])
			for mod in item_mods:
				if mod.get("active", false):
					active_modifiers[mod["id"]] = mod

	return true

# FÓRMULA MATEMÁTICA RPG PURA: Limpia acumuladores en cada llamada para evitar duplicados
func calculate_stat(stat_id: String) -> float:
	if not base_stats.has(stat_id):
		return 0.0

	var stat = base_stats[stat_id]
	var value: float = stat["base"]
	
	# Reset absoluto de acumuladores en cada consulta
	var flat_mod: float = 0.0
	var percent_mod: float = 0.0
	var multiply_mod: float = 1.0

	for mod_id in active_modifiers:
		var mod = active_modifiers[mod_id]
		if mod["target"] != stat_id:
			continue
			
		match mod["operation"]:
			"add":
				flat_mod += float(mod["value"])
			"percent":
				percent_mod += float(mod["value"]) / 100.0
			"multiply":
				multiply_mod *= float(mod["value"])

	# (Base + Planos) * (1 + Suma Porcentajes) * Multiplicadores
	var final_value = (value + flat_mod) * (1.0 + percent_mod) * multiply_mod
	return clamp(final_value, stat["min"], stat["max"])

## ─── MUTADORES DINÁMICOS EN GAMEPLAY ───

func equip_item(item_id: String) -> void:
	if not all_available_items.has(item_id) or item_id in equipped_items: 
		return
	
	equipped_items.append(item_id)
	var item_mods: Array = all_available_items[item_id].get("modifiers", [])
	for mod in item_mods:
		if mod.get("active", false):
			active_modifiers[mod["id"]] = mod

func unequip_item(item_id: String) -> void:
	if not item_id in equipped_items: 
		return
	
	equipped_items.erase(item_id)
	var item_mods: Array = all_available_items[item_id].get("modifiers", [])
	for mod in item_mods:
		active_modifiers.erase(mod["id"])

func set_modifier(mod_id: String, active: bool) -> void:
	if not active:
		active_modifiers.erase(mod_id)
		return
			
	if active and not active_modifiers.has(mod_id):
		var file := FileAccess.open(json_path, FileAccess.READ)
		var json := JSON.new()
		json.parse(file.get_as_text())
		var modifiers_list: Array = json.data["entity"].get("modifiers", [])
		for mod in modifiers_list:
			if mod["id"] == mod_id:
				active_modifiers[mod["id"]] = mod
				break
