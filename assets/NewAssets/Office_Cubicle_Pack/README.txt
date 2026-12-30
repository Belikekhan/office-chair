Low Poly Office Cubicle Pack
============================

13 game-ready low poly 1980s / 1990s retro office cubicle props plus 1 ready-to-drop staged cubicle
workstation assembly — built to real-world metre scale with authentic vintage computer hardware,
interactive pivoted sub-parts, 3 LOD tiers, convex collision hulls and 5 swappable mood palettes.

WHAT IS INCLUDED
- Desk Computers & Peripherals (7):
  * CRT_Monitor_15in_Beige (rounded molded bezel, smooth curved 4:3 CRT tube, tilt-swivel saucer pedestal, OSD controls, cooling louvers & rear VGA/AC bay)
  * PC_Desktop_Horizontal (exact 0.145 m stackable height, 5.25" flip-latch & 3.5" floppy bays, MHz Turbo LED display, keylock, red power rocker & rear PSU fan/I-O panel)
  * PC_Tower_Mini_Beige (4x CD-ROM bay with headphone jack & volume wheel, 3.5" floppy bay, MHz display, keylock, cooling louvers & full rear panel)
  * Keyboard_Mechanical_Beige (full 101-key ANSI layout with individual sculpted trapezoidal keycaps, flush keywells & 3-LED lock plate)
  * Mouse_Ball_Beige (ergonomic 2-button beige ball mouse with underside tracking ball, retainer ring & Teflon glide pads)
  * Printer_DotMatrix (wide-carriage tractor-feed printer with translucent smoked-acrylic lid, visible 9-pin heatsink printhead & carriage rod, chrome paper bail, coaxial 8-flute platen knob, continuous green-bar sprocket-hole paper & rear 36-pin parallel port + DIP switch)
  * Phone_Office_PushButton (multi-line corporate desk phone with pivoted Handset child, smooth coiled cord, tilted LCD, 3x4 keypad & paper directory strip)
- Office Furniture & Modular Cubicle (6):
  * Desk_Office_Standard (1.50 x 0.75 x 0.75 m standard height with 3-drawer steel pedestal, modesty panel, cable grommet & open knee-well collision)
  * Chair_Swivel_90s (0.46 m seat height, 0.66 m armrests tucking cleanly under the desk, radially oriented 5-star casters & pivoted SwivelTop child)
  * Cabinet_File_4Drawer (seamless vertical steel cabinet with sliding Drawer_Top child filled with 7 tabbed manila folders & paper sheets)
  * Water_Cooler_5Gal (recessed dispensing alcove with hot/cold spigots, drip tray, side paper-cone cup dispenser, rear condenser grille & glossy 5-gallon water jug)
  * Cubicle_Wall_120 (exact 1.20 x 0.06 x 1.50 m light-tight modular partition panel with duplex power outlets)
  * Cubicle_Corner_Post (exact 0.06 x 0.06 x 1.50 m aluminum connector post for seamless L / T / X cubicle corners)
- Ready-to-Drop Assembly (1):
  * Assembly_Cubicle_Workstation (complete staged cubicle combining all 13 props with collision ready to drop in;
    its parts are named WS_<piece>, the water cooler stands in the aisle beside it)

HOW THE COLOUR & MATERIALS WORK
Every prop shares ONE compact 512 x 256 stylized gradient atlas (Office_Palette in Textures/), plus
dedicated scriptable material slots for CRT screens (Screen_CRT_Blue), glowing LEDs (LED_Power_Green,
LED_Drive_Amber), translucent smoked acrylic (Acrylic_Smoked) and the glossy water jug (Water_Jug_Blue).
Swap that one PNG to re-theme the entire office instantly across 5 included palettes:
  classic_beige_90s, warm_wood_80s, liminal_fluorescent, noir_detective, y2k_corporate

SCALE, INTERACTIVE PARTS, LODS & COLLISION
- Real-world metre scale (1 BU = 1 m): 0.75 m desk height, 0.46 m chair seat, 1.20 m cubicle grid.
- Interactive child meshes with clean local pivots:
  * Phone_Office_PushButton_Handset (lift & rotate handset off cradle)
  * Chair_Swivel_90s_SwivelTop (rotate seat/backrest independently on Z axis)
  * Cabinet_File_4Drawer_Drawer_Top (slide along -Y up to 0.30 m to open folders; it has its own collision
    hull, parented to the drawer, so the hull travels with it)
- Animation clips in the glTF/GLB files and the .blend (NLA tracks, 24 fps):
  File_Drawer_Open (0.30 m slide, frames 0-24) and Chair_Swivel_Left_Right (35 degrees each way, loops,
  frames 0-48).
- 3 LOD tiers across all 13 unique props: 15,120 tris (LOD0) -> 8,334 tris (LOD1) -> 4,264 tris (LOD2).
- Godot 4 (glTF/GLB): convex collision bodies (-convcolonly) import automatically, including compound
  hulls for the open desk knee-well, chair and water cooler.
- Unreal & Unity (FBX): FBX LOD groups (<name>_LOD0/_LOD1/_LOD2) plus UCX_<name>_## convex collision hulls.
  The assembly's FBX carries UCX_WS_<piece>_## hulls named after each of its meshes.

FILES
Blender/  Complete scene in one .blend (organized collections, hidden LODs & collision, classic_beige_90s packed).
FBX/      One .fbx per piece: LOD group (LOD0/1/2) + UCX_ convex collision hulls (Unity & Unreal).
glTF/     One .glb per piece: LOD0 + Godot 4 -convcolonly convex collision hulls (Godot 4 & three.js ready).
OBJ/      One .obj + .mtl per piece (LOD0) with texture beside them.
USD/      All LOD0 pieces in one .usdz.
Textures/ All 5 era/mood palette PNGs (512 x 256).
Previews/ High-resolution preview renders.

PIECES
CRT_Monitor_15in_Beige            1724 tris  (LOD1  948 / LOD2  482)  0.40 x 0.42 x 0.41 m  hulls: 1
PC_Desktop_Horizontal             1320 tris  (LOD1  726 / LOD2  368)  0.44 x 0.44 x 0.14 m  hulls: 1
PC_Tower_Mini_Beige               1560 tris  (LOD1  858 / LOD2  436)  0.21 x 0.45 x 0.44 m  hulls: 1
Keyboard_Mechanical_Beige         1664 tris  (LOD1  914 / LOD2  464)  0.49 x 0.21 x 0.05 m  hulls: 1
Mouse_Ball_Beige                   428 tris  (LOD1  234 / LOD2  118)  0.07 x 0.13 x 0.04 m  hulls: 1
Printer_DotMatrix                 2256 tris  (LOD1 1240 / LOD2  630)  0.46 x 0.33 x 0.27 m  hulls: 1
Phone_Office_PushButton           1836 tris  (LOD1 1008 / LOD2  512)  0.25 x 0.23 x 0.16 m  hulls: 2  children: Phone_Office_PushButton_Handset
Desk_Office_Standard               540 tris  (LOD1  296 / LOD2  150)  1.50 x 0.75 x 0.75 m  hulls: 4
Chair_Swivel_90s                  1292 tris  (LOD1  708 / LOD2  360)  0.59 x 0.56 x 0.93 m  hulls: 3  children: Chair_Swivel_90s_SwivelTop
Cabinet_File_4Drawer               992 tris  (LOD1  544 / LOD2  276)  0.42 x 0.66 x 1.32 m  hulls: 2  children: Cabinet_File_4Drawer_Drawer_Top
Water_Cooler_5Gal                 1192 tris  (LOD1  654 / LOD2  332)  0.43 x 0.36 x 1.38 m  hulls: 3
Cubicle_Wall_120                   248 tris  (LOD1  136 / LOD2   68)  1.20 x 0.07 x 1.50 m  hulls: 1
Cubicle_Corner_Post                 68 tris  (LOD1   68 / LOD2   68)  0.06 x 0.06 x 1.50 m  hulls: 1
Assembly_Cubicle_Workstation     15616 tris  (no LODs: use the props' own)  3.05 x 1.59 x 1.50 m  hulls: 24

Questions or problems: contact me through the store page.
See LICENSE.txt.
