extends Node3D
## Mission 1 vertical slice: builds the city, player, enemies, camera and HUD in code.

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const HudScript = preload("res://scripts/hud.gd")

const CAM_OFFSET := Vector3(0.0, 9.0, 10.0)
const SAVE_PATH := "user://save.json"
const ENEMY_SPAWNS := [
    Vector2(12, 12), Vector2(-12, 12), Vector2(12, -12), Vector2(-12, -12),
    Vector2(12, 36), Vector2(-12, -36), Vector2(36, -12), Vector2(-36, 12),
]

var player
var camera: Camera3D
var hud
var enemies_left := 0


func _ready() -> void:
    _build_environment()
    _build_city()
    _build_player()
    _build_hud()
    _spawn_enemies()
    _update_objective()


func _build_environment() -> void:
    var env := Environment.new()
    var sky := Sky.new()
    sky.sky_material = ProceduralSkyMaterial.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -30, 0)
    sun.shadow_enabled = not OS.has_feature("mobile")
    add_child(sun)


func _add_box(pos: Vector3, size: Vector3, color: Color, emissive := false) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if emissive:
        mat.emission_enabled = true
        mat.emission = color
    mi.material_override = mat
    body.add_child(mi)
    add_child(body)
    return body


func _build_city() -> void:
    _add_box(Vector3(0, -0.5, 0), Vector3(160, 1, 160), Color(0.25, 0.27, 0.3))
    for s in [-1.0, 1.0]:
        _add_box(Vector3(80.5 * s, 3, 0), Vector3(1, 6, 162), Color(0.15, 0.15, 0.2))
        _add_box(Vector3(0, 3, 80.5 * s), Vector3(162, 6, 1), Color(0.15, 0.15, 0.2))
    var rng := RandomNumberGenerator.new()
    rng.seed = 10
    for ix in range(-3, 4):
        for iz in range(-3, 4):
            var c := Vector3(ix * 24.0, 0.0, iz * 24.0)
            if c.length() < 20.0:
                continue
            var h := rng.randf_range(6.0, 26.0)
            var w := rng.randf_range(9.0, 14.0)
            var t := rng.randf_range(0.35, 0.7)
            _add_box(c + Vector3(0, h / 2.0, 0), Vector3(w, h, w), Color(t, t, t + 0.1))
            _add_box(Vector3(ix * 24.0 + 12.0, 2.5, iz * 24.0), Vector3(0.3, 5.0, 0.3), Color(0.2, 0.2, 0.2))
            _add_box(Vector3(ix * 24.0 + 12.0, 5.2, iz * 24.0), Vector3(0.6, 0.4, 0.6), Color(1.0, 0.9, 0.5), true)


func _build_player() -> void:
    player = PlayerScript.new()
    player.position = Vector3(0, 1.0, 0)
    add_child(player)
    camera = Camera3D.new()
    camera.fov = 65.0
    add_child(camera)
    camera.current = true
    camera.global_position = player.position + CAM_OFFSET
    camera.look_at(player.position + Vector3(0, 1, 0))
    player.died.connect(_on_player_died)


func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = HudScript.new()
    layer.add_child(hud)
    hud.missions_cleared = _load_completed()
    hud.jump_pressed.connect(player.request_jump)
    hud.attack_pressed.connect(player.attack)
    hud.transform_pressed.connect(player.transform_next)
    hud.restart_pressed.connect(_restart)
    player.health_changed.connect(_on_health)
    player.energy_changed.connect(_on_energy)
    player.form_changed.connect(_on_form)
    player.emit_state()


func _spawn_enemies() -> void:
    for p in ENEMY_SPAWNS:
        var e = EnemyScript.new()
        e.position = Vector3(p.x, 1.0, p.y)
        e.target = player
        add_child(e)
        e.defeated.connect(_on_enemy_defeated)
        enemies_left += 1


func _physics_process(_delta: float) -> void:
    player.hud_move = hud.move_vec


func _process(delta: float) -> void:
    var desired: Vector3 = player.global_position + CAM_OFFSET
    camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-8.0 * delta))
    camera.look_at(player.global_position + Vector3(0, 1, 0))


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE:
                player.request_jump()
            KEY_J, KEY_F:
                player.attack()
            KEY_Q:
                player.transform_next()
            KEY_R:
                _restart()


func _on_health(h: float, m: float) -> void:
    hud.health = h
    hud.max_health = m


func _on_energy(e: float, _m: float) -> void:
    hud.energy = e


func _on_form(n: String) -> void:
    hud.form_name = n


func _update_objective() -> void:
    hud.objective = "Mission 1 - Mysterious Signal: defeat invaders (%d left)" % enemies_left


func _on_enemy_defeated() -> void:
    enemies_left -= 1
    _update_objective()
    if enemies_left <= 0:
        hud.end_text = "MISSION COMPLETE"
        _save_progress()


func _on_player_died() -> void:
    hud.end_text = "DEFEATED"


func _restart() -> void:
    Engine.time_scale = 1.0
    get_tree().reload_current_scene()


func _save_progress() -> void:
    var data := {"version": 1, "missions_completed": _load_completed() + 1}
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))


func _load_completed() -> int:
    if not FileAccess.file_exists(SAVE_PATH):
        return 0
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return 0
    var parsed = JSON.parse_string(f.get_as_text())
    if parsed is Dictionary and parsed.has("missions_completed"):
        return int(parsed["missions_completed"])
    return 0
