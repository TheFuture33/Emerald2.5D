class_name PixelMeshBuilder
extends RefCounted

static func vertex_material() -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = 1.0
    return mat

static func _opaque(image: Image, x: int, y: int, threshold: float) -> bool:
    if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
        return false
    return image.get_pixel(x, y).a > threshold

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
    st.set_color(color)
    st.add_vertex(a)
    st.set_color(color)
    st.add_vertex(b)
    st.set_color(color)
    st.add_vertex(c)
    st.set_color(color)
    st.add_vertex(a)
    st.set_color(color)
    st.add_vertex(c)
    st.set_color(color)
    st.add_vertex(d)
static func extruded_panel(image: Image, pixel_x: float, pixel_y: float, depth: float, threshold: float = 0.05) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var w := image.get_width()
    var h := image.get_height()
    var half_w := float(w) * pixel_x * 0.5
    var front_z := depth * 0.5
    var back_z := -depth * 0.5
    for py in h:
        for px in w:
            if not _opaque(image, px, py, threshold):
                continue
            var color := image.get_pixel(px, py)
            var x0 := float(px) * pixel_x - half_w
            var x1 := x0 + pixel_x
            var y0 := float(h - py - 1) * pixel_y
            var y1 := y0 + pixel_y
            _quad(st, Vector3(x0,y0,front_z), Vector3(x1,y0,front_z), Vector3(x1,y1,front_z), Vector3(x0,y1,front_z), color)
            var back := color.darkened(0.10)
            _quad(st, Vector3(x1,y0,back_z), Vector3(x0,y0,back_z), Vector3(x0,y1,back_z), Vector3(x1,y1,back_z), back)
            _panel_sides(st, image, px, py, x0, x1, y0, y1, front_z, back_z, color, threshold)
    var mesh := st.commit()
    if mesh.get_surface_count() > 0:
        mesh.surface_set_material(0, vertex_material())
    return mesh
static func _panel_sides(st: SurfaceTool, image: Image, px: int, py: int, x0: float, x1: float, y0: float, y1: float, front_z: float, back_z: float, color: Color, threshold: float) -> void:
    var side := color.darkened(0.22)
    if not _opaque(image, px - 1, py, threshold):
        _quad(st, Vector3(x0,y0,back_z), Vector3(x0,y0,front_z), Vector3(x0,y1,front_z), Vector3(x0,y1,back_z), side)
    if not _opaque(image, px + 1, py, threshold):
        _quad(st, Vector3(x1,y0,front_z), Vector3(x1,y0,back_z), Vector3(x1,y1,back_z), Vector3(x1,y1,front_z), side)
    if not _opaque(image, px, py - 1, threshold):
        _quad(st, Vector3(x0,y1,front_z), Vector3(x1,y1,front_z), Vector3(x1,y1,back_z), Vector3(x0,y1,back_z), side.lightened(0.05))
    if not _opaque(image, px, py + 1, threshold):
        _quad(st, Vector3(x0,y0,back_z), Vector3(x1,y0,back_z), Vector3(x1,y0,front_z), Vector3(x0,y0,front_z), side.darkened(0.08))
static func gable_roof(image: Image, world_width: float, world_depth: float, pitch: float, thickness: float = 0.06) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var w := image.get_width()
    var h := image.get_height()
    var sx := world_width / float(w)
    var sz := world_depth / float(h)
    var half_w := world_width * 0.5
    var half_d := world_depth * 0.5
    for py in h:
        for px in w:
            var color := image.get_pixel(px, py)
            if color.a <= 0.01:
                continue
            var x0 := float(px) * sx - half_w
            var x1 := x0 + sx
            var z0 := float(py) * sz - half_d
            var z1 := z0 + sz
            var y0 := _roof_h(z0, half_d, pitch)
            var y1 := _roof_h(z1, half_d, pitch)
            _quad(st, Vector3(x0,y0,z0), Vector3(x1,y0,z0), Vector3(x1,y1,z1), Vector3(x0,y1,z1), color)
            var edge := color.darkened(0.18)
            if px == 0:
                _quad(st, Vector3(x0,y0-thickness,z0), Vector3(x0,y0,z0), Vector3(x0,y1,z1), Vector3(x0,y1-thickness,z1), edge)
            if px == w - 1:
                _quad(st, Vector3(x1,y0,z0), Vector3(x1,y0-thickness,z0), Vector3(x1,y1-thickness,z1), Vector3(x1,y1,z1), edge)
            if py == 0:
                _quad(st, Vector3(x0,y0-thickness,z0), Vector3(x1,y0-thickness,z0), Vector3(x1,y0,z0), Vector3(x0,y0,z0), edge.darkened(0.05))
            if py == h - 1:
                _quad(st, Vector3(x0,y1,z1), Vector3(x1,y1,z1), Vector3(x1,y1-thickness,z1), Vector3(x0,y1-thickness,z1), edge)
    var mesh := st.commit()
    if mesh.get_surface_count() > 0:
        mesh.surface_set_material(0, vertex_material())
    return mesh

