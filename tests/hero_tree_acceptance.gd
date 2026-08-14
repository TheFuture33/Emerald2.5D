extends SceneTree

var failed := false

func _init() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    print(label + "=" + ("PASS" if condition else "FAIL"))
    if not condition:
        failed = true

func _run() -> void:
    var packed := load("res://scenes/hero_tree_stage.tscn") as PackedScene
    _check(packed != null, "scene loads")
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    await process_frame
    await process_frame

    var camera := scene.get_node_or_null("HeroTreeCamera") as Camera3D
    _check(camera != null, "camera exists")
    if camera != null:
        _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "camera orthographic")
        _check(abs(camera.size - 9.2) < 0.001, "ortho size locked")
        var target := Vector3(0.2, 1.75, -0.05)
        var pitch := rad_to_deg(atan2(camera.position.y - target.y, camera.position.z - target.z))
        _check(abs(pitch - 47.0) < 0.05, "camera pitch locked")
        _check(abs(camera.position.x - target.x) < 0.001, "camera yaw locked")

    var tree := scene.get_node_or_null("HeroTree") as Node3D
    _check(tree != null, "hero tree exists")
    if tree != null:
        _check(abs(tree.scale.y - 1.466) < 0.001, "vertical compensation root")
        _check(abs(float(tree.get_meta("vertical_compensation", 0.0)) - 1.466) < 0.001, "vertical compensation metadata")

    var trunk := scene.get_node_or_null("HeroTree/Trunk") as MeshInstance3D
    _check(trunk != null, "tree trunk exists")
    if trunk != null:
        var trunk_mesh := trunk.mesh as CylinderMesh
        _check(trunk_mesh != null, "trunk mesh valid")
        if trunk_mesh != null:
            _check(trunk_mesh.bottom_radius > trunk_mesh.top_radius, "trunk taper")

    var canopy_count := 0
    if tree != null:
        for child in tree.get_children():
            if child.name.begins_with("Canopy"):
                canopy_count += 1
    _check(canopy_count >= 10, "multi-layer canopy")
    var center := scene.get_node_or_null("HeroTree/CanopyCenter") as MeshInstance3D
    _check(center != null, "center canopy exists")
    if center != null:
        _check(center.mesh is ArrayMesh, "custom canopy mesh")
        var material := center.mesh.surface_get_material(0) as StandardMaterial3D
        _check(material != null, "foliage material exists")
        if material != null:
            _check(material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "nearest foliage filtering")

    _check(scene.get_node_or_null("HeroTree/CanopyUnderside") != null, "dark underside exists")
    _check(scene.get_node_or_null("HeroTree/CanopyCrown") != null, "light crown exists")
    _check(scene.get_node_or_null("HeroTree/CanopyFrontLeft") != null, "front canopy depth")

    var sprite := scene.get_node_or_null("BrendanScaleReference/OriginalBrendan") as Sprite3D
    _check(sprite != null, "Brendan reference")
    if sprite != null:
        _check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "sprite camera-facing")
        _check(abs(sprite.pixel_size - (1.0 / 16.0)) < 0.0001, "sprite source scale")

    print("HERO_TREE=" + ("PASS" if not failed else "FAIL"))
    scene.queue_free()
    quit(1 if failed else 0)
