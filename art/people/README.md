# Remote character assets

![Lia performing in the market at sunset, captured with the in-game camera](../../docs/portrait.jpg)

`courier.glb` is the playable character. The index of each `market_NN.glb` matches the resident in [residents.gd](../../gameplay/residents.gd). Index 00 is Lia, the market singer.

Each model has one skinned mesh and a named skeleton. The bind pose faces Godot's −Z with both soles at ground level. [actor.gd](../../characters/actor.gd) selects a model and [motion.gd](../../characters/motion.gd) poses it at runtime. The character controller supplies speed, action and phone use. The optional `travel(local_dir, yaw_speed)` call before `animate` supplies the direction in character space and the turn rate in radians per second. Local +X means right, +Y means forward and positive yaw turns left. Render layers 1 and 2 receive world lighting and local bounce light respectively. The model has no root motion, collision shape or navigation logic.

[fabric.gdshader](../../characters/fabric.gdshader) reads fabric coordinates in metres from UV, the surface finish from UV2.x and the dye with baked local occlusion from COLOR. Preserve these channels, the named bone hierarchy and the `Silhouette` mesh if editing a GLB. The R mark, phone and microphone share the character surface. The courier’s `Sling` bone pivots at the right shoulder to follow the running cycle. The optional `LidL` and `LidR` bones follow the cornea as the actor looks down or blinks.

[portrait.gd](../../characters/portrait.gd) turns the gaze target and head pose into small eye movements and brow and lip controls. Each actor passes those values to [portrait.gdshaderinc](../../characters/portrait.gdshaderinc) through instance uniforms. Lia’s performance follows an authored 20-second cycle with room for a breath. It uses the tempo of the market loop, without reading live audio. Her right arm reaches for a point in front of her mouth after the head turns. If changing her hand or microphone, check the `MIC_GRILLE` offset in [motion.gd](../../characters/motion.gd).

[contact.gd](../../characters/contact.gd) projects both heel and forefoot positions onto a single [ground plane](../../characters/contact.tres) shared by the [walker](../../controls/walker.gd) and [crowd](../../gameplay/crowd.gd). The [contact shader](../../characters/contact.gdshader) fades each mark as the sole lifts and retains a broader shadow beneath the body. From 18 to 28 metres the extra detail fades out. Distant actors skip the bone reads. The walker reuses its collision normal on slopes and hides the plane during jumps and mantles.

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
godot --headless --script res://characters/tests/body_test.gd
godot --headless --script res://characters/tests/umbrella_test.gd
```

The pose test checks the skeleton, skin weights and pose transforms for every character. It also measures the courier’s skinned soles against the ground over idle, walking, running and sprinting cycles. It checks turn lean and measures the velocity of planted ankles while walking backward, sideways and diagonally. It covers sling motion, driver shelter, eye geometry, blink timing, lip movement and the distance between Lia’s mouth and the grille over a complete cycle. The contact checks follow a moving sole through heel strike and toe-off. The mantle test checks hand and foot placement on ledges of different heights and hides the ground shadow while airborne.

The gaze test checks turns toward people and the raised phone at 8, 24, 60 and 120 Hz. It measures the line of sight from the eyes to the actual device bone. Street encounters use [crowd.gd](../../gameplay/crowd.gd) to test sight lines at eye height. The pupils lead the head and settle as the neck and shoulders catch up.

For an isolated visual check, use a Forward+ display. The [portrait test scene](../../characters/tests/portrait.gd) takes stills at fixed poses under the same two lights.

```sh
godot --resolution 912x760 --disable-render-loop --script res://characters/tests/portrait.gd -- \
  --shots=courier,back,open,listen,blink,feet,stride,stage --out="$PWD/build/portraits"
```

## Skin and hair

Two original, procedurally generated data maps are shared by the cast. Both are sampled in linear space and imported with mipmaps. Their compressed textures together occupy about 1.42 MiB including mipmaps. The project license covers both maps.

* [grain.png](grain.png) stores pore normal X and Y in red and green, tonal variation in blue and curved hair fibres in alpha. Skin uses finish 7 and hair uses finish 8.
* [complexion.png](complexion.png) stores facial pigmentation in RGB, with half intensity as the neutral multiplier, and a sheen mask in alpha. Finish 12 uses UV to locate the portrait and UV2.y to blend it into the skin. The four bases are the courier, Lia (00), Yoni (01) and Gili (02), in reading order. Other residents use the lower pair, aligned with their own eye and lip positions. `COLOR.a` sets the brow tone, with full alpha reserved for sculpted brows under sunglasses.
* The 38 residents with visible eyes use finish 13 for the cornea. UV measures position in iris radii and UV2.y encodes eye side and iris colour. Finish 14 follows the upper eyelid, with UV.y starting at the lash line.
* Finish 6 uses the sunset, midday and night [quay panoramas](../vehicles/README.md) for a view-dependent reflection in the tinted lenses. These are probes from the game, so passing vehicles will not appear in them.
* Finish 16 uses a wrap around the microphone grille and height along its axis in metres. A crossed wire pattern fades with distance to avoid flicker.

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
