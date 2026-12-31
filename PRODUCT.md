# The Legendary Mosquito

## Platform
Desktop game, mouse and keyboard. Existing Godot 4.7.2 project.

## Product purpose
A deliberately short, funny 3D game about trying to clap an absurdly evasive mosquito between two hands.

## Confirmed requirements
- Move both 3D hands with the mouse. **Left click** claps.
- The mosquito reacts to fast approaches, taunts slow approaches, and dodges blind spam.
- A readable timing opportunity allows the player to catch it.
- The first catch silences the mosquito, but does not kill it. The player must clap repeatedly before it escapes.
- A furnished 3D room with a table, window, and open laptop.
- Model the hands, mosquito, and environment in Blender; keep editable sources.
- Spatial mosquito buzzing is essential to the joke.
- Follow-up: preserve the approved mosquito model. Polish the hands, room, exterior, dodge effects, and graphics. Remove visible aim/timing indicators; make catching less automatic. Hold left click keeps the hands closed, release opens them. Reduce UI text and use one coherent theme. Replace the engine-like buzz and clap with varied natural Foley.
- The user approved the paired-contact hands and moved on. Preserve their geometry, attached nails, individual finger/thumb collision limits and wrist fade. Preserve the approved mosquito. Remove the short vocal-like insect cue and retain readable ambient night lighting.
- Main menu: overhead bedroom nightstand, physical 9:00 PM alarm-clock Start, wrapped bug-spray Options label, notebook Creator and softly backlit lamp-switch Exit. Midnight blue, amber, cream serif title with shadow, warm spotlight/rim only on the mosquito's occupied target, tiny bzz particles. No floating brackets, labels or redundant hint text.
- A selection requires clapping the mosquito while it rests on that target. No empty-object fallback, Enter/Tab navigation or direct-click bypass in desk submenus. Rests last about two seconds. Physical press/color feedback, opening/lowering hands, falling body and persistent blood confirm hits. Repeated hits on the same prop add visibly different marks; the Easter egg is not explained in-game.
- Options and Creator pan/zoom to real printed pages on the desk, without split-screen panels. Options has Sound On/Off, Graphics Low/Balanced/High, Motion Full/Reduced and red Back. Creator contains only the author's introduction, github.com/medissl and Back; remove all unrelated credits. Swatting the link's mosquito opens the author's GitHub profile in the browser. Navigation uses the mosquito. Pause hides the hands/insect, keeps the blurred gameplay room and left-aligned controls, and uses amber filled hover states. Pause Options is a clipboard overlay with mouse interaction and no scene cut.
- Publish this project to medissl/the-legendary-mosquito and include a downloadable standalone Windows build on GitHub Releases.
- Latest transition override: after the brief clap impact, an enlarging circle directly reveals the next live scene inside it, with the outgoing scene outside. No solid black/flat-color phase. The incoming scene starts at 0.15 seconds and the reveal ends at 0.75 seconds. Use the same SceneTransition Autoload for full scene/state changes, center origin for UI actions, layer 100, and release mouse input afterward. Overlay-only changes do not cut.
- Gameplay clock starts at 9:00 PM, pulses urgently after 1:30/2:00 AM and fails at 3:00 AM unless the mosquito is currently caught/dead. Default six-hour game window lasts 36 active real minutes, with exported time_scale=10.0. Pause freezes time. Clap/miss heat drives blue/white hand sweat, subtle skin shine and a curved blue-to-amber-to-red stamina arc. At maximum heat, briefly lock new claps with a fatigue cue. Preserve room for five finishing claps. Add restrained sleepy peripheral effects near the deadline.
- Latest playability fixes: align the hitbox with the visible palm in menus and gameplay, including quick mouse clicks and contact near prop edges. Keep empty objects inactive. Stamina must be more forgiving, finishing must remain possible from half stamina, and moving the hands must not generate duplicate sweat. Limit high-heat sweat to four short-lived drops. Some mosquito dodges should leave a brief blue afterimage burst, with reduced-motion support and bounded effect counts.

## Latest ending requirements
Latest ending revision: successful gameplay kill triggers a dedicated VictoryCinematic.tscn/gd with a 0–3s slow-motion fall/operatic pad/thud; 3–4.5s head dive and golden-pink neural ripple; 4.5–11s four 3D dioramas (samurai, wedding, family, Papa...); 11–12.5s a single tear; then record scratch, cheerful fanfare, GPU confetti, VICTORY banner and actual clock/clap statistics. Play Again/Main Menu use SceneTransition. The first completed win has no skip; completion persistently unlocks Space/click skipping after two seconds on later wins. Approved hand/mosquito models remain unchanged. Menu bzz text is limited to one short puff per landing. Gameplay retains a difficult but readable 300ms timing opening with feints, reactive dodges and anti-spam.

## Implementation decisions

These are implementation choices, not additional user requirements: a late-night room, short replayable attempts, no movement beyond mouse-controlled hands, and an offline Windows build. No accounts, networking, or paid services are required to play.
