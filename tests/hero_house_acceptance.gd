extends SceneTree

var failed := false

func _init() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    print(label + "=" + ("PASS" if condition else "FAIL"))
    if not condition:
        failed = true

func _run() -> void:
    var packed := load("res://scenes/hero_house_stage.tscn") as PackedScene
    _check(packed != null, "scene loads")
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    await process_frame
    await process_frame

    var camera := scene.get_node_or_null("HeroHouseCamera") as Camera3D
    _check(camera != null, "camera exists")
    if camera != null:
        _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "camera orthographic")
        _check(abs(camera.size - 9.2) < 0.001, "ortho size locked")

    var house := scene.get_node_or_null("HeroLittlerootHouse") as Node3D
    _check(house != null, "hero house exists")
    _check(scene.get_node_or_null("HeroLittlerootHouse/AuthoredRoofShell") != null, "continuous roof shell")
    _check(scene.get_node_or_null("HeroLittlerootHouse/WindowGlass") != null, "physical window")
    _check(scene.get_node_or_null("HeroLittlerootHouse/DoorSlab") != null, "physical door")
    _check(scene.get_node_or_null("HeroLittlerootHouse/FrontStoneStep") != null, "physical step")
    _check(scene.get_node_or_null("HeroLittlerootHouse/CornerInlayL") != null, "warm facade inlay")

    var wall := scene.get_node_or_null("HeroLittlerootHouse/WallMass") as MeshInstance3D
    var door := scene.get_node_or_null("HeroLittlerootHouse/DoorSlab") as MeshInstance3D
    _check(wall != null and (wall.mesh as BoxMesh).size.y > 3.2, "vertical wall compensation")
    _check(door != null and (door.mesh as BoxMesh).size.y > 2.5, "vertical door compensation")
    var sprite := scene.get_node_or_null("BrendanScaleReference/OriginalBrendan") as Sprite3D
    _check(sprite != null, "Brendan reference")
    if sprite != null:
        _check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "sprite camera-facing")
        _check(abs(sprite.pixel_size - (1.0 / 16.0)) < 0.0001, "sprite source scale")

    var roof := scene.get_node_or_null("HeroLittlerootHouse/AuthoredRoofShell") as MeshInstance3D
    _check(roof != null and roof.mesh != null, "roof mesh valid")
    if roof != null:
        var material := roof.material_override as StandardMaterial3D
        _check(material != null, "roof material")
        if material != null:
            _check(material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "nearest roof filtering")

    print("HERO_HOUSE=" + ("PASS" if not failed else "FAIL"))
    scene.queue_free()
    quit(1 if failed else 0)
