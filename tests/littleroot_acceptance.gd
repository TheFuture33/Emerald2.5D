extends SceneTree

var failures := 0

func _initialize() -> void:
    var packed := load("res://scenes/littleroot.tscn") as PackedScene
    _check(packed != null, "scene loads")
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate() as Node3D
    root.add_child(scene)
    _run.call_deferred(scene)

func _run(scene: Node3D) -> void:
    for i in 16:
        await physics_frame
    var camera := scene.get_node_or_null("FollowCamera") as Camera3D
    var player := scene.get_node_or_null("Player") as CharacterBody3D
    var sun := scene.get_node_or_null("SunLight") as DirectionalLight3D
    var apron := scene.get_node_or_null("TerrainApron") as MeshInstance3D
    var grass := scene.get_node_or_null("ShortGrassAccents") as MultiMeshInstance3D
    _check(camera != null, "fixed camera exists")
    _check(player != null, "player exists")
    _check(sun != null, "sun exists")
    _check(apron != null, "terrain apron exists")
    _check(grass != null, "short grass system exists")
    if camera != null:
        _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "camera is orthographic")
        _check(abs(camera.rotation_degrees.x + 55.0) < 0.01, "camera pitch locked")
        _check(abs(camera.rotation_degrees.y) < 0.001, "camera yaw locked")
    if player != null:
        _check(player.rotation.is_zero_approx(), "player body does not rotate")
        _check(player.get_node_or_null("BrendanPixelMesh") != null, "pixel player mesh exists")
        _check(player.get_node_or_null("PlayerShadow") != null, "player contact shadow exists")
    if sun != null:
        _check(sun.shadow_enabled, "daylight shadows enabled")
        _check(sun.shadow_opacity < 0.65, "daylight shadows stay soft")
    if grass != null and grass.multimesh != null:
        _check(grass.multimesh.instance_count > 0, "short grass is instanced")
    var foliage: Array = scene.get("foliage_nodes")
    var flowers: Array = scene.get("flower_wind_nodes")
    _check(foliage.size() > 200, "tree crown wind nodes registered")
    _check(flowers.size() == 15, "flower wind nodes registered")
    print("LITTLEROOT_ACCEPTANCE=%s" % ("PASS" if failures == 0 else "FAIL"))
    quit(0 if failures == 0 else 1)

func _check(value: bool, label: String) -> void:
    print("%s=%s" % [label, "PASS" if value else "FAIL"])
    if not value:
        failures += 1
