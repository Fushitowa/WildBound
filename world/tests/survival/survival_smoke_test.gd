extends Node

var failures: int = 0
var death_signal_count: int = 0

func _ready() -> void:
    var script: Script = load("res://world/scripts/survival/survival_component.gd")
    var survival: Node = script.new()
    survival.died.connect(_on_survival_died)
    add_child(survival)
    _expect(is_equal_approx(float(survival.get("health")), 100.0), "Starts at full health")
    _expect(is_equal_approx(float(survival.get("hunger")), 100.0), "Starts at full hunger")
    _expect(is_equal_approx(float(survival.get("thirst")), 100.0), "Starts at full thirst")
    _expect(is_equal_approx(float(survival.get("stamina")), 100.0), "Starts at full stamina")

    survival.call("damage_health", 140.0)
    _expect(is_equal_approx(float(survival.get("health")), 0.0), "Health clamps at zero")
    _expect(bool(survival.get("is_dead")), "Zero health triggers death")
    survival.call("reset_for_respawn")
    _expect(not bool(survival.get("is_dead")), "Respawn clears death state")
    _expect(is_equal_approx(float(survival.get("health")), 100.0), "Respawn restores health")
    _expect(death_signal_count == 1, "Death signal fires once per death")
    survival.call("damage_health", 25.0)
    survival.call("heal_health", 10.0)
    _expect(is_equal_approx(float(survival.get("health")), 85.0), "Healing restores health")
    survival.call("heal_health", 100.0)
    _expect(is_equal_approx(float(survival.get("health")), 100.0), "Health healing clamps at maximum")

    survival.set("hunger_loss_per_second", 10.0)
    survival.set("thirst_loss_per_second", 10.0)
    survival.set("starvation_damage_per_second", 5.0)
    survival.set("dehydration_damage_per_second", 7.0)
    survival.call("_process", 1.0)
    _expect(is_equal_approx(float(survival.get("hunger")), 90.0), "Hunger depletes at configured rate")
    _expect(is_equal_approx(float(survival.get("thirst")), 90.0), "Thirst depletes at configured rate")
    survival.set("hunger", 0.0)
    survival.set("thirst", 0.0)
    survival.call("_process", 1.0)
    _expect(is_equal_approx(float(survival.get("health")), 88.0), "Starvation and dehydration apply health damage")

    survival.set("sprint_stamina_cost_per_second", 20.0)
    survival.set("stamina_regen_per_second", 20.0)
    survival.set("stamina_regen_delay", 0.0)
    survival.set("stamina", 100.0)
    var sprinted: bool = bool(survival.call("update_stamina", 1.0, true))
    _expect(sprinted and is_equal_approx(float(survival.get("stamina")), 80.0), "Sprint consumes configured stamina")
    survival.call("update_stamina", 1.0, false)
    _expect(is_equal_approx(float(survival.get("stamina")), 100.0), "Stamina regenerates after sprinting")

    survival.set("sprint_stamina_cost_per_second", 120.0)
    survival.set("stamina_regen_per_second", 10.0)
    survival.set("stamina", 100.0)
    var exhausted_sprint: bool = bool(survival.call("update_stamina", 1.0, true))
    var blocked_sprint: bool = bool(survival.call("update_stamina", 1.0, true))
    _expect(not exhausted_sprint and not blocked_sprint, "Exhaustion blocks sprint until the key is released")
    survival.call("update_stamina", 0.1, false)
    survival.set("sprint_stamina_cost_per_second", 2.0)
    survival.set("stamina", 1.0)
    var premature_sprint: bool = bool(survival.call("update_stamina", 0.1, true))
    _expect(not premature_sprint, "Sprint waits for the minimum stamina threshold")
    survival.call("update_stamina", 0.3, true)
    var resumed_sprint: bool = bool(survival.call("update_stamina", 0.1, true))
    _expect(resumed_sprint, "Sprint can resume after stamina regeneration")

    print("SURVIVAL_SMOKE_TEST failures=", failures)
    get_tree().quit(1 if failures > 0 else 0)

func _expect(condition: bool, description: String) -> void:
    if condition:
        print("PASS ", description)
    else:
        failures += 1
        push_error("FAIL " + description)

func _on_survival_died() -> void:
    death_signal_count += 1
