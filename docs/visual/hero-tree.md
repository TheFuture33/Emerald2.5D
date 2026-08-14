# Hero Tree

This milestone defines the first production-quality Hoenn tree language for Emerald2.5D.

## Foundation inherited
- Orthographic camera: 47 degree pitch, 0 degree yaw, size 9.2.
- Original Brendan sprite remains camera-facing and nearest-filtered.
- Tree geometry remains true world-space 3D and receives real light/shadow.
- Tree root applies the locked 1.466 vertical compensation.

## Silhouette rules
- Compact Hoenn canopy, not a generic sphere or low-poly ball.
- Mid-crown is the widest region; crown tapers upward and toward the trunk.
- Dark underside is smaller than the main canopy and stays visually behind it.
- Front canopy lobes provide depth without becoming billboard cards.
- Trunk remains visible, tapered, and subordinate to the canopy.
## Material rules
- Foliage uses authored 16x16 pixel motifs with nearest filtering.
- Upper lobes are lighter; front lobes use a controlled midtone; underside is dark.
- No photographic leaf texture, noisy micro-detail, or neon green.
- Bark is restrained and pixel-authored rather than checker-striped.
- Soil patch is deliberately small so the tree does not read as a pedestal prop.

## Geometry rules
- Canopy lobes use custom convex multi-ring meshes, not SphereMesh primitives.
- Lobes are lightly tilted in world space for the fixed camera; they are not billboards.
- Future tree variants should vary lobe placement/scale while preserving this language.
- Shadows and canopy depth must remain readable in a still frame before wind is added.

## Rejected passes
V1-V6 were rejected for blob/plate/umbrella silhouettes, excessive green, long trunk exposure,
and overly visible underside bands. V7 established the accepted silhouette; the compensated
final pass became checkpoint 05 after structural normalization.
