extends GutTest

const DT := 1.0 / 60.0

func rifle() -> WeaponDef:
	return load("res://data/weapons/assault_rifle.tres")


func test_armor_absorbs_before_health() -> void:
	var v := Vitals.new(100.0, 50.0)
	assert_eq(v.take_damage(30.0), 30.0)
	assert_eq(v.armor, 20.0)
	assert_eq(v.health, 100.0)
	v.take_damage(50.0)
	assert_eq(v.armor, 0.0)
	assert_eq(v.health, 70.0)


func test_overkill_and_dead_take_nothing_more() -> void:
	var v := Vitals.new(100.0, 0.0)
	assert_eq(v.take_damage(500.0), 100.0)
	assert_false(v.is_alive())
	assert_eq(v.take_damage(10.0), 0.0)
	assert_eq(v.health, 0.0)


func test_negative_damage_does_not_heal() -> void:
	var v := Vitals.new()
	v.take_damage(20.0)
	v.take_damage(-50.0)
	assert_eq(v.armor, 30.0)


func test_fire_rate_matches_definition() -> void:
	var def: WeaponDef = rifle().duplicate()
	def.magazine_size = 1000
	var w := WeaponState.new(def)
	var shots := 0
	for i in 600:
		w.advance(DT)
		if w.pull_trigger(true) == WeaponState.Trigger.FIRED:
			shots += 1
	assert_almost_eq(float(shots), def.rounds_per_minute / 6.0, 1.5)


func test_empty_magazine_clicks_once_then_reloads() -> void:
	var w := WeaponState.new(rifle())
	w.magazine = 0
	assert_eq(w.pull_trigger(true), WeaponState.Trigger.DRY)
	assert_eq(w.pull_trigger(true), WeaponState.Trigger.NOTHING)
	assert_true(w.start_reload())
	assert_eq(w.reload_left, w.def.empty_reload_time)


func test_reload_moves_ammo_without_creating_any() -> void:
	var w := WeaponState.new(rifle())
	w.magazine = 10
	w.reserve = 12
	assert_true(w.start_reload())
	assert_eq(w.pull_trigger(true), WeaponState.Trigger.NOTHING, "no firing during reload")
	for i in 200:
		w.advance(DT)
	assert_eq(w.magazine, 22)
	assert_eq(w.reserve, 0)
	assert_false(w.start_reload())


func test_semi_automatic_needs_release() -> void:
	var def: WeaponDef = rifle().duplicate()
	def.automatic = false
	var w := WeaponState.new(def)
	assert_eq(w.pull_trigger(true), WeaponState.Trigger.FIRED)
	for i in 60:
		w.advance(DT)
		assert_eq(w.pull_trigger(true), WeaponState.Trigger.NOTHING)
	w.pull_trigger(false)
	assert_eq(w.pull_trigger(true), WeaponState.Trigger.FIRED)


func test_recoil_returns_exactly_what_it_took() -> void:
	var w := WeaponState.new(rifle())
	var total := Vector2.ZERO
	for i in 5:
		total += w.kick(0.0)
	var returned := Vector2.ZERO
	for i in 300:
		w.advance(DT)
		returned += w.recover(DT)
	assert_almost_eq(returned, total, Vector2(0.001, 0.001))


func test_controlled_recoil_is_not_returned() -> void:
	var w := WeaponState.new(rifle())
	var up := w.kick(0.0).y
	w.absorb_look(Vector2(0.0, -up))
	assert_eq(w.recoverable.y, 0.0)


func test_recoil_pattern_loops_after_its_end() -> void:
	var def := rifle()
	var n := def.recoil_pattern.size()
	assert_eq(def.recoil_for_shot(n), def.recoil_pattern[def.recoil_loop_start])


func test_damage_falloff() -> void:
	var def := rifle()
	assert_eq(def.damage_at(5.0), def.damage)
	assert_almost_eq(def.damage_at(500.0), def.damage * def.falloff_min_factor, 0.001)
