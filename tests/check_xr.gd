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

    check(not rig.visible and scene.get_node("Preview").current, "Preview camera outside VR")
    check(scene.get_node("Level/Floor").is_in_group("teleport_floor"), "Floor allowlist")
    check(get_nodes_in_group("teleport_floor").size() == 1, "Only the floor is a teleport surface")
    for hz in [30, 60, 90]:
        rig.position = Vector3.ZERO
        for frame in range(hz):
            rig.move_stick(Vector2(0, 0.3), 1.0 / hz)
        check(rig.position.is_equal_approx(Vector3(0,0,-2.5)), "Constant speed at %d Hz" % hz)
    rig.position = Vector3.ZERO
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
    check(rig.can_stand_at(Vector3(0,0,-5)), "Clear approach to column")
    rig.transform = Transform3D.IDENTITY
    camera.rotation = Vector3.ZERO
    var right = rig.right_ctrl
    check(right.button_pressed.is_connected(right._on_button_pressed), "Right button connected")
    check(right.ray.enabled and right.ray.target_position == Vector3(0,0,-10), "Local ray -Z")
    var source := FakeWebXR.new()
    scene.webxr_interface = source
    for side in ["left_hand", "right_hand"]:
        var tracker := XRControllerTracker.new()
        tracker.name = side
        XRServer.add_tracker(tracker)
        source.trackers.append(tracker)
    var right_tracker: XRControllerTracker = source.trackers[1]
    var left_tracker: XRControllerTracker = source.trackers[0]
    var pose := Transform3D(Basis(Vector3.RIGHT, -PI/2), Vector3(0,1.3,-2))
    right_tracker.set_pose("default", pose, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
    left_tracker.set_pose("default", Transform3D.IDENTITY, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
    check(right.get_has_tracking_data(), "Synthetic tracking")
    check(right.visible and rig.left_ctrl.visible, "Show both tracked hands")
    left_tracker.set_input("thumbstick", Vector2(0,1))
    rig._physics_process(0.1)
    check(rig.position.is_equal_approx(Vector3(0,0,-0.25)), "Left controller drives movement")
    left_tracker.set_input("thumbstick", Vector2.ZERO)
    right_tracker.set_input("thumbstick", Vector2(1,0))
    rig._physics_process(0.1)
    check(is_equal_approx(rig.rotation_degrees.y,-30), "Right controller drives turn")
    right_tracker.set_input("thumbstick", Vector2.ZERO)
    rig._physics_process(0.1)
    right._physics_process(0)
    check(right.marker.visible and right.beam.visible, "Marker shown while aiming")
    var goal: Vector3 = right.ray.get_collision_point()
    check(absf(goal.y) < 0.001 and goal.distance_to(right.marker.global_position) < 0.02, "Floor hit")
    var before: Transform3D = rig.global_transform
    scene._webxr_on_select(0)
    right._physics_process(0)
    check(rig.global_transform == before, "Left select ignored")
    scene._webxr_on_select(1)
    right._physics_process(0)
    check(camera.global_position.is_equal_approx(Vector3(goal.x,1.65,goal.z)), "Right select offsets head")
    check(rig.global_basis.is_equal_approx(before.basis) and is_zero_approx(rig.position.y), "Yaw and Y preserved")
    before = rig.global_transform
    right._physics_process(0)
    check(rig.global_transform == before, "One jump per select")
    rig.transform = Transform3D.IDENTITY
    camera.position = Vector3(-0.2,1.12,0.6)
    right_tracker.set_input("trigger_click", true)
    right._physics_process(0)
    check(camera.global_position.is_equal_approx(Vector3(0,1.12,-2)), "Trigger signal and seated offset")
    right_tracker.set_input("trigger_click", false)
    rig.transform = Transform3D.IDENTITY
    for origin in [Vector3(-2.2,2,-3.8), Vector3(1.8,2,-2.7), Vector3(0,4,-7),
            Vector3(0.55,2,-7), Vector3(-1.6,2,-3.8), Vector3(0,2,9.95), Vector3(0,2,11)]:
        pose.origin = origin
        right_tracker.set_pose("default", pose, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
        right._physics_process(0)
        check(not right.marker.visible, "Invalid marker at %s" % origin)
        right.button_pressed.emit("trigger_click")
        right._physics_process(0)
        check(rig.transform == Transform3D.IDENTITY, "Rejected teleport at %s" % origin)
    pose = Transform3D(Basis(Vector3.RIGHT, PI/2), Vector3(0,-1,-2))
    right_tracker.set_pose("default", pose, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
    right._physics_process(0)
    check(right.ray.is_colliding() and not right.marker.visible, "Underside of floor denied")
    # A descending ray hits the side of a box first, with valid floor behind.
    pose = Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(-2.2,1.4,-1.0))
    right_tracker.set_pose("default", pose, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
    right._physics_process(0)
    check(right.ray.is_colliding() and not right.marker.visible, "No teleport through obstacles")
    right.request_teleport()
    for tracker in source.trackers:
        XRServer.remove_tracker(tracker)
    right._physics_process(0)
    check(not right.marker.visible and not right.get_has_tracking_data(), "Tracking lost")
    check(not right.visible and not rig.left_ctrl.visible, "No phantom hands after loss of tracking")
    check(rig.position.is_zero_approx(), "No delayed teleport after losing tracking")
    scene.webxr_interface = null
    print("XR checks: %d / %d passed" % [checks-failures,checks])
    quit(1 if failures else 0)


class FakeWebXR:
    var trackers: Array[XRControllerTracker] = []

    func get_input_source_tracker(id: int) -> XRControllerTracker:
        return trackers[id]
