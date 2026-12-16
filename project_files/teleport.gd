extends XRController3D

@onready var ray: RayCast3D = $TeleportRay
@onready var marker: MeshInstance3D = $TeleportMarker
@onready var beam: MeshInstance3D = $Beam
const Locomotion = preload("res://locomotion.gd")
@onready var xr_origin := get_parent() as Locomotion
@onready var xr_camera: XRCamera3D = $"../XRCamera3D"

var _requested := false


func _ready() -> void:
    button_pressed.connect(_on_button_pressed)
    _hide_target()


func _on_button_pressed(button: String) -> void:
    # W WebXR liczymy wyłącznie select (po puszczeniu spustu), bez drugiego
    # skoku z trigger_click. Poza WebXR obsłuż również kontroler testowy.
    if button == "trigger_click" and not get_viewport().use_xr:
        request_teleport()


func request_teleport() -> void:
    # Zdarzenia przeglądarki mogą nadejść między krokami fizyki.
    _requested = get_has_tracking_data()


func _physics_process(_delta: float) -> void:
    if not get_has_tracking_data():
        _requested = false
        _hide_target()
        return
    ray.force_raycast_update()
    if _requested:
        _requested = false
        teleport_now()
        _hide_target()
    elif _valid_target():
        var target := ray.get_collision_point()
        marker.global_position = target + Vector3.UP * 0.016
        marker.visible = true
        var distance := global_position.distance_to(target)
        var start := 0.19
        beam.position.z = -(distance + start) / 2.0
        beam.scale.z = maxf(distance - start, 0.001)
        beam.visible = distance > start
    else:
        _hide_target()


func _hide_target() -> void:
    marker.visible = false
    beam.visible = false


func _valid_target() -> bool:
    # Pierwsze trafienie musi być podłożem. Nie celujemy przez skrzynie.
    if not ray.is_colliding() or ray.get_collision_normal().dot(Vector3.UP) < 0.99:
        return false
    var surface := ray.get_collider() as StaticBody3D
    return surface != null and surface.is_in_group("teleport_floor") \
        and xr_origin.can_stand_at(ray.get_collision_point())


func teleport_now() -> void:
    if not _valid_target():
        return
    var target := ray.get_collision_point()
    var cam_offset := xr_camera.global_position - xr_origin.global_position
    cam_offset.y = 0.0
    # Odejmujemy przesunięcie głowy w XZ, aby cel znalazł się pod oczami.
    xr_origin.global_position = Vector3(target.x, 0.0, target.z) - cam_offset
