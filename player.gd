extends CharacterBody3D
## Placeholder hero + four transformation forms (original generic designs).
## Replace the capsule visuals with your own rigged models later.

signal health_changed(hp: float, max_hp: float)
signal energy_changed(energy: float, max_energy: float)
signal form_changed(form_name: String)
signal died

const GRAVITY := 24.0
const JUMP_SPEED := 9.0
const MAX_HP := 100.0
const MAX_ENERGY := 100.0
const TRANSFORM_COST := 25.0

var forms: Array = [
    {"name": "Hero", "speed": 6.0, "damage": 10.0, "range": 2.2, "scale": 1.0, "color": Color(0.9, 0.75, 0.6), "cd": 0.35},
    {"name": "Brawler", "speed": 4.5, "damage": 30.0, "range": 2.8, "scale": 1.5, "color": Color(0.85, 0.2, 0.2), "cd": 0.5},
    {"name": "Blaze", "speed": 5.5, "damage": 18.0, "range": 4.5, "scale": 1.1, "color": Color(1.0, 0.5, 0.1), "cd": 0.4},
    {"name": "Dash", "speed": 11.0, "damage": 8.0, "range": 2.0, "scale": 0.9, "color": Color(0.2, 0.5, 1.0), "cd": 0.18},
    {"name": "Shard", "speed": 5.0, "damage": 22.0, "range": 3.0, "scale": 1.2, "color": Color(0.5, 0.95, 0.95), "cd": 0.4},
]

var hud_move := Vector2.ZERO
var hp := MAX_HP
var energy := MAX_ENERGY
var form_index := 0
var attack_cd := 0.0
var invuln := 0.0
var jump_queued := false
var knock := Vector3.ZERO
var visual: Node3D
var body_mat: StandardMaterial3D


func _ready() -> void:
    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.4
    cap.height = 1.8
    col.shape = cap
    col.position.y = 0.9
    add_child(col)

    visual = Node3D.new()
    add_child(visual)
    body_mat = StandardMaterial3D.new()
    var body := MeshInstance3D.new()
    var cm := CapsuleMesh.new()
    cm.radius = 0.4
    cm.height = 1.8
    body.mesh = cm
    body.position.y = 0.9
    body.material_override = body_mat
    visual.add_child(body)

    var nose := MeshInstance3D.new()
    var nm := BoxMesh.new()
    nm.size = Vector3(0.3, 0.2, 0.3)
    nose.mesh = nm
    nose.position = Vector3(0, 1.4, -0.4)
    visual.add_child(nose)

    var band := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.14
    sm.height = 0.28
    band.mesh = sm
    var gm := StandardMaterial3D.new()
    gm.albedo_color = Color(0.2, 1.0, 0.3)
    gm.emission_enabled = true
    gm.emission = Color(0.2, 1.0, 0.3)
    gm.emission_energy_multiplier = 2.0
    band.material_override = gm
    band.position = Vector3(0.42, 1.0, -0.1)
    visual.add_child(band)

    _set_form(0, false)


func _exit_tree() -> void:
    Engine.time_scale = 1.0


func emit_state() -> void:
    health_changed.emit(hp, MAX_HP)
    energy_changed.emit(energy, MAX_ENERGY)
    form_changed.emit(forms[form_index]["name"])


func request_jump() -> void:
    jump_queued = true


func _physics_process(delta: float) -> void:
    if hp <= 0.0:
        return
    attack_cd = maxf(attack_cd - delta, 0.0)
    invuln = maxf(invuln - delta, 0.0)
    _update_energy(delta)

    var input := hud_move
    var kb := Vector2(
        float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
        float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
    if kb != Vector2.ZERO:
        input = kb.normalized()

    var speed: float = forms[form_index]["speed"]
    var dir := Vector3(input.x, 0.0, input.y)
    velocity.x = dir.x * speed + knock.x
    velocity.z = dir.z * speed + knock.z
    knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)
    if dir.length() > 0.1:
        var target_yaw := atan2(-dir.x, -dir.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-14.0 * delta))

    velocity.y -= GRAVITY * delta
    if is_on_floor() and jump_queued:
        velocity.y = JUMP_SPEED
    jump_queued = false
    move_and_slide()


func _update_energy(delta: float) -> void:
    if form_index != 0:
        energy = maxf(energy - 7.0 * delta, 0.0)
        if energy <= 0.0:
            _set_form(0, true)
    else:
        energy = minf(energy + 12.0 * delta, MAX_ENERGY)
    energy_changed.emit(energy, MAX_ENERGY)


func attack() -> void:
    if hp <= 0.0 or attack_cd > 0.0:
        return
    var f: Dictionary = forms[form_index]
    attack_cd = f["cd"]
    var reach: float = f["range"]
    var forward := -global_transform.basis.z
    for e in get_tree().get_nodes_in_group("enemies"):
        var en = e
        var to: Vector3 = en.global_position - global_position
        to.y = 0.0
        if to.length() <= reach and (to.length() < 0.8 or to.normalized().dot(forward) > 0.2):
            en.take_damage(f["damage"], forward)
    _spawn_effect(global_position + forward * reach * 0.5 + Vector3(0, 1.0, 0), f["color"], reach * 0.5, 0.18)


func transform_next() -> void:
    if hp <= 0.0:
        return
    if form_index == 0:
        if energy < TRANSFORM_COST:
            return
        energy -= TRANSFORM_COST
    _set_form((form_index + 1) % forms.size(), true)


func _set_form(index: int, with_effect: bool) -> void:
    form_index = index
    var f: Dictionary = forms[index]
    body_mat.albedo_color = f["color"]
    visual.scale = Vector3.ONE * float(f["scale"])
    form_changed.emit(f["name"])
    if with_effect:
        _spawn_effect(global_position + Vector3(0, 1.0, 0), Color(0.2, 1.0, 0.3), 2.2, 0.5)
        Engine.time_scale = 0.3
        get_tree().create_timer(0.35, true, false, true).timeout.connect(_restore_time)


func _restore_time() -> void:
    Engine.time_scale = 1.0


func take_damage(amount: float, from_dir: Vector3) -> void:
    if hp <= 0.0 or invuln > 0.0:
        return
    hp = maxf(hp - amount, 0.0)
    invuln = 0.6
    knock = from_dir * 8.0
    health_changed.emit(hp, MAX_HP)
    _spawn_effect(global_position + Vector3(0, 1.0, 0), Color(1, 0.2, 0.2), 0.7, 0.2)
    if hp <= 0.0:
        died.emit()
        create_tween().tween_property(visual, "rotation_degrees:x", -90.0, 0.4)


func _spawn_effect(pos: Vector3, color: Color, radius: float, life: float) -> void:
    var fx := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = radius
    sm.height = radius * 2.0
    fx.mesh = sm
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(color.r, color.g, color.b, 0.5)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fx.material_override = m
    get_parent().add_child(fx)
    fx.global_position = pos
    fx.scale = Vector3.ONE * 0.3
    var tw := fx.create_tween()
    tw.tween_property(fx, "scale", Vector3.ONE, life)
    tw.parallel().tween_property(m, "albedo_color:a", 0.0, life)
    tw.tween_callback(fx.queue_free)
