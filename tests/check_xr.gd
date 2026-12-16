extends SceneTree

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)


func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    var scene := load("res://main.tscn").instantiate() as Node3D
    root.add_child(scene)
    await physics_frame
    await physics_frame
    var rig = scene.get_node("XROrigin3D")
    var camera: XRCamera3D = rig.xr_camera
    check(scene.has_method("_webxr_session_started"), "WebXR script loaded")
    check(scene.get_node("CanvasLayer/Button").pressed.is_connected(scene._on_button_pressed), "Enter VR")
    for side in ["Left", "Right"]:
        var controller = rig.get_node(side + "Controller")
        check(controller.tracker == side.to_lower() + "_hand", side + " tracker")
        var wrist = controller.get_node("Hand" + side + "Root")
        var hand = wrist.find_children("*", "MeshInstance3D", true, false)[0]
        var bounds: AABB = hand.get_aabb()
        check(wrist.transform == Transform3D.IDENTITY and hand.global_transform.is_equal_approx(
            controller.global_transform), side + " wrist pivot")
        check(bounds.position.z < -0.18 and bounds.position.z > -0.20, side + " scale and direction")
        check((bounds.get_center().x > 0) == (side == "Left"), side + " medial thumb")
    for key in ["Box1", "Box2", "Column"]:
        var prop = scene.get_node("Level/" + key)
        var shape = prop.get_node("StaticBody3D/CollisionShape3D").shape
        var dims: Vector3 = prop.get_aabb().size
        check(is_equal_approx(prop.position.y, dims.y/2), key + " sits on the floor")
        if key == "Column":
            check(is_equal_approx(shape.radius*2, dims.x) and is_equal_approx(shape.height, dims.y), key)
        else:
            check(shape.size.is_equal_approx(dims), key)

    camera.position = Vector3(0.43, 1.65, -0.28)
    rig.move_stick(Vector2(0.05, 0.1), 0.2)
    check(rig.position.is_zero_approx(), "Deadzone")
    for pitch in [-90, -57, 0, 68, 90]:
        camera.rotation_degrees = Vector3(pitch, 0, 0)
        for stick in [Vector2(0, 0.2), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 0)]:
            rig.position = Vector3.ZERO
            rig.move_stick(stick, 0.2)
            var expected := Vector3(stick.x, 0, -stick.y).normalized() * 0.5
            check(rig.position.is_equal_approx(expected), "XZ speed, pitch %d stick %s" % [pitch,stick])
    rig.position = Vector3.ZERO
    camera.rotation_degrees = Vector3(35, -90, 12)
    rig.move_stick(Vector2(0, 1), 0.1)
    check(rig.position.is_equal_approx(Vector3(0.25, 0, 0)), "View-relative heading")
    var pivot := camera.global_position
    rig.snap_turn(Vector2(0.5, 0))
    check(is_zero_approx(rig.rotation.y), "No turn below threshold")
    rig.snap_turn(Vector2(1, 0))
    check(is_equal_approx(rig.rotation_degrees.y, -30.0), "Right turn")
    check(pivot.is_equal_approx(camera.global_position), "Head pivot with room-scale offset")
    for v in [Vector2(1,0), Vector2(0,1), Vector2(-1,0)]:
        rig.snap_turn(v)
        check(is_equal_approx(rig.rotation_degrees.y, -30.0), "One turn until neutral")
    rig.snap_turn(Vector2(0.05, 0))
    rig.snap_turn(Vector2(-1, 0))
    check(is_zero_approx(rig.rotation.y) and pivot.is_equal_approx(camera.global_position), "Return left")
    check(not rig.can_stand_at(Vector3(-2.2,0,-3.8)), "Blocked by crate")
    check(not rig.can_stand_at(Vector3(9.93,0,0)), "Floor edge")
    check(rig.can_stand_at(Vector3(0,0,-7)), "Clear beneath arch")
    print("XR checks: %d / %d passed" % [checks-failures,checks])
    quit(1 if failures else 0)
