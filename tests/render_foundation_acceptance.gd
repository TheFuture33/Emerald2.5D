extends SceneTree

var failed := false

func _init() -> void:
    var packed := load("res://scenes/foundation_stage.tscn") as PackedScene
    var stage := packed.instantiate()
    root.add_child(stage)
    await process_frame

    _check("scene loads", stage != null)
    _check("pitch locked to 47", is_equal_approx(float(stage.get("camera_pitch")), 47.0))
    _check("yaw locked to 0", is_equal_approx(float(stage.get("camera_yaw")), 0.0))
    _check("ortho size locked", is_equal_approx(float(stage.get("ortho_size")), 9.2))

    var camera := stage.find_child("FoundationCamera", true, false) as Camera3D
    var brendan := stage.find_child("OriginalBrendan", true, false) as Sprite3D
    _check("orthographic camera exists", camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
    _check("Brendan reference exists", brendan != null)
    if brendan != null:
        _check("Brendan keeps 1/16 pixel scale", is_equal_approx(brendan.pixel_size, 1.0 / 16.0))
        _check("sprite faces fixed camera", brendan.billboard == BaseMaterial3D.BILLBOARD_ENABLED)

    _check("house proxy exists", stage.find_child("HouseScaleProxy", true, false) != null)
    _check("tree proxy exists", stage.find_child("TreeScaleProxy", true, false) != null)
    _check("sign proxy exists", stage.find_child("SignScaleProxy", true, false) != null)

    print("RENDER_FOUNDATION=FAIL" if failed else "RENDER_FOUNDATION=PASS")
    quit(1 if failed else 0)

func _check(label: String, condition: bool) -> void:
    print(label + "=" + ("PASS" if condition else "FAIL"))
    if not condition:
        failed = true
