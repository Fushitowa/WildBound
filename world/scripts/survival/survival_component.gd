extends Node

signal stat_changed(stat_name: StringName, current: float, maximum: float)
signal critical_state_changed(stat_name: StringName, is_critical: bool)
signal died

@export_group("Starting values")
@export_range(1.0, 100.0) var max_health: float = 100.0
@export_range(1.0, 100.0) var max_hunger: float = 100.0
@export_range(1.0, 100.0) var max_thirst: float = 100.0
@export_range(1.0, 100.0) var max_stamina: float = 100.0
@export_range(0.0, 100.0) var starting_health: float = 100.0
@export_range(0.0, 100.0) var starting_hunger: float = 100.0
@export_range(0.0, 100.0) var starting_thirst: float = 100.0
@export_range(0.0, 100.0) var starting_stamina: float = 100.0

@export_group("Needs")
@export_range(0.0, 1.0, 0.001) var hunger_loss_per_second: float = 0.012
@export_range(0.0, 1.0, 0.001) var thirst_loss_per_second: float = 0.022
@export_range(0.0, 5.0, 0.05) var starvation_damage_per_second: float = 0.35
@export_range(0.0, 5.0, 0.05) var dehydration_damage_per_second: float = 0.7
@export_range(1.0, 50.0, 1.0) var critical_threshold: float = 20.0

@export_group("Stamina")
@export_range(1.0, 100.0, 1.0) var sprint_stamina_cost_per_second: float = 22.0
@export_range(1.0, 100.0, 1.0) var stamina_regen_per_second: float = 18.0
@export_range(0.0, 10.0, 0.1) var stamina_regen_delay: float = 1.2
@export_range(1.0, 25.0, 0.5) var minimum_sprint_stamina: float = 5.0

var health: float
var hunger: float
var thirst: float
var stamina: float
var is_dead: bool = false
var _last_sprint_time: float = -1000.0
var _sprint_exhausted: bool = false
var _last_displayed: Dictionary = {}
var _critical_states: Dictionary = {}

func _ready() -> void:
    health = clampf(starting_health, 0.0, max_health)
    hunger = clampf(starting_hunger, 0.0, max_hunger)
    thirst = clampf(starting_thirst, 0.0, max_thirst)
    stamina = clampf(starting_stamina, 0.0, max_stamina)
    for stat_name in [&"health", &"hunger", &"thirst", &"stamina"]:
        _publish_stat(stat_name, get_value(stat_name), get_maximum(stat_name), true)
    if health <= 0.0:
        _enter_death()

func _process(delta: float) -> void:
    if is_dead or delta <= 0.0:
        return
    _change_stat(&"hunger", -hunger_loss_per_second * delta)
    _change_stat(&"thirst", -thirst_loss_per_second * delta)
    if hunger <= 0.0:
        damage_health(starvation_damage_per_second * delta)
    if thirst <= 0.0:
        damage_health(dehydration_damage_per_second * delta)

func get_value(stat_name: StringName) -> float:
    match stat_name:
        &"health": return health
        &"hunger": return hunger
        &"thirst": return thirst
        &"stamina": return stamina
        _: return 0.0

func get_maximum(stat_name: StringName) -> float:
    match stat_name:
        &"health": return max_health
        &"hunger": return max_hunger
        &"thirst": return max_thirst
        &"stamina": return max_stamina
        _: return 0.0

func is_critical(stat_name: StringName) -> bool:
    return get_value(stat_name) <= critical_threshold

func damage_health(amount: float) -> void:
    if is_dead or amount <= 0.0:
        return
    _change_stat(&"health", -amount)
    if health <= 0.0:
        _enter_death()

func heal_health(amount: float) -> void:
    if is_dead or amount <= 0.0:
        return
    _change_stat(&"health", amount)

func restore_hunger(amount: float) -> void:
    if amount > 0.0 and not is_dead:
        _change_stat(&"hunger", amount)

func restore_thirst(amount: float) -> void:
    if amount > 0.0 and not is_dead:
        _change_stat(&"thirst", amount)

func update_stamina(delta: float, sprint_requested: bool) -> bool:
    if is_dead or delta <= 0.0:
        return false
    if sprint_requested and stamina >= minimum_sprint_stamina and not _sprint_exhausted:
        _last_sprint_time = Time.get_ticks_msec() / 1000.0
        _change_stat(&"stamina", -sprint_stamina_cost_per_second * delta)
        if stamina <= 0.0:
            _sprint_exhausted = true
        return stamina > 0.0
    if not sprint_requested:
        _sprint_exhausted = false
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_sprint_time >= stamina_regen_delay:
        _change_stat(&"stamina", stamina_regen_per_second * delta)
    return false

func reset_for_respawn() -> void:
    is_dead = false
    _last_sprint_time = -1000.0
    _sprint_exhausted = false
    health = clampf(starting_health, 0.0, max_health)
    hunger = clampf(starting_hunger, 0.0, max_hunger)
    thirst = clampf(starting_thirst, 0.0, max_thirst)
    stamina = clampf(starting_stamina, 0.0, max_stamina)
    for stat_name in [&"health", &"hunger", &"thirst", &"stamina"]:
        _publish_stat(stat_name, get_value(stat_name), get_maximum(stat_name), true)

func _change_stat(stat_name: StringName, amount: float) -> void:
    var maximum := get_maximum(stat_name)
    var updated := clampf(get_value(stat_name) + amount, 0.0, maximum)
    match stat_name:
        &"health": health = updated
        &"hunger": hunger = updated
        &"thirst": thirst = updated
        &"stamina": stamina = updated
        _: return
    _publish_stat(stat_name, updated, maximum)

func _publish_stat(stat_name: StringName, current: float, maximum: float, force: bool = false) -> void:
    var display_value := roundi(current)
    if force or int(_last_displayed.get(stat_name, -1)) != display_value:
        _last_displayed[stat_name] = display_value
        stat_changed.emit(stat_name, current, maximum)
    var critical := current <= critical_threshold
    if force or bool(_critical_states.get(stat_name, not critical)) != critical:
        _critical_states[stat_name] = critical
        critical_state_changed.emit(stat_name, critical)

func _enter_death() -> void:
    if is_dead:
        return
    is_dead = true
    died.emit()
