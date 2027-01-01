# The Legendary Mosquito v0.3.0

Download **The-Legendary-Mosquito-v0.3.0-windows-x64.exe** and run it. The ZIP contains the same standalone EXE plus notices. No separate PCK or Godot installation is required.

- OpenGL Compatibility is now the default; the game no longer requires DirectX 12 / Forward+ to start.
- Game data is embedded inside the EXE, fixing the old separate-PCK launch dependency.
- Removed the Godot splash. A lightweight branded loading screen precedes the 3D room.
- Lower startup graphics cost, smaller actor render target, capped shadows and 2x edge antialiasing. Unsupported renderer features are guarded.
- Fixed menu, Options and Creator flight discontinuities: the mosquito eases through landing/takeoff without jumping between depth planes.
- Inline option selections flutter into the next target instead of disappearing and respawning in another box.
- Preserves the old elevated desk menu, four-hit stealth samurai fight, approved hands and thirty-second ending.

Windows x64 with OpenGL 3.3-capable drivers. Verified by launching the actual EXE from an otherwise empty folder, checking its embedded game data, successful OpenGL startup and a non-black rendered menu. Godot license notices are included.

Local Intel Iris Xe / 1280×720 default OpenGL profile: 102.3 FPS, median 8.46ms, p95 17.36ms. Standalone startup, menu/Options/Creator flight, embedded menu flow, boss progression and cinematic checks passed. Other hardware is not covered by this local measurement.