static func _roof_h(z: float, half_depth: float, pitch: float) -> float:
    if half_depth <= 0.0001:
        return pitch
    return pitch * (1.0 - clamp(abs(z) / half_depth, 0.0, 1.0))
static func voxel_heightfield(image: Image, world_size: float, base_height: float, extra_height: float, threshold: float = 0.05) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var w := image.get_width()
    var h := image.get_height()
    var sx := world_size / float(w)
    var sz := world_size / float(h)
    var half := world_size * 0.5
    for py in h:
        for px in w:
            if not _opaque(image, px, py, threshold):
                continue
            var color := image.get_pixel(px, py)
            var top_y := _canopy_height(px, py, w, h, base_height, extra_height)
            var x0 := float(px) * sx - half
            var x1 := x0 + sx
            var z0 := float(py) * sz - half
            var z1 := z0 + sz
            _quad(st, Vector3(x0,top_y,z0), Vector3(x1,top_y,z0), Vector3(x1,top_y,z1), Vector3(x0,top_y,z1), color)
            _heightfield_sides(st, image, px, py, x0, x1, z0, z1, top_y, base_height, extra_height, color, threshold)
    var mesh := st.commit()
    if mesh.get_surface_count() > 0:
        mesh.surface_set_material(0, vertex_material())
    return mesh
static func _canopy_height(px: int, py: int, w: int, h: int, base_height: float, extra_height: float) -> float:
    var nx := (float(px) + 0.5) / float(w) * 2.0 - 1.0
    var ny := (float(py) + 0.5) / float(h) * 2.0 - 1.0
    var dome: float = clamp(1.0 - sqrt(nx * nx + ny * ny), 0.0, 1.0)
    return base_height + extra_height * (0.35 + 0.65 * dome)

static func _neighbor_height(image: Image, px: int, py: int, base_height: float, extra_height: float, threshold: float) -> float:
    if not _opaque(image, px, py, threshold):
        return base_height * 0.55
    return _canopy_height(px, py, image.get_width(), image.get_height(), base_height, extra_height)

static func _heightfield_sides(st: SurfaceTool, image: Image, px: int, py: int, x0: float, x1: float, z0: float, z1: float, top_y: float, base_height: float, extra_height: float, color: Color, threshold: float) -> void:
    var side := color.darkened(0.24)
    var left_h := _neighbor_height(image, px - 1, py, base_height, extra_height, threshold)
    var right_h := _neighbor_height(image, px + 1, py, base_height, extra_height, threshold)
    var north_h := _neighbor_height(image, px, py - 1, base_height, extra_height, threshold)
    var south_h := _neighbor_height(image, px, py + 1, base_height, extra_height, threshold)
    if top_y > left_h + 0.001:
        _quad(st, Vector3(x0,left_h,z1), Vector3(x0,left_h,z0), Vector3(x0,top_y,z0), Vector3(x0,top_y,z1), side)
    if top_y > right_h + 0.001:
        _quad(st, Vector3(x1,right_h,z0), Vector3(x1,right_h,z1), Vector3(x1,top_y,z1), Vector3(x1,top_y,z0), side)
    if top_y > north_h + 0.001:
        _quad(st, Vector3(x1,north_h,z0), Vector3(x0,north_h,z0), Vector3(x0,top_y,z0), Vector3(x1,top_y,z0), side.lightened(0.04))
    if top_y > south_h + 0.001:
        _quad(st, Vector3(x0,south_h,z1), Vector3(x1,south_h,z1), Vector3(x1,top_y,z1), Vector3(x0,top_y,z1), side.darkened(0.06))
static func smooth_heightfield(image: Image, world_size: float, base_height: float, extra_height: float, threshold: float = 0.05) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var w: int = image.get_width()
    var h: int = image.get_height()
    var sx: float = world_size / float(w)
    var sz: float = world_size / float(h)
    var half: float = world_size * 0.5
    var bottom: float = base_height * 1.18
    for py in h:
        for px in w:
            if not _opaque(image,px,py,threshold):
                continue
            var color: Color = image.get_pixel(px,py)
            var x0: float = float(px) * sx - half
            var x1: float = x0 + sx
            var z0: float = float(py) * sz - half
            var z1: float = z0 + sz
            var h00: float = _smooth_h(px,py,w,h,base_height,extra_height)
            var h10: float = _smooth_h(px+1,py,w,h,base_height,extra_height)
            var h11: float = _smooth_h(px+1,py+1,w,h,base_height,extra_height)
            var h01: float = _smooth_h(px,py+1,w,h,base_height,extra_height)
            _quad(st,Vector3(x0,h00,z0),Vector3(x1,h10,z0),Vector3(x1,h11,z1),Vector3(x0,h01,z1),color)
            var side: Color = color.darkened(0.48)
            if not _opaque(image,px-1,py,threshold):
                _quad(st,Vector3(x0,bottom,z1),Vector3(x0,bottom,z0),Vector3(x0,h00,z0),Vector3(x0,h01,z1),side)
            if not _opaque(image,px+1,py,threshold):
                _quad(st,Vector3(x1,bottom,z0),Vector3(x1,bottom,z1),Vector3(x1,h11,z1),Vector3(x1,h10,z0),side)
            if not _opaque(image,px,py-1,threshold):
                _quad(st,Vector3(x1,bottom,z0),Vector3(x0,bottom,z0),Vector3(x0,h00,z0),Vector3(x1,h10,z0),side.lightened(0.04))
            if not _opaque(image,px,py+1,threshold):
                _quad(st,Vector3(x0,bottom,z1),Vector3(x1,bottom,z1),Vector3(x1,h11,z1),Vector3(x0,h01,z1),side.darkened(0.05))
    var mesh := st.commit()
    if mesh.get_surface_count() > 0:
        mesh.surface_set_material(0,vertex_material())
    return mesh

