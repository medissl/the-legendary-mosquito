# The Legendary Mosquito — current visual and interaction direction

The latest user brief is authoritative: a playful night room with visible ambient detail, convincing clap-ready hands, an unchanged approved mosquito, and a playable title screen.

## Feedback that must persist

The user rejected attached-looking hand pads, the overly dark lighting pass, a short vocal-like insect sound, a square aiming marker, obvious timing rings and excessive captions. Those candidates are not approved reference styles. Do not recreate them. The mosquito geometry/materials remain approved; its runtime acting can be improved. GLB SHA256: 5b5c352eb23265100834f41295b08d111cc57f7f829b8b9fbd22c65dc440f705.

## Hands and posing

The user approved the current paired-contact hand pose and explicitly moved on to the menu. Freeze the models, materials and contact rig. Each opposed finger pair and each thumb joint has its own collision limit; first contact must not freeze the entire hand. Palms finish parallel, finger sections retain their volume, and nails remain attached to distal bones. Do not restore vertex-flattening morphs, excessive root webbing or the earlier whole-hand freeze.

Current hands come from assets/source/build_wrist_hands.py and editable hand_left.blend / hand_right.blend. The user's supplied photos guide open hand anatomy and pressed-palm closure. Reference observations are recorded in hand-reference-notes.json. No reference photograph is used as a game texture.

Skin is one connected wrist-up surface, about 35k triangles and 16 bones per hand. Source: build_wrist_hands.py and the editable hand .blend files. The frozen left GLB SHA256 is fe886cc91b3b4b1c3bba06c6f6505023f7f09c7cb0fe41d20270f03c12f36090; right is 9c0c9ab607d60ca4e1e65d5bb1829f6082e5760818a1911903e7cb76e91dafc4. Skin uses soft shading and a localized Gaussian wrist fade. Menu view changes only actor framing/scale, not anatomy or poses.

## Room and light

Petrol walls, walnut, woven upholstery, indigo cotton, a warm task lamp and cool night-window fill. Raise ambient exposure enough to read furniture, materials and silhouette; darkness is not a proxy for quality. Original normal/roughness maps distinguish plaster, cloth, wood and skin. Practical light, soft lamp shadows, a reflection probe and restrained AgX roll-off create the movie-like mood.

The window is an actual opening onto layered apartment geometry, recessed lit windows, AC units, roof tanks, antennas, a balcony rail and rain. Curtains, furniture seams, a rug, joinery, ceramic rim, books and cables make the room inhabited. The static runtime mesh is reduced to about 92k triangles; the .blend preserves editable details.

Default is the tested desktop Mobile renderer, selected for the Intel Iris Xe. Forward+ remains optional; no hardware ray tracing is claimed. Graphics Low/Balanced/High change render scale and shadow resolution. The nightstand and its physical Options/Creator pages remain sharp for recognition. Pause and its clipboard overlay blur the underlying gameplay room.

## Playable title

A three-quarter overhead view frames a walnut nightstand beside a midnight-blue bed. Physical props are the controls: glowing 9:00 PM alarm for Start, petrol bug spray with a wrapped OPTIONS label, a dog-eared notebook for Creator, and a softly backlit brass lamp switch for Exit. Cream Georgia title lettering with dark shadow and Consolas printed labels match the objects. Amber light carries the scene; a warm spotlight and faint rim identify only the occupied object. Tiny bzz particles and a moonlight rim keep the mosquito readable. Editable source: assets/source/nightstand_menu.blend and build_menu_table.py.

The mosquito tours the logo and props, resting about two seconds on each. A correctly aimed clap on the currently resting mosquito guarantees selection. Empty props, Enter and Tab never select an option. No instructional caption or pill appears on the desk. A selected object depresses, flashes warm red and retains a small 3D splat; hands open/lower as the body falls. Blood survives return visits, and each hit adds another offset mark. This is an undisclosed Easter egg. Exit dims the bedside light before quitting.

Options focuses a real clipboard with printed Sound, Graphics, Motion and red Back rows. Creator contains only Medianto Susilo's short introduction, github.com/medissl and a red Back stamp. The mosquito tours GitHub and Back; swatting GitHub opens that fixed HTTPS profile once, keeps the page in place and releases the held clap before browser focus changes. Old Concept/You, Development/Codex and engine-tool credits are removed from this page. These targets use the same mosquito-only interaction. Page lighting preserves cream paper and dark ink. No split-screen sidebar or conventional desk buttons remain. Pause hides foreground actors and keeps left-aligned controls over the blurred existing room; its clipboard Options overlay uses the visible mouse. Pause/resume and overlay changes do not trigger a scene cut.

World-space prop and paper bounds are projected at the actual camera and viewport size. Foreground compositing ignores mouse input. Native pause/result controls have no Enter/Tab focus bypass. Reduced motion suppresses vibration, burst particles and animated sweat/shine while retaining the underlying gameplay rules.

## Universal transition

SceneTransition is an Autoload CanvasLayer at layer 100. The latest user override replaces the solid ink phase with a direct reveal: after a 0.12-second hit-stop and brief CLAP/manga impact, the incoming scene starts at 0.15 seconds. An expanding feathered circle reveals that live scene from the clap point while a captured outgoing frame remains outside it. A faint warm rim traces the edge; there is no solid-color/black intermediary. The reveal finishes by 0.75 seconds and releases its snapshot and mouse input. UI-triggered changes use the center. Reduced motion crossfades the two scenes. Slap/wind cues remain; overlay-only changes do not cut.

