# Remote character assets

`courier.glb` is the playable character. The index of each `market_NN.glb` matches the resident in [residents.gd](../../gameplay/residents.gd). Index 00 is Lia, the market singer.

Each model has one skinned mesh and a named skeleton. The bind pose faces Godot's −Z with both soles at ground level. [actor.gd](../../characters/actor.gd) selects a model and [motion.gd](../../characters/motion.gd) poses it at runtime. The character controller supplies speed, action and phone use. The model has no root motion, collision shape or navigation logic.

[fabric.gdshader](../../characters/fabric.gdshader) reads the fabric grain from UV, the material identifier from UV2.x and baked color from COLOR. Preserve these channels, the named bone hierarchy and the `Silhouette` mesh if editing a GLB. The R mark, phone and microphone share the character surface. Each accessory that moves independently has a dedicated bone.

## Regression check

After importing the project, run the following from its root.

```sh
godot --headless --script res://characters/tests/pose_test.gd
```

The test checks the skeleton, skin weights and pose transforms for every character. It also measures the courier’s skinned soles against the ground over idle, walking, running and sprinting cycles.

## Sources and redistribution

The head and hand meshes use the MakeHuman hm08 base and adult body-shape targets, released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The source headers identify Data Collection AB, Joel Palmius and Jonas Hauquier, with Manuel Bastioni also credited for the targets. The following files were verified against MakeHuman revision `a8bc2d54ff0ac92e78ff71431b1023eda42bf482`.

* [3dobjs/base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj)
* [targets/macrodetails](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets/macrodetails) contains the 12 files matching `{african,asian,caucasian}-{female,male}-{young,old}.target`.

The shapes were blended per character, cropped to the exposed anatomy, reposed, simplified and skinned. Clothing, hair, eyes, accessories, the rig, animation and vertex shading were made for this project. The mark on the courier's bag and phone derives from [the game's icon](../../ui/icon.svg). The project license applies to this original work. The upstream CC0 dedication covers the MakeHuman data. No MakeHuman application code, external motion files or online asset services are needed to run the game.
