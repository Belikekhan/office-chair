Lattice Office Sampler v1.0
by Lattice Assets

A free taste of the Lattice Modern Office Kit: a mug, a desk mat, a wall, a carpet floor tile and an LED ceiling panel.

FOLDERS
  GLB/        glTF 2.0 binary, PBR metal/roughness, textures embedded. The easiest way in.
  OBJ/        OBJ + MTL, pointing at ../Textures.
  Textures/   PNG maps: colour, normal (_normal_gl OpenGL / Unity / Godot, _normal_dx Unreal), ORM (R occlusion,
              G roughness, B metallic), Unity URP metallic-smoothness, Unity HDRP mask map.
  Asset_List.md  size, triangle count, materials and pivot of every asset.

SCALE, AXES AND PIVOTS
  1 unit = 1 metre, Y up, the front of each asset faces +Z (glTF convention).
  Props stand on their pivot at the bottom centre.
  Building pieces snap to a 600 mm grid; floor to ceiling is 2.7 m:
    walls, glass walls and window walls run along +X from a pivot on the grid line, centred on it;
    floors have their pivot at a corner with the walking surface at the pivot;
    ceiling pieces have their pivot at a corner with the ceiling face at the pivot, so place them at Y = 2.7;
    wall posts, glass posts and columns sit on a grid point (posts go at L corners and free wall ends);
    surface lights hang below their mounting point.
  Doors turn on their hinge axis: door_wood_900 goes at X = 0.152 in wall_door_1200, glass_door_leaf_900 at
  X = 0.152 in glass_door_1200. The office chair's pivot is on its swivel axis and its "seat" child node turns.

MATERIALS
  Glass blends with alpha (clear 0.18, tinted 0.32, frosted 0.78). Light diffusers, tubes, the monitor screen and
  the small LEDs are emissive: pair them with real lights in your engine. Tiling textures are world-scale.

ENGINES
  Unity: import the OBJ files (or the GLB files with the glTFast package). Mark *_normal_gl as Normal Map; use
  *_metallic_smoothness in URP Lit or *_mask_hdrp in HDRP Lit. Unreal: import GLB or OBJ, use *_normal_dx and *_orm.
  Godot, Blender, three.js and Babylon.js read the GLB files directly.
  No LODs or colliders are included; triangle counts are in Asset_List.md and simple boxes suit most colliders.

HOW THIS PACK WAS MADE
  Every model is a parametric CAD model built in Python (build123d) by scripts written with an AI coding
  assistant, and every texture is generated procedurally by code. No text-to-3D, image-generation or photo-scan
  models were used. All GLB files pass the Khronos glTF Validator with 0 errors and 0 warnings.

LICENCE
  Marketplace purchases: that marketplace's standard licence. Direct purchases: LICENSE.txt.
  Third-party notices: Third-Party_Notices.txt.