static func _smooth_h(px: int, py: int, w: int, h: int, base_height: float, extra_height: float) -> float:
    var nx: float = float(px) / float(w) * 2.0 - 1.0
    var ny: float = float(py) / float(h) * 2.0 - 1.0
    var dome: float = clamp(1.0 - sqrt(nx*nx + ny*ny),0.0,1.0)
    return base_height + extra_height * (0.28 + 0.72 * dome)
static func silhouette_heightfield_rect(image: Image, world_width: float, world_depth: float, base_height: float, extra_height: float, radius: int = 5, threshold: float = 0.05) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var w: int = image.get_width()
    var h: int = image.get_height()
    var sx: float = world_width / float(w)
    var sz: float = world_depth / float(h)
    var half_w: float = world_width * 0.5
    var half_d: float = world_depth * 0.5
    var bottom: float = base_height * 0.95
    for py in h:
        for px in w:
            if not _opaque(image,px,py,threshold):
                continue
            var color: Color = image.get_pixel(px,py)
            var x0: float = float(px) * sx - half_w
            var x1: float = x0 + sx
            var z0: float = float(py) * sz - half_d
            var z1: float = z0 + sz
            var h00: float = _sil_vertex_height(image,px,py,base_height,extra_height,radius,threshold)
            var h10: float = _sil_vertex_height(image,px+1,py,base_height,extra_height,radius,threshold)
            var h11: float = _sil_vertex_height(image,px+1,py+1,base_height,extra_height,radius,threshold)
            var h01: float = _sil_vertex_height(image,px,py+1,base_height,extra_height,radius,threshold)
            _quad(st,Vector3(x0,h00,z0),Vector3(x1,h10,z0),Vector3(x1,h11,z1),Vector3(x0,h01,z1),color)
            var side: Color = color.darkened(0.50).lerp(Color(0.08,0.24,0.09),0.55)
            if not _opaque(image,px-1,py,threshold):
                _quad(st,Vector3(x0,bottom,z1),Vector3(x0,bottom,z0),Vector3(x0,h00,z0),Vector3(x0,h01,z1),side)
            if not _opaque(image,px+1,py,threshold):
                _quad(st,Vector3(x1,bottom,z0),Vector3(x1,bottom,z1),Vector3(x1,h11,z1),Vector3(x1,h10,z0),side)
            if not _opaque(image,px,py-1,threshold):
                _quad(st,Vector3(x1,bottom,z0),Vector3(x0,bottom,z0),Vector3(x0,h00,z0),Vector3(x1,h10,z0),side.lightened(0.04))
            if not _opaque(image,px,py+1,threshold):
                _quad(st,Vector3(x0,bottom,z1),Vector3(x1,bottom,z1),Vector3(x1,h11,z1),Vector3(x0,h01,z1),side.darkened(0.05))
    var mesh := st.commit()
    if mesh.get_surface_count() > 0:
        mesh.surface_set_material(0,vertex_material())
    return mesh

static func _sil_vertex_height(image: Image, vx: int, vy: int, base_height: float, extra_height: float, radius: int, threshold: float) -> float:
    var total: float = 0.0
    var count: int = 0
    for oy in [-1,0]:
        for ox in [-1,0]:
            var px: int = vx + ox
            var py: int = vy + oy
            if _opaque(image,px,py,threshold):
                total += _sil_pixel_height(image,px,py,base_height,extra_height,radius,threshold)
                count += 1
    if count == 0:
        return base_height
    return total / float(count)
static func _sil_pixel_height(image: Image, px: int, py: int, base_height: float, extra_height: float, radius: int, threshold: float) -> float:
    var depth: int = radius
    for d in range(1,radius + 1):
        var edge: bool = false
        for dir in [Vector2i(-d,0),Vector2i(d,0),Vector2i(0,-d),Vector2i(0,d),Vector2i(-d,-d),Vector2i(d,-d),Vector2i(-d,d),Vector2i(d,d)]:
            if not _opaque(image,px + dir.x,py + dir.y,threshold):
                edge = true
                break
        if edge:
            depth = d - 1
            break
    var t: float = clamp(float(depth) / float(maxi(radius,1)),0.0,1.0)
    return base_height + extra_height * (0.30 + 0.70 * t)
