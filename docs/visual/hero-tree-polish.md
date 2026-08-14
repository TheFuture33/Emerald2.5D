# Hero Tree Polish

This milestone replaces the simple Hero Tree presentation with a richer stylized Hoenn tree built directly in Godot.

## Foundation kept fixed
- Orthographic camera remains 47 degree pitch, 0 degree yaw, size 9.2.
- Brendan remains the fixed sprite-scale reference.
- Tree root keeps the 1.466 vertical compensation rule.

## New tree construction
- Three-stage tapered trunk with visible major branches and root flare.
- Dark volumetric inner canopy provides mass and contact shadow.
- 520 individual 3D leaf shapes are rendered through one MultiMesh leaf cloud.
- Leaf color varies deterministically by height and front/back depth.
- Upper leaves are warmer/lighter; rear and lower leaves remain darker.
- The canopy leaves branch windows so the underlying tree structure is readable.

## Rejected approaches
- Large stacked low-poly canopy lobes.
- Faceted custom meshes with dark triangular artifacts.
- A few large smooth sphere clusters that read as toy-like blobs.
- Oversized leaves that hid the branch architecture.
- Pointed star-shaped root flare.
