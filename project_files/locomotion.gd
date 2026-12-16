extends XROrigin3D

@export var move_speed := 2.5
@export_range(0.0, 0.9) var deadzone := 0.15
@export var snap_degrees := 30.0
@export var turn_threshold := 0.72
@export var neutral_threshold := 0.25

@onready var xr_camera: XRCamera3D = $XRCamera3D
@onready var left_ctrl: XRController3D = $LeftController
@onready var right_ctrl: XRController3D = $RightController
@onready var floor_shape: CollisionShape3D = $"../Level/Floor/CollisionShape3D"

const RADIUS := 0.24
const OBSTACLES := 2
var _turn_armed := true
var _clearance := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
    var body := CylinderShape3D.new()
    body.radius = RADIUS
    body.height = 1.95
    _clearance.shape = body
    _clearance.collision_mask = OBSTACLES


func _physics_process(delta: float) -> void:
    if right_ctrl.get_has_tracking_data():
        snap_turn(right_ctrl.get_vector2("thumbstick"))
    else:
        _turn_armed = true
    if left_ctrl.get_has_tracking_data():
        move_stick(left_ctrl.get_vector2("thumbstick"), delta)


func move_stick(stick: Vector2, delta: float) -> void:
    if stick.length() < deadzone or stick.is_zero_approx():
        return
    # Pomijamy pochylenie głowy, żeby ruch pozostał poziomy.
    var forward := -xr_camera.global_basis.z
    forward.y = 0.0
    if forward.length_squared() < 0.0001:
        # Patrząc pionowo, kierunek poziomy odzyskujemy z osi prawej.
        forward = Vector3.UP.cross(xr_camera.global_basis.x)
    forward = forward.normalized()
    var right := forward.cross(Vector3.UP)
    # Godot 4.3 WebXR już zamienia axes[3] na -axes[3]. W przód to +Y.
    var direction := forward * stick.y + right * stick.x
    var step := direction.normalized() * move_speed * delta
    if can_stand_at(xr_camera.global_position + step):
        global_translate(step)


func snap_turn(stick: Vector2) -> void:
    if stick.length() <= neutral_threshold:
        _turn_armed = true
    if not _turn_armed or absf(stick.x) < turn_threshold:
        return
    _turn_armed = false
    # Obracamy układ wokół głowy, także gdy gracz odszedł od środka.
    var head := xr_camera.global_position
    var angle := -signf(stick.x) * deg_to_rad(snap_degrees)
    var next := global_transform
    next.basis = next.basis.rotated(Vector3.UP, angle)
    next.origin = head + (next.origin - head).rotated(Vector3.UP, angle)
    global_transform = next


# Zarówno chodzenie, jak i teleport wymagają miejsca na całe ciało.
func can_stand_at(target: Vector3) -> bool:
    var bounds := (floor_shape.shape as BoxShape3D).size * 0.5
    var local := floor_shape.to_local(target)
    if absf(local.x) > bounds.x - RADIUS or absf(local.z) > bounds.z - RADIUS:
        return false
    var center := Vector3(target.x, floor_shape.global_position.y + bounds.y + 1.0, target.z)
    _clearance.transform = Transform3D(Basis.IDENTITY, center)
    return get_world_3d().direct_space_state.intersect_shape(_clearance, 1).is_empty()
