# Remote character assets

`courier.glb` is the playable character. The index of each `market_NN.glb` matches the resident in [residents.gd](../../gameplay/residents.gd). Index 00 is Lia, the market singer.

Each model has one skinned mesh and a named skeleton. The bind pose faces Godot's −Z with both soles at ground level. [actor.gd](../../characters/actor.gd) selects a model and [motion.gd](../../characters/motion.gd) poses it at runtime. The character controller supplies speed, action and phone use. The optional `travel(local_dir, yaw_speed)` call before `animate` supplies the direction in character space and the turn rate in radians per second. Local +X means right, +Y means forward and positive yaw turns left. Render layers 1 and 2 receive world lighting and local bounce light respectively. The model has no root motion, collision shape or navigation logic.

[fabric.gdshader](../../characters/fabric.gdshader) reads fabric coordinates in metres from UV, the surface finish from UV2.x and the dye with baked local occlusion from COLOR. Preserve these channels, the named bone hierarchy and the `Silhouette` mesh if editing a GLB. The R mark, phone and microphone share the character surface. The courier’s `Sling` bone pivots at the right shoulder to follow the running cycle. The optional `LidL` and `LidR` bones follow the cornea during a blink.

## Market and street roles

| Index | Character | Identifying details |
| --- | --- | --- |
| 30 | Fruit vendor | Striped red apron and ponytail |
| 31 | Baker | Gathered cotton cap and canvas apron |
| 32 | Record shop seller | Headphones and a dark record-print T-shirt |
| 33 | Fish seller | Navy work jacket and greying beard |
| 34 | Falafel vendor | Glasses, silver bob and a gold scarf |
| 35 | Barista | Sage apron over an ochre shirt |
| 36 | Film student | Hooded jacket and camera |
| 37 | Retired lifeguard | Red striped shirt and sunglasses |
| 38 | Bike mechanic | Green work jacket and a belt pouch with spanners |
| 39 | Accountant | Pale shirt, burgundy tie and glasses |
| 40 | Radio journalist | Press badge, earpiece and lapel microphone |
| 41 | Musician | Padded instrument case with shoulder straps |

## Regression check

After importing the project, run the following from its root.

```sh
godot --headless --script res://characters/tests/pose_test.gd
godot --headless --fixed-fps 60 --script res://characters/tests/mantle_test.gd
godot --headless --script res://characters/tests/gaze_test.gd
```

The pose test checks the skeleton, skin weights and pose transforms for every character. It also measures the courier’s skinned soles against the ground over idle, walking, running and sprinting cycles. It checks turn lean and measures the velocity of planted ankles while walking backward, sideways and diagonally. It covers sling motion and the singer’s blink timing. The mantle test checks hand and foot placement on ledges of different heights.

The gaze test checks the rate and range of head turns at 8, 24, 60 and 120 Hz. Street encounters use [crowd.gd](../../gameplay/crowd.gd) to test sight lines at eye height. The rig carries the gaze with the head, neck and shoulders. It has no independent eye rotation.

## Skin and hair

Two original, procedurally generated data maps are shared by the cast. Both are sampled in linear space and imported with mipmaps. Their compressed textures together occupy about 1.42 MiB including mipmaps. The project license covers both maps.

* [grain.png](grain.png) stores pore normal X and Y in red and green, tonal variation in blue and curved hair fibres in alpha. Skin uses finish 7 and hair uses finish 8.
* [complexion.png](complexion.png) stores facial pigmentation in RGB, with half intensity as the neutral multiplier, and a sheen mask in alpha. Finish 12 uses UV to locate the portrait and UV2.y to blend it into the skin. The quadrants run left to right, top to bottom, for the courier, Lia (00), Yoni (01) and Gili (02). Keep those UVs aligned with the eyes, cheeks and mouth.
* Finish 13 draws the visible eyes of Lia, Yoni and Gili on the same surface. UV measures distance from the pupil in iris radii and UV2.y marks the catchlight. The courier wears tinted lenses with finish 6.

## Surface maps

The [textiles](textiles) folder contains original 1K JPEG maps published by Lennart Demes on [ambientCG](https://ambientcg.com/license) under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The shader uses their brightness to vary the dye on each garment. The GL tangent-space normal maps add weave detail.

| Material | Maps included | Source mirror and revision |
| --- | --- | --- |
| [Fabric003](https://ambientcg.com/view?id=Fabric003) | Color, NormalGL | [fabric · e4c532a8](https://github.com/zuujis-cc0/ambientcg-materials-fabric/tree/e4c532a86293402c73d0af8a5152fa03bba8c745/Fabric003/1K-JPG) |
| [Fabric049](https://ambientcg.com/view?id=Fabric049) | Color, NormalGL, Roughness | [fabric-2 · 558ad21c](https://github.com/zuujis-cc0/ambientcg-materials-fabric-2/tree/558ad21c9a7204f88ad98650f6c2b01c19117206/Fabric049/1K-JPG) |
| [Fabric079](https://ambientcg.com/view?id=Fabric079) | Color | [fabric-4 · 64d02f79](https://github.com/zuujis-cc0/ambientcg-materials-fabric-4/tree/64d02f79f71c1c391e2a8fd4b63696d17dac85f6/Fabric079/1K-JPG) |

## Models and redistribution

The head and hand meshes use the MakeHuman hm08 base and adult body-shape targets, released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The source headers identify Data Collection AB, Joel Palmius and Jonas Hauquier, with Manuel Bastioni also credited for the targets. The following files were verified against MakeHuman revision `a8bc2d54ff0ac92e78ff71431b1023eda42bf482`.

* [3dobjs/base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj)
* [targets/macrodetails](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets/macrodetails) contains the 12 files matching `{african,asian,caucasian}-{female,male}-{young,old}.target`.

The shapes were blended per character, cropped to the exposed anatomy, reposed, simplified and skinned. Clothing, hair, eyes, accessories, the rig, animation and vertex shading were made for this project. The mark on the courier's bag and phone derives from [the game's icon](../../ui/icon.svg). The project license applies to this original work. The upstream CC0 dedication covers the MakeHuman data. No MakeHuman application code, external motion files or online asset services are needed to run the game.
