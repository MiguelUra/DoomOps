extends Resource
## Ficha de un arma. Los accesorios modifican la copia que usa cada instancia.

const SMGHandling := preload("res://scripts/smg_handling.gd")

@export_group("Identidad")
@export var id := "rifle"
@export var display := "M4A1"
@export var role := ""

@export_group("Daño")
@export var damage := 26.0
@export var headshot_mult := 2.0
@export var upper_torso_mult := 1.0
@export var falloff_range := Vector2.ZERO
@export var far_damage := 0.0
@export var range := 250.0
@export var pellets := 1
@export var close_pellet_bonus := 0.0

@export_group("Disparo y recarga")
@export var rpm := 620.0
@export var burst_size := 1
## Tiempo mínimo desde el último tiro de una ráfaga hasta la siguiente.
@export var burst_recovery := 0.0
@export var mag := 30
@export var reload_time := 1.9
@export var empty_reload_extra := 0.20
@export var semi_auto := false
@export var shell_reload := false
@export var pump_action := false
@export var bolt_action := false
@export var melee := false

@export_group("Manejo")
## Si se asigna, este perfil define la dispersión ADS, la recuperación y el retroceso de cadera.
@export var smg_handling: SMGHandling
@export var sprint_recovery := 0.16
@export var spread_hip := 0.023
@export var spread_ads := 0.0022
@export var ads_movement_spread := 1.6
@export var ads_fov := 55.0
@export var scoped := false
@export var scope_style := 0
@export var ads_rate := 6.5
@export var ads_move_scale := 1.0
@export var draw_time := 0.32
@export var recoil_pitch := 0.0
@export var recoil_yaw := 0.0
@export var recoil_recovery := 10.0
@export var hip_recoil := 1.0
## X escala la subida y Y determina el desplazamiento lateral por disparo.
@export var recoil_pattern := PackedVector2Array()
@export var view_kick := 0.0

@export_group("Sonido")
@export var sound_pitch := 1.0
@export var shot_sound := "shot"
@export var suppressed := false


func fires_on_press() -> bool:
	return semi_auto or burst_size > 1


func burst_remaining(previous: int, ammo_left: int) -> int:
	return 0 if ammo_left <= 0 else (burst_size if previous == 0 else previous) - 1


func shot_interval(burst_left: int) -> float:
	var interval := 60.0 / rpm
	return maxf(interval, burst_recovery) if burst_left == 0 else interval


func shot_hearing_distance() -> float:
	return 15.0 if suppressed else 28.0


func create_runtime_data() -> Resource:
	var data = duplicate()
	if smg_handling:
		data.spread_ads = smg_handling.spread_ads
		data.recoil_recovery = smg_handling.recoil_recovery
		data.hip_recoil = smg_handling.hip_recoil
		data.smg_handling = null
	return data
