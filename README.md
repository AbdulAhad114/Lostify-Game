# Paper Sea

*A storm has cut the harbour town off. Papa's boat, the* Kestrel*, hasn't come home, and the lighthouse is dark.
Ten-year-old Mira draws a lighthouse on a page from her school notebook, folds it into a boat, and
sends it down the gutter with a message. You are that paper boat.*

Paper Sea is a 3D third-person adventure for **iOS and Android**. You play a tiny hero in a giant,
rain-soaked world. Rain soaks the paper, which is your health. Shelters dry you out and act as
checkpoints. Over the course of the game you refold into new shapes: Boat, Crane, Frog and Kite.

## Godot 4 realism test (`godot/`)
The game is moving to **Godot 4.8** (Mobile renderer) for a realistic look. `godot/` holds a test scene:
ten metres of a rainy street gutter at true scale, seen from a 12 cm paper boat.

![Realism test](docs/screenshots/godot-realism-test.jpg)

- Photo-scanned CC0 materials and an overcast sky from [Poly Haven](https://polyhaven.com) (see `godot/assets/CREDITS.md`)
- Folded paper boat built from the real fold pattern, on a page of Mira's notebook. The paper darkens and goes translucent as water wicks up.
- Shallow run-off water with refraction, murk by depth, flowing ripples, raindrop rings, bow waves and foam
- Wet surfaces with puddles, rain, splashes and macro depth of field
- Controls: left half of the screen steers, right half looks around, R resets (WASD on desktop)

Open `godot/project.godot` in Godot 4.8, or install the APK from the **Paper Sea (Godot)** workflow run on GitHub Actions.
`python3 -I godot/tools/fetch_assets.py` downloads the textures, and `tools/gen_textures.py` makes the notebook and leaf textures.
The web prototype below (`src/`) stays for reference until Chapter 1 is rebuilt in Godot.

- `docs/03-STORY-AND-PRODUCTION-PLAN.md`: **the Paper Sea plan**: story, characters, folds, chapters, art and audio, lightweight targets, checklist and roadmap (with the Payback 3 reference)
- `docs/04-STORY-OPTIONS.md`: the three story concepts we compared (Chamak, Paper Sea, Last Truck Out)
- `docs/01-REFERENCE-ANALYSIS.md`: breakdown of the reference genre footage
- `docs/02-GAME-DESIGN.md`: *(superseded)* design for the earlier 2D prototype

## Web prototype (`src/`): Chapter 1, "The Gutters"
Sail down the storm gutters, past timed downpipe gushes and a whirlpool. Pick up the crane fold, then
glide over the drop to the storm drain. Collect the 5 crayons to fill in Mira's drawing.

| Action | Touch | Keyboard |
|--------|-------|----------|
| Steer | Left half of the screen: floating joystick | WASD / arrow keys |
| Look around | Drag on the right half | Q / E |
| Paddle (burst of speed); flap while you're the crane | **PADDLE** | Space |
| Fold Boat ⇄ Crane (once unlocked) | **FOLD** | F |

## Tech
- TypeScript, [Three.js](https://threejs.org) and [Vite](https://vitejs.dev). There are no image or audio files: textures are drawn on canvases in code, and audio is synthesised with WebAudio. The JS bundle is about 160 KB gzipped.
- Merged static geometry, instanced foam and ripples, and a single shadow-casting light keep the game fast on mid-range phones.
- [Capacitor](https://capacitorjs.com) wraps the game as native **Android** (`android/`) and **iOS** (`ios/`) apps.

```
src/
  world.ts     chapter maps (ASCII + height levels), physics constants, parser (pure)
  sim.ts       simulation: boat/crane, currents, drops, glide, rain soak, gushes, whirlpool, debris
  scene.ts     Three.js world builder, hero, chase camera, rain/foam/splash FX, lightning
  textures.ts  procedural canvas textures (concrete, brick, water normals, Mira's drawing…)
  input.ts     floating joystick, look-drag, buttons, keyboard
  audio.ts     procedural rain bed, thunder, SFX, Mira's tune
  native.ts    Capacitor haptics/status bar with web fallbacks
  save.ts      local progress
  main.ts      screens, prologue, HUD, game loop
tests/world.test.ts        every chapter is reachable, with no soft-locks
tests/playthrough.test.ts  a bot plays Chapter 1 to the end using the real simulation
```

### Run in the browser
```bash
npm install
npm run dev        # open the printed URL on your phone (same Wi-Fi) or desktop
npm test           # map checks + bot playthrough
npm run build
```

### Android
Requires Android Studio and JDK 21.
```bash
npm run android    # builds, syncs and opens Android Studio → Run ▶
```

### iOS
Requires macOS with Xcode 16 or later.
```bash
npm run ios        # builds, syncs and opens Xcode → pick a team in Signing → Run ▶
```

### CI
`.github/workflows/mobile-build.yml` runs the tests and builds the web bundle. It also builds a **debug APK**
(uploaded as a workflow artifact you can install on a phone) and compiles an unsigned iOS simulator build.

## Map legend (`src/world.ts`)
`#` wall, `=` land/ledge, `~` water, `^ v < >` current, `S` start, `G` goal (drain), `A` awning shelter,
`K` crane pickup, `c` crayon, `g` gush downpipe, `w` whirlpool, `o` debris, `u` warm vent.
Each row also has a height string: digits are water levels, and `9` is a wall.
