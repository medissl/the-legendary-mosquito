# The Legendary Mosquito

[Download the Windows x64 game](https://github.com/medissl/the-legendary-mosquito/releases/latest). Extract the ZIP and run **The Legendary Mosquito.exe**, keeping its `.pck` beside it. Godot is not required to play the download.

Created by [Medianto Susilo / medissl](https://github.com/medissl). I turn silly ideas into small games. Thanks for playing this one.

For the editable project, open **project.godot** in Godot 4.7.2 and press **F5**, or use **Start-Game.cmd** with the installed engine / `GODOT_PATH`. The default desktop Mobile renderer was tested on Intel Iris Xe.

The title is a 3D nightstand viewed from above: the **alarm clock starts**, **bug spray opens Options**, **notebook opens Creator**, and **lamp switch exits**. Clap the mosquito while it is resting on the intended object. Empty props and Enter/Tab cannot select anything. Options and Creator focus the camera on printed clipboard/notebook pages; their rows and Back also require a mosquito swat.

Creator contains only the author's introduction, GitHub link and Back. Swat the mosquito resting on `github.com/medissl` to open the profile in your browser.

Each hit leaves a persistent physical blood mark. Repeated visits add marks in different positions. Scene changes share a 0.75-second clap transition: a short impact, then an expanding circle directly reveals the incoming scene while the outgoing frame remains outside it. There is no solid-color/black cover phase. Pause/resume and the pause Options clipboard remain overlays on the existing room.

Killing the mosquito triggers **The Tragic Life of the Legendary Mosquito**, a dedicated cinematic: slow-motion fall, a dream of samurai training/marriage/family, one tear, then confetti and a victory banner with your clock time and clap count. **Your first victory cannot be skipped.** Completing it permanently unlocks Space/left-click skip after two seconds on later wins. Play Again and Main Menu use the universal clap transition.

Move your mouse to move both hands. **Left click and hold** to clap and keep them closed; **release** to open. A held button does not create extra claps. There is no crosshair or timing meter: watch the mosquito, let it get careless, and clap when its attention slips. A quiet mosquito is not necessarily a dead mosquito.

The visible center of the palms is the actual aiming point in menus and gameplay. Clicking commits the current mouse position immediately; hand-follow smoothing cannot leave the hitbox behind. Menu contact uses the same palm ellipse as gameplay, and overlapping the mosquito at a prop edge still counts.

**Esc** pauses. **M** toggles game audio. **F** toggles fullscreen. **F8** reduces impact motion and afterimages. The pause screen contains optional help. A round can be restarted from pause or after winning.

## Project

- `scripts/mosquito_brain.gd`: timing, feints, reactions, delayed palm contact, catch and release rules.
- `scripts/main.gd`: input, hands, insect animation, sound and feedback.
- `scripts/room_visuals.gd`: PBR materials, lighting, exterior rain and reflection probe.
- `scripts/hud.gd`: title, pause/result controls, deadline clock, sweat and stamina arc.
- `scripts/menu_director.gd`: page-specific mosquito routes, delayed contact validation and persistent blood records.
- `scripts/nightstand_menu.gd`: overhead camera, projected prop hit areas, spotlight, physical press, residue and lamp switch.
- `scripts/desk_page.gd`: printed Options/Creator pages, projected mosquito targets and pause clipboard interaction.
- `scripts/SceneTransition.gd` / `scenes/SceneTransition.tscn`: universal layer-100 transition Autoload, including `change_scene(path, origin_screen_pos)`.
- `scripts/player_condition.gd`: active night clock, clap heat, fatigue lock and deadline.
- `scenes/VictoryCinematic.tscn` / `scripts/VictoryCinematic.gd`: independent real-time ending, first-win persistence, audio cues and result controls.
- `scripts/victory_dioramas.gd`: editable native 3D miniature scenes and costume props around copies of the approved mosquito.
- `assets/source/build_menu_table.py` / `nightstand_menu.blend`: editable, original menu table and props.
- `assets/source/*.blend`: editable hands, room and approved mosquito.
- `assets/source/build_wrist_hands.py`: connected wrist-up hand skin, 16 bones per hand and attached nails. `scripts/hand_pose.gd` applies ready/closed bone poses while the whole palms rotate together. `scripts/hand_contact.gd` stops contact using separate phalanx/palm shapes.
- `assets/source/polish_models.py`: authored room and exterior; earlier hand candidate. Neither hand script regenerates the approved mosquito.
- `assets/source/clean_insect_audio.py`: current voice-free procedural wing textures. The short dodge one-shot and rejected generated insect recordings are not played.
- `assets/source/make_overhaul_sfx.py`: original transition wind, fatigue air and deadline alarm recipes.
- `assets/source/victory-direction.json`, `make_victory_sfx.py`, `finish_victory_music.py`: ending art contract and reproducible audio finishing; original Sound score and continuation files are in `assets/source/audio/victory/`.
- `assets/source/audio/`: original Sound clap recordings and matching continuation files. The rejected insect take is retained only as source history.

This is a local desktop game. No paid assets, account, online service or music is required to play. Windows launcher uses the installed Godot path or `GODOT_PATH`.

## Windows export

The committed `export_presets.cfg` targets Windows x64. From the official [Godot 4.7.2 export templates](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable), place `windows_release_x86_64.exe` and `windows_debug_x86_64.exe` in `.runtime/export_templates/`. Run Godot's headless import, then `--export-release "Windows Desktop"`. The executable and pack are written to `build/windows/`. Include both files and the engine notices in `licenses/` when packaging. Local templates, build outputs, evidence captures and private generation continuations are excluded from Git.

The clock starts at **9:00 PM** and reaches the **3:00 AM** deadline after **36 active real minutes**. Pause and menus do not advance it. `main.gd` exports `time_scale = 10.0` for adjustment. Sustained rapid claps build heat; maximum heat briefly locks new claps for 0.65 seconds. Recovery is faster, and five finishing claps fit even from half stamina. High-heat clap contact emits one blue drop per hand, capped at four briefly overlapping drops; mouse movement alone emits none. Some dodges leave up to three short blue insect echoes. F8 suppresses these visual effects; the fatigue and deadline rules remain active.

## Verification

Use the installed Godot console executable with these arguments:

```text
--headless --path . --script tests/test_brain.gd
--headless --fixed-fps 60 --path . --script tests/test_runtime.gd
--headless --path . --script tests/test_menu.gd
--headless --path . --script tests/test_condition_and_menu.gd
--headless --fixed-fps 60 --path . --script tests/test_table_ui.gd
--headless --fixed-fps 60 --path . --script tests/test_transition.gd
--headless --fixed-fps 60 --path . --script tests/test_hand_contact.gd
--headless --path . --script tests/test_catchability.gd
--headless --fixed-fps 60 --path . --script tests/test_victory.gd
--headless --path . --script tests/test_victory_realtime.gd
--headless --fixed-fps 60 --path . --script tests/test_menu_contact.gd
--headless --fixed-fps 60 --path . --script tests/test_live_palm_win.gd
--headless --fixed-fps 60 --path . --script tests/test_feedback.gd
--path . --rendering-method mobile --rendering-driver d3d12 --script tests/table_menu_review.gd
--path . --rendering-method mobile --rendering-driver d3d12 --script tests/victory_render_review.gd
```

The integration test sends keyboard and mouse events through Godot's input path. Timing automation establishes correctness; it does not establish human difficulty. GPU captures, performance samples and test logs live in `evidence/`. Render target: the workstation's Intel Iris Xe. Sound has file, level and loop checks; this assistant session cannot listen to audio, so human listening review remains necessary.
