extends CharacterBody3D
## Simple melee enemy driven by a finite state machine:
## IDLE -> CHASE -> ATTACK (telegraphed wind-up) -> CHASE, STAGGER on hit, DEAD.

signal defeated

enum State { IDLE, CHASE, ATTACK, STAGGER, DEAD }

const GRAVITY := 24.0

var target
var hp := 40.0
var speed := 3.2
var detect_range := 20.0
var attack_range := 1.9
var state := State.IDLE
var timer := 0.0
var hit_applied := false
var knock := Vector3.ZERO
var mat: StandardMaterial3D
var visual: Node3D
var col: CollisionShape3D


func _ready() -> void:
    add_to_group("enemies")
    col = CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.45
    cap.height = 1.6
    col.shape = cap
    col.position.y = 0.8
    add_child(col)

    visual = Node3D.new()
    add_child(visual)
    mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.45, 0.2, 0.6)
    mat.emission = Color(1.0, 0.1, 0.1)
    var body := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.9, 1.5, 0.9)
    body.mesh = bm
    body.position.y = 0.8
    body.material_override = mat
    visual.add_child(body)

    var eye_mat := StandardMaterial3D.new()
    eye_mat.albedo_color = Color(1, 0.1, 0.1)
    eye_mat.emission_enabled = true
    eye_mat.emission = Color(1, 0.1, 0.1)
    for x in [-0.22, 0.22]:
        var eye := MeshInstance3D.new()
        var em := BoxMesh.new()
        em.size = Vector3(0.16, 0.12, 0.05)
        eye.mesh = em
        eye.material_override = eye_mat
        eye.position = Vector3(x, 1.2, -0.46)
        visual.add_child(eye)


func _physics_process(delta: float) -> void:
    if state == State.DEAD:
        return
    var move := Vector3.ZERO
    var to := Vector3.ZERO
    var dist := INF
    if target != null and is_instance_valid(target) and target.hp > 0.0:
        to = target.global_position - global_position
        to.y = 0.0
        dist = to.length()

    match state:
        State.IDLE:
            if dist < detect_range:
                state = State.CHASE
        State.CHASE:
            if dist > detect_range * 1.6:
                state = State.IDLE
            elif dist <= attack_range:
                state = State.ATTACK
                timer = 0.0
                hit_applied = false
            else:
                move = to.normalized() * speed
        State.ATTACK:
            timer += delta
            if timer >= 0.45 and not hit_applied:
                hit_applied = true
                if dist <= attack_range + 0.6:
                    target.take_damage(8.0, to.normalized())
            if timer >= 0.9:
                state = State.CHASE
        State.STAGGER:
            timer -= delta
            if timer <= 0.0:
                state = State.CHASE

    mat.emission_enabled = (state == State.ATTACK)
    if to.length() > 0.1 and state != State.STAGGER:
        rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-10.0 * delta))

    velocity.x = move.x + knock.x
    velocity.z = move.z + knock.z
    velocity.y -= GRAVITY * delta
    knock = knock.move_toward(Vector3.ZERO, 25.0 * delta)
    move_and_slide()


func take_damage(amount: float, dir: Vector3) -> void:
    if state == State.DEAD:
        return
    hp -= amount
    knock = dir * 9.0
    if hp <= 0.0:
        state = State.DEAD
        remove_from_group("enemies")
        col.set_deferred("disabled", true)
        defeated.emit()
        var tw := create_tween()
        tw.tween_property(visual, "scale", Vector3.ONE * 0.01, 0.4)
        tw.tween_callback(queue_free)
    else:
        state = State.STAGGER
        timer = 0.4