## Gameplay

No crosshair, visible hitbox, timing ring, counts or running narration. Actual palm pads are the alignment reference. Contact is checked 65ms after mouse down. Hold left click keeps hands shut; release opens them. Holding never generates extra claps. A caught insect survives until five distinct claps; a long release lets it escape.

The hand root compensates for the local palm center rather than aiming with the wrist origin. This removes the reproduced 39px screen offset. Closing moves along the aim ray, and camera motion, hand following and contact queries use one consistent frame. Mouse down uses its own current position and commits the hands there; no target snapping is used. Menu contact shares the gameplay palm ellipse and checks the occupied mosquito, allowing the palm to straddle a prop edge. Tests navigate through normal mouse events without assigning aim/hand_aim.

A small digital clock starts at 9:00 PM with DEADLINE 3:00 AM beneath it. Default time_scale=10.0 gives 36 active real minutes; menus and pause freeze it. Amber digits become pulsing red after 1:30/2:00 AM. The 3 AM exhausted state uses the same universal transition and offers Retry/Title. A currently caught/dead insect remains eligible for finishing.

Claps add 0.085 heat and misses add 0.015, with passive recovery of 0.28/sec. Maximum heat locks new claps for 0.65 seconds and recovers at 0.65/sec during that lock. Moderate three-per-second missed claps remain sustainable, and five finishing claps fit from half stamina. A curved blue/amber/red arc carries fatigue feedback. Above 72% heat, a clap contact emits one blue/white droplet per hand, with a 320ms emission cooldown, 360ms lifetime and hard cap of four active drops. Mouse motion emits none; idle HUD drops are removed. Sparse skin shine starts above 65% heat. Sleepy peripheral shading near the deadline remains; F8 suppresses animated effects.

Fast approaches provoke curved reactive dodges. Slow approaches invite grooming. Rests vary, and false rests stay attentive; real lapses turn its attention away and briefly relax its wings. The readable stretch lasts 550–800ms and the real contact opening lasts 300ms. Correctly aligned, unspammed contact is still required after the 65ms hand-closing delay. Bank, acceleration, short insect-shaped afterimages and subtle impact refraction support the motion. F8 reduces motion and removes afterimages. A single quiet bzz puff appears for 450ms per menu landing, rather than repeating particle text.

About 45% of dodges emit a brief cobalt/cyan afterimage burst. Echoes retain the actual insect silhouette and captured wing pose, fade over 220ms, and are capped at three active copies. They affect neither collision nor timing. Reduced motion suppresses them, and returning to title/retrying clears any survivors.

## The Tragic Life ending

The winning gameplay contact immediately enters the self-contained VictoryCinematic scene. Its independent real-time clock runs the edit while world time is 0.18. A slow 3-second tumble lands on the existing rug, with mesh bounds defining floor contact and a timed bass thud. The camera pushes into the head, then a warm golden/pink ripple reveals four native 3D miniature sets: kasa/katana and moonlit branch; torii wedding and ivory veil; two parents with woven-leaf cradle; baby close-up with overshooting Papa... bubble and chime. Rose petals and feathered dream edges tie the sets together.

At 11 seconds reality returns for one glossy tear attached to the eye surface. At 12.5 seconds normal world time returns, a record scratch gives way to an original arcade fanfare, GPU confetti bursts, and an ochre/coral VICTORY ribbon overshoots into place. The result card records the actual clock and clap count. Camera framing keeps the fallen insect beside the card. Both result buttons use SceneTransition; the old FINALLY screen is removed.

The first completed win has no skip prompt and ignores skip inputs. Completion persists in user://victory_history.cfg. Later wins offer Space/left-click skip after two real seconds, reaching the complete result state. Reduced motion preserves the story with less spin/distortion and no explosive confetti. Every exit restores Engine.time_scale=1. Source geometry remains locked; costumes attach only to duplicate insects. See assets/source/victory-direction.json and evidence/victory-motion.mp4.

## Audio

The rejected generated insect take and the short dodge one-shot are no longer played. Current insect textures are seeded procedural wing tones and filtered air, with no voice source, no strong motor-like harmonic stack, three long variations, small pitch changes and spatial panning. Sound-generated bare-palm clap recordings remain as four variants and trigger at palm contact. Gameplay has no music; the ending has an original Sound operatic pad and arcade fanfare. Gain-normalized engine copies preserve the original WAVs and signed continuations. Seeded local thud/scratch/chime effects have editable recipes. Caught and dead insects are silent.

This assistant session cannot listen to audio; do not claim an audition. Technical checks establish decoding, headroom, variation duration and seam behavior. The user must judge whether the new timbre fits. Retained rejected source files are history, not approved audio.

## Evidence and limits

Current checks cover strict mosquito contact, visible-palm alignment, a complete win through mouse events with real relative movement, printed pages, residue, stamina/particle bounds, pause, singleton scene changes and approved hand contact. Current GPU proof frames include transition-live-reveal.png, contact-menu-palm-aligned.png, feedback-half-stamina.png, feedback-limited-sweat.png and feedback-blue-dodge.png. See evidence/REVIEW.md for ending and prior UI captures. Some proof frames use slow-motion sampling; production transition timing remains 0.75 seconds. Earlier FPS samples are historical, not current performance claims. Rendered evidence does not imply user aesthetic approval.
