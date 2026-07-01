extends Node

@onready var stats_forge: StatsForgeEngine = $StatsForgeEngine

func _ready() -> void:
	await get_tree().process_frame
	if not stats_forge.is_ready_for_gameplay: return
	
	# CORRECCIÓN PARA EL TEST: Apagamos la furia al inicio para poder probarla después
	stats_forge.set_modifier_state("knight_rage_mode", false)
	
	print("--- ⚔️ TEST INTERACTIVO ADAPTADO A TU JSON ⚔️ ---")
	#print("Clase: ", stats_forge.entity_id)
	print("[Paso 1] Estado Inicial (Con Espada y Anillo equipados, Furia apagada):")
	print("Salud Inicial (Debe dar 180): ", stats_forge.get_stat("health"))
	print("Daño Inicial (Debe dar 51.75): ", stats_forge.get_stat("damage"))
	print("👉 PRESIONA ESPACIO para desequipar el Anillo.")
	
	await siguiente_paso
	
	print("\n--- [Paso 2] Acción: Desequipando 'anillo' ---")
	stats_forge.unequip_item("anillo")
	print("Nueva Salud (Sube a 198 porque se fue el debuff del anillo): ", stats_forge.get_stat("health"))
	print("Nuevo Daño (Baja a 45 porque se fue el buff del anillo): ", stats_forge.get_stat("damage"))
	print("👉 PRESIONA ESPACIO para activar el modo Furia (Rage Mode).")
	
	await siguiente_paso
	
	print("\n--- [Paso 3] Acción: Activando 'knight_rage_mode' (x1.5 multiplicador) ---")
	stats_forge.set_modifier_state("knight_rage_mode", true)
	print("Salud actual (Se mantiene en 198): ", stats_forge.get_stat("health"))
	print("Nuevo Daño con Furia (Sube de 45 a 67.5): ", stats_forge.get_stat("damage"))
	print("👉 PRESIONA ESPACIO para restablecer todo.")
	
	await siguiente_paso
	
	print("\n--- [Paso 4] Acción: Restableciendo estado original del JSON ---")
	stats_forge.equip_item("anillo")
	print("Salud Final (Vuelve a 180): ", stats_forge.get_stat("health"))
	print("Daño Final (Vuelve a 77.62): ", stats_forge.get_stat("damage"))
	print("--- ✅ TEST INTERACTIVO FINALIZADO ---")

signal siguiente_paso
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		siguiente_paso.emit()
