# Emerald2.5D Render Foundation

Status: LOCKED after checkpoint 02

## Camera
- Projection: orthographic.
- Pitch: 47 degrees above the ground plane.
- Yaw: 0 degrees.
- Gameplay camera does not orbit.
- World north/south/east/west remains screen-aligned.
- Foundation orthographic size: 9.2 at 1280x720 (16:9).

## Scale
- One original 16x16 metatile = 1.0 world unit.
- One original sprite pixel = 1/16 world unit.
- Brendan frame = 16x32 px = 1x2 world units.
- Brendan is the human scale anchor for every future asset.

## Hybrid rendering rule
- Original character sprites preserve their native proportions.
- Sprite visuals face the fixed camera; gameplay bodies never need to rotate for this.
- Hero 3D assets remain fully world-space and receive real lighting/shadows.
- We do not rotate the whole map merely to expose object side faces.
- 3D depth must come from authored geometry, materials, overhangs and light.

## Projection compensation addendum
Hero House exposed a hybrid-rendering consequence that is now part of the foundation: camera-facing source sprites preserve full screen-space height, while world-space Y projects by cos(47 degrees), about 0.682.

When a 3D asset must match an intended sprite-relative apparent height, author its world-space vertical dimension at approximately 1.466x that intended screen-relative height. Ground X/Z scale and the fixed camera do not change.
