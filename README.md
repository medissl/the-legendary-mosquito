# The Legendary Mosquito

[Download v0.3.0 for Windows x64](https://github.com/medissl/the-legendary-mosquito/releases/tag/v0.3.0).

**Run the single EXE. No separate PCK, Godot installation, Python or game assets are needed.** The ZIP is an alternative download of the same executable plus notices. Windows needs an OpenGL 3.3-capable graphics driver.

v3 uses OpenGL Compatibility and a lightweight default graphics profile instead of forcing DirectX 12 / Forward+. The default Godot splash is disabled; a small branded loading screen stays visible while the room loads. The application still includes Godot's license and copyright notices.

The main menu retains the original elevated desk and serif title. Clap the mosquito resting on START, OPTIONS, CREATOR or EXIT. Menu camera shake and combat hit-stop are disabled. The mosquito follows one continuous flight depth through landing and takeoff; Options and Creator rows use the same flight path. Option toggles flutter the mosquito toward the next row rather than hiding and respawning it.

Move both hands with the mouse. Left click to clap, hold closed, release open. Sneak slowly toward the six room perches. Fast nearby hands trigger a reflex dodge; missed claps outside the zone cause 3.5 seconds of panic. Four timed hits remove hat, armor/katana, pants and finally the mosquito. Sloppy later-phase attacks can parry and stun the hands for 0.6 seconds.

Esc pauses, M toggles audio, F toggles fullscreen and F8 reduces motion. The clock runs from 9 PM to 3 AM over 36 active real minutes. The thirty-second ending has an eight-second fall, head dive, seventeen seconds of memories and a tear before victory. The user-supplied choir fades in/out. The first completed victory cannot be skipped; later wins unlock skip after two seconds.

Created by [Medianto Susilo / medissl](https://github.com/medissl). I turn silly ideas into small games. Thanks for playing this one. The Creator notebook contains only the introduction, GitHub and Back.

## Development and export

Open project.godot in Godot 4.7.2, or use Start-Game.cmd / GODOT_PATH. Keep the existing engine version and approved GLB meshes. Main rendering and animation code is in scripts/, procedural asset recipes and editable Blender sources in assets/source/.

The Windows preset embeds the PCK inside the EXE. Prepare its custom release template by copying the matching official windows_release_x86_64.exe to .runtime/export_templates/windows_release_v3.exe, then run assets/source/generate_game_icon.py --patch-exe on that **template before export**. Do not patch the exported embedded EXE's resources afterward: PE resource updates can discard its appended game data.

Export with --headless --export-release "Windows Desktop" into an existing directory. Verify with tests/verify_windows_exe.py using the toolkit Python (Pillow/NumPy). It copies only the EXE into an empty temporary folder, launches it with its real default renderer, checks embedded-pack and icon integrity, waits for the actual menu render, and rejects a black desk image. These Python packages are QA dependencies only.

Focused Godot checks include test_startup_config.gd, test_menu_flight.gd, test_table_ui.gd, test_samurai.gd, test_victory.gd, test_hand_contact.gd and test_catchability.gd. Native captures and logs are kept in ignored evidence/. Cross-device behavior still depends on the target graphics driver; local QA does not establish compatibility with every PC.

The v3 native OpenGL benchmark on the local Intel Iris Xe at 1280×720 measured **102.3 FPS** (median 8.46ms, p95 17.36ms) in the default profile. The isolated exported EXE launched and rendered its menu in 7.64 seconds including the deliberate two-second capture wait. Other PCs/drivers can differ.
