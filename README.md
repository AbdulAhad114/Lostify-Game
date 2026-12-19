# Lostify

*Grandma Ada is forgetting. Every forgotten memory has gone dark somewhere in her old house.
You are **Lumi**, the firefly she caught in a jar when she was seven. Light them up again.*

Lostify is a portrait, one-thumb light-exploration puzzle game for **iOS and Android**.
Your glow is your health, your vision, and the thing that attracts danger.

- `docs/01-REFERENCE-ANALYSIS.md`: in-depth breakdown of the reference game footage (Lost Host)
- `docs/02-GAME-DESIGN.md`: design document for the 2D prototype
- `docs/03-STORY-AND-PRODUCTION-PLAN.md`: **3D game plan**: storyline, characters, design, lightweight tech plan, checklist and roadmap (includes the Payback 3 reference)
- `docs/04-STORY-OPTIONS.md`: **three new story concepts** (Chamak, Paper Sea, Last Truck Out) with a comparison and recommendation

## How to play
| Action | Touch | Keyboard |
|--------|-------|----------|
| Fly | Touch anywhere and drag (floating joystick) | WASD / arrow keys |
| Pulse: stun moths, wake light-flowers | **PULSE** button | Space |
| Dim: hide from moths, drain less | Hold **DIM** | Shift |

Collect every memory shard ◆ in a room, then return to the glowing jar.
Candles recharge your glow and act as checkpoints. Star petals ✿ are optional.

## Tech
- TypeScript and the HTML5 Canvas 2D API. There's no game engine and no image or audio assets: all art is drawn in code, and all audio is synthesised with WebAudio.
- [Vite](https://vitejs.dev) for dev and bundling (the bundle is about 50 KB).
- [Capacitor](https://capacitorjs.com) wraps the game as native **Android** (`android/`) and **iOS** (`ios/`) apps, using the Haptics, StatusBar and App (Android back button) plugins.

```
src/
  levels.ts   room maps (ASCII) + parser (pure, unit-tested)
  game.ts     simulation: player, glow, moths, spiders, drips, draughts, flowers/gates
  render.ts   procedural renderer + darkness/light compositing
  input.ts    floating joystick, buttons, keyboard
  audio.ts    procedural WebAudio ambience + SFX
  native.ts   Capacitor haptics/status bar with web fallbacks
  save.ts     local progress
  main.ts     screens, HUD, game loop
tests/levels.test.ts   validates every room is solvable
```

### Run in the browser
```bash
npm install
npm run dev        # open the printed URL on your phone (same Wi-Fi) or desktop
npm test           # room solvability checks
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
`.github/workflows/mobile-build.yml` runs the tests, builds the web bundle, builds a **debug APK**
(uploaded as a workflow artifact you can install on a phone), and compiles an unsigned iOS simulator build.

## Adding a room
Add an entry to `ROOMS` in `src/levels.ts`. The legend is in `LEGEND`: `#` wall, `P` start,
`L`/`C` lit/unlit candle, `M` shard, `*` petal, `m` moth, `H`/`V` spider, `1-3` flowers,
`a-c` gates, `E` exit, `> < ^ v` draughts, `d` drip. Then run `npm test`.
