# PAPER SEA: Story, Game Design and Production Plan

> *"Fold. Float. Find him."*
>
> In a city drowning in monsoon rain, a girl folds her drawing into a paper boat and sets it in the gutter
> with one wish: **find Papa**. The boat must reach the dark lighthouse before the paper falls apart.

**Codename / repo:** Lostify · **Game title:** Paper Sea · **Chosen from:** `04-STORY-OPTIONS.md`

Contents
1. [Reference #2: Payback 3 (Android)](#1-reference-2-payback-3-android)
2. [The game in one page](#2-the-game-in-one-page)
3. [Storyline](#3-storyline)
4. [Characters](#4-characters)
5. [Gameplay design](#5-gameplay-design)
6. [Chapters and level plan](#6-chapters--level-plan)
7. [Art, audio and UI direction](#7-art-audio--ui-direction)
8. [How we keep it lightweight](#8-how-we-keep-it-lightweight)
9. [What we need: checklist](#9-what-we-need-checklist)
10. [Roadmap](#10-roadmap)
11. [Open decisions](#11-open-decisions)

---

## 1. Reference #2: Payback 3 (Android)

Screenshots of the current Uptodown listing (Dec 2026):

| Overview | Basic information | Download info |
|---|---|---|
| ![Payback 3 listing](reference/payback3/01-listing-overview.jpg) | ![Basic info](reference/payback3/02-basic-info.jpg) | ![Download info](reference/payback3/03-download-info.jpg) |

| Fact | Value | What it tells us |
|------|-------|------------------|
| Developer | Apex Designs Entertainment Ltd | A small UK studio shipping 3D on mobile |
| Genre / tagline | Arcade, *"Drive through the chaos in this open world"* | Arcade driving with physics chaos sells (#3 in Arcade) |
| Version / date | 3.0.3, Dec 18 2026 | Updated often; live game |
| Rating | 4.5★ from 293 reviews, 9.4k downloads (Uptodown only) | Strong reception for a niche studio |
| Price | Free (proprietary) | Free-to-play: ads and/or in-app purchases |
| Age rating | 12+ | Violence and crime themes |
| Languages | English + 10 more | Localisation broadens reach |
| **Download size** | **165.54 MB XAPK** (Uptodown). Coverage cites a sub-200 MB base download | XAPK means APK + extra asset packs |
| **Size on device** | **~250–370 MB** (reported by early players) | Assets expand after install (decompression and/or extra packs downloaded on first launch) |
| **Map size (claimed)** | **~1,000 km²**: cities, forests, rural areas, islands | Advertised figure from pre-launch and launch coverage. **Not independently verified**; treat it as the claimed footprint, not a GTA-level dense world |
| Permissions | 17 | Mostly from ads and analytics SDKs |
| Store parity | "Matches the published version" on Google Play | Same build everywhere |

**Takeaways for Lostify**
- **Size benchmark:** a 3D open-world car game downloads at about 165–200 MB and grows to about 250–370 MB on the device. Our world is much smaller, so we target **under 60 MB to download and under 120 MB installed** (see §8). That's a real selling point in markets with low storage and slow data.
- **How ~1,000 km² fits in ~200 MB.** That works out to roughly **0.2 MB per km²**, which is only possible with heavy reuse: heightmap terrain, tiling textures, a small kit of modular buildings and instanced vegetation, aggressive LOD and streaming, and lots of open space between points of interest. So the *size* is real, but the *density* (unique detail per metre) is low. The lesson for us is that **perceived size comes from reuse and streaming, not unique assets.** We'll use the same tricks (§8.3), but spend our budget on density instead of area.
- **Toy scale lets us feel just as big at a fraction of the size.** Measured in vehicle lengths, a 1,000 km² map is about 31.6 km across, or roughly **7,000 car lengths** (4.5 m car). For a **9 cm toy** (or a paper boat), 7,000 lengths is only about **630 m**. A toy-scale world of a few hundred metres (a street's gutters, a park pond, a harbour) gives a tiny hero a journey that *feels* comparable, with far more detail per square metre and a fraction of the download.
- **Report both numbers.** Stores show download size and players feel installed size, so we track both, and we'll avoid hidden post-install downloads where possible.
- **"Chaos" moments are shareable:** knocking things over with physics (a wave of floating debris, a heron snatch) makes good short clips. We borrow that *feeling* in small doses.
- **Few permissions:** we aim for 1–3 permissions (vibrate, plus internet only if we add ads). Parents and stores notice this.
- **Language count matters:** we design the story to be **mostly wordless** (drawings, the radio, music), so localising is cheap.

We copy nothing from Payback 3 (no names, cars, maps or art). It's a market and technical benchmark only.

---

## 2. The game in one page

| | |
|---|---|
| **Title** | PAPER SEA |
| **Logline** | A paper boat folded from a child's drawing sails a flooded city to relight a lighthouse and bring her father home |
| **Hero** | **Folds**, a paper boat that can **refold** into a crane, a frog and a kite |
| **Genre** | 3D third-person journey and exploration, with light puzzles and gentle tension |
| **Camera** | Low chase camera just above the water; gutters look like rivers, puddles look like lakes |
| **Platforms** | Android 7+ and iOS 16+, **landscape or portrait** (the slice supports both) |
| **Session** | 5–10 min per section, with autosave at every shelter |
| **Length** | 2.5–3.5 h story; 5 h for 100% |
| **Rating target** | 3+ / PEGI 7 (no violence; some tense chases) |
| **Size target** | **< 60 MB download, < 120 MB installed** |
| **Hook for clips** | *"I folded my drawing into a boat. This is its journey."* |

### Why Paper Sea
- **The most lightweight of the three ideas:** a mostly linear route that streams in sections, no animated humans in gameplay, and a small cast of animals.
- **Universal and almost wordless:** very little to translate, and it suits every age.
- **An ownable signature mechanic:** origami refolding.
- **The kind of game stores feature,** and it's very cinematic in short clips.

---

## 3. Storyline

### Premise
A harbour city in the middle of the worst monsoon in fifty years. The power is out across the district.
**Mira** (10) sits by the window of her flat above the harbour, listening to a crackling battery radio:
a fishing trawler, the *Kestrel*, is lost in the storm. Her father is its skipper.

The **lighthouse** on the rock at the harbour mouth is dark. The power cut killed the lamp, and **Old Nell**,
the keeper, is too frail to climb to the lamp room and crank the backup by hand. Without the light, the *Kestrel*
can't find the harbour entrance.

Mira can't go out into the storm. So she does the only thing she can: she draws the lighthouse **shining**, writes
*"PAPA"* across the sea, folds the drawing into a boat and drops it from the window into the roaring gutter below.

*Find Papa.*

### Structure (prologue + 5 acts + finale)
| Act | Place | Time | What happens | Emotional beat |
|-----|-------|------|--------------|----------------|
| **Prologue: The Window** | Mira's flat | 9 PM | The radio, the drawing, the fold. A wordless intro played in the game engine | Hope |
| **I: The Gutters** | Rooftop gutters and street gutters | 9–10 PM | Learn to sail, ride currents, shelter under awnings. Learn the **Crane** fold and glide from a gutter to the street | Wonder |
| **II: Underneath** | Storm drains | 10–11 PM | Darkness. **Wick** the firefly lights the way. Rats hunt by sound, so drift silently. Learn the **Frog** fold to hop across dry pipes | Fear, then friendship |
| **III: The City Opens Up** | Park pond, market canal | 11 PM–1 AM | Lily pads, ducklings, a heron. The heron snatches you, and you escape mid-flight as a crane. The drawing's colours are fading | Wonder, then loss |
| **IV: The Harbour** | Docks, between giant hulls | 1–3 AM | Propeller wash, gulls, mooring ropes. The *Kestrel*'s distress call echoes over the water from somewhere out in the dark | Urgency |
| **V: The Open Sea** | Breakwater to the lighthouse rock | 3–4 AM | Waves the size of buildings. Almost nothing left of the paper. One final fold, the **Kite**, rides the gale up the lighthouse wall | Desperation |
| **Finale: The Lamp Room** | Inside the lighthouse | 4 AM | The kite drops through the broken lamp-room window onto Nell's table | Release |

### The turn (finale)
Old Nell, dozing in her chair below the lamp room, hears paper rustle and finds a **child's drawing of her own
lighthouse, shining**, with *PAPA* written in crayon. She understands. Step by painful step, she climbs, and the
**player helps one last time**: in Kite form, you pull the lamp-crank chain while she turns the handle.

The beam sweeps the sea.

### Ending
Out in the black water, the *Kestrel*'s skipper sees the light and turns toward the harbour mouth.
**Dawn at the docks:** Mira, in yellow boots, runs down the pier into her father's arms.
**Final shot:** the soggy, faded drawing, pinned to the wall of the lamp room beside the old keeper's logbook.
The logbook's last line, in Nell's shaky handwriting: *"Light restored 4:12 AM. Assisted by: one paper boat."*

**Post-credits:** Mira knocks on the lighthouse door with Papa, holding a new folded boat as a thank-you.
The new drawing shows Nell, Mira and Papa, and the boat. That sets up DLC or a sequel: *"Paper Sky"*.

### How the story is told (lightweight and wordless)
- **No dialogue.** Story beats are shown with **environmental storytelling**, **Mira's drawings** (painted 2D cards between acts) and the **radio** (a few short lines, subtitled and translatable).
- **The drawing on the boat's hull** is a living storybook. Its crayon colours fade as you take damage, and you restore them with collectibles.
- **Humans appear only at a distance:** silhouettes in windows, Mira's yellow boots, Nell's hands, Papa's boat lights. No expensive human models in gameplay.

---

## 4. Characters

| Character | Role | Look | Personality / function |
|-----------|------|------|------------------------|
| **Folds** (hero) | The paper boat | Cream paper with Mira's crayon drawing printed across the folds (a lighthouse, a yellow beam, *PAPA*) | No face. Expresses itself through movement: a tilt when happy, a shiver when wet |
| **Mira** (10) | The heart | Yellow raincoat and boots, seen in the prologue and finale and in her drawings | Brave and practical. She draws everything |
| **Papa (Arif)** | Skipper of the *Kestrel* | Only his boat's lights and voice on the radio | The person we're saving |
| **Old Nell** | Lighthouse keeper (78) | Hands, a cardigan, a lantern | Stubborn and kind. Her keeper's logbook is the in-game collection journal |
| **Wick** | A firefly | A glowing yellow dot with tiny wings | Guide in the drains. Follow him and he lights shortcuts |
| **The Ducklings** | Allies in Act III | Five fluffballs | Ride on mother duck's back across the pond |
| **The Rats** | Hazard in Act II | Big glinting eyes | Hunt by sound. Paddling is noisy; drifting is silent |
| **The Heron** | Mini-boss in Act III | A huge grey silhouette | Stalks the pond. Snatches you up |
| **The Gulls** | Hazard in Act IV | Screeching | Dive at anything that floats |

---

## 5. Gameplay design

### 5.1 Core loop
```
Sail a section → find the route through currents and hazards → shelter and dry off at checkpoints
  → collect crayons (restore the drawing) and paper scraps (new folds)
  → use folds to reach the next section → a short story beat → next section
```

### 5.2 The folds (signature mechanic)
| Fold | Unlocked | Movement | Used for |
|------|----------|----------|----------|
| **Boat** | Start | Float, steer and paddle-boost; carried by currents | Everything on water |
| **Crane** | Act I | Take off with a flap, then **glide** forward while slowly sinking. **Warm vents** push you up | Crossing curbs and gaps, reaching high places, gliding off waterfalls |
| **Frog** | Act II | Hop on land (short jumps, three in a row) | Dry pipes, lily pads, ledges |
| **Kite** | Act V | Ride wind gusts **upward** | The lighthouse climb, storm updrafts |

You can refold at any time (with a short cooldown). Landing on water refolds you into a boat automatically.

### 5.3 Paper integrity (health)
- **Rain soaks you** slowly while you're exposed. Splashes, waterfalls and **downpipe gushes** soak you fast.
- **Shelters** (awnings, under benches, warm vents) **dry** you and act as **checkpoints**.
- At 0 the paper dissolves (a short, gentle animation) and you restart at the last shelter. Collectibles you've picked up stay picked up.
- **The hull drawing fades and sags as you get wetter.** Health is shown on the hero itself, not only on the HUD.

### 5.4 Water and world systems
- **Currents** carry you. Fight them, ride them, or use them as conveyor belts.
- **Drops** (gutter to street, waterfalls) are **one-way**, so the route always moves forward. Fold into a crane mid-fall to glide instead of splashing down.
- **Whirlpools** around drain grates pull you in. Steer around the edge.
- **Floating debris** (bottle caps, leaves, twigs) drifts and bumps into you. Later it becomes rafts and bridges.
- **Weather:** rain, thunder and lightning flashes. Lightning briefly lights up dark areas.

### 5.5 Collectibles
- **Crayons** (5 per chapter): each restores a colour of the drawing for good. This is cosmetic and the main 100% goal.
- **Paper scraps:** unlock new **folds** and cosmetic boat papers (newspaper, sheet music, a map).
- **Logbook pages:** Old Nell's keeper's log (lore). Collecting them all reveals how she met Mira's grandfather.

### 5.6 Controls (touch)
| Action | Touch | Keyboard (dev) |
|--------|-------|----------------|
| Steer (camera-relative) | Left half: floating joystick | WASD / arrows |
| Camera | Drag on the right half | Q / E |
| Paddle boost | **PADDLE** button | Space |
| Refold (Boat / Crane / …) | **FOLD** button | F |

Bluetooth controllers are supported later at almost no cost.

---

## 6. Chapters and level plan

| # | Chapter | New ideas | Hazards | Set-piece |
|---|---------|-----------|---------|-----------|
| 0 | **The Window** (prologue) | Story intro | — | The fold and the drop from the window |
| 1 | **The Gutters** *(vertical slice, being built now)* | Steering, currents, shelters, drops, **Crane**, warm vents | Downpipe gushes, a whirlpool, bottle caps | Gliding off the rooftop gutter onto the street |
| 2 | **Underneath** | **Frog**, darkness and Wick's light, quiet drifting | Rats, sludge, dead ends | The drain rush: a pipe flume at full flood |
| 3 | **The Pond** | Lily-pad hopping, riding the ducklings | The heron, reeds | The heron snatch and mid-air escape |
| 4 | **The Market Canal** | Debris rafts, lock gates | Floating crates, a waterwheel | Running the canal lock as it fills |
| 5 | **The Harbour** | Wave timing, rope bridges | Propeller wash, gulls | Squeezing between two hulls as they close |
| 6 | **The Open Sea** | **Kite**, wind gusts | Giant waves, the storm | Climbing the lighthouse wall on the gale |
| 7 | **The Lamp Room** (finale) | Co-op with Nell (pull the chain) | — | The beam sweeps the sea |

Each chapter is **one streamed scene** built from a shared kit of modular pieces (§8).

### Chapter 1 slice: "The Gutters" (in the repo now)
`src/world.ts` holds the map as a tile grid with **water levels**:
1. **Rooftop gutter** (highest level): learn to steer, ride the current, find the first shelter.
2. **Drop** into the street gutter. Strong currents, downpipe gushes, a bottle cap, a second shelter.
3. **The Crane fold** pickup. The street gutter dead-ends at the curb, so you **glide** across to the next channel.
4. **The lower channel:** gushes, **warm vents** to ride up to hidden crayons, a third shelter.
5. **The storm-drain pool:** a **whirlpool** guards the drain mouth. Sail around it and slip into the drain, which ends the chapter.

`tests/world.test.ts` checks that the chapter can be completed: the boat routes, one-way drops, and crane glides with the same physics constants the game uses.

---

## 7. Art, audio and UI direction

**Art: "storybook papercraft meets rainy city."** Simple low-poly shapes; textures that look painted on
paper; a cool blue-grey rain palette with **warm lights** (shop signs, windows, vents) to guide the eye.
Folds is the brightest object on screen at all times.

- **Colour script:** gutters are slate blue with amber shop light; drains are near-black with firefly gold; pond is moonlit green; canal is neon market; harbour is sodium orange; open sea is storm violet and white foam; lamp room is pure warm gold.
- **Water:** a stylised surface (animated ripples, specular sheen, foam streaks showing currents). No expensive real reflections.
- **Rain:** cheap streak particles around the camera, ripple rings, and lightning flashes.
- **Folds' paper** shows creases (flat-shaded triangles), with the crayon drawing mapped across the faces.

**Audio**
- **Rain is the music bed.** Its intensity follows where you are (sheltered vs exposed).
- **A single melodic motif, "Mira's Tune"** (a simple piano melody), returns in each act, orchestrated bigger every time. The full arrangement plays when the lighthouse lights.
- **Paper sounds** are the hero's voice: crinkle on refolding, a soggy flop when damaged, a crisp snap when dry.
- Thunder rumbles and lightning flashes are synced to big moments.

**UI:** paper and crayon. The integrity bar is a strip of paper that darkens as it soaks. Buttons are big and few.

---

## 8. How we keep it lightweight

### 8.1 Targets
| Metric | Paper Sea | (Payback 3 for comparison) |
|--------|-----------|----------------------------|
| Download size | **< 60 MB** (stretch goal: 40 MB) | 165–200 MB |
| Installed size | **< 120 MB**, with no mandatory extra download on first launch | ~250–370 MB (player reports) |
| World | 8 streamed chapters, each a dense toy-scale route | ~1,000 km² claimed, low density |
| RAM | < 400 MB | n/a |
| Frame rate | 60 fps on mid-range, 30 fps on low-end (2 GB RAM) | n/a |
| Load time per chapter | < 3 s | n/a |
| Permissions | 1 (vibrate) | 17 |
| Min OS | Android 7.0 (API 24), iOS 16 | n/a |

### 8.2 Engine
**Three.js + Capacitor** (current repo). The app shell is about 10–25 MB before content, one codebase covers both
platforms, CI already builds the Android APK and the iOS app, and every build is testable in a browser. Paper Sea suits
this well: no physics engine is needed (water is grid-based, written by us), there are no skinned human characters,
and the scenes are small and linear. If we ever hit a performance wall on low-end phones, the design and data port to
Godot 4 unchanged.

### 8.3 Techniques
- **Grid-based worlds** (like the slice): tiny data files that build merged meshes at load time. Each chapter is kilobytes of data, plus a shared kit of modular pieces.
- **Merged static geometry:** each chapter renders in about 20–40 draw calls.
- **One shadow-casting light** that follows the boat, with a small shadow area. Quality presets can turn it off.
- **Procedural textures** (paper, brick, concrete, water normals) generated at startup, so there are almost no image files. Hand-painted atlases (KTX2-compressed) only where art needs them.
- **Particles** (rain, foam, splashes) use instancing and point sprites only.
- **Procedural audio** for rain, paper and splashes. Only "Mira's Tune" and the act stingers are recorded music (Opus, a few MB).
- **Wordless story:** only UI strings, radio lines and logbook pages need translating.
- **Quality presets** (Low/Medium/High), picked automatically from a quick first-launch benchmark: render scale, shadow on/off, rain density.

---

## 9. What we need: checklist

### 9.1 Accounts and hardware
- [ ] **Google Play Console**: $25 one-time
- [ ] **Apple Developer Program**: $99 per year
- [ ] **A Mac** for iOS release signing and upload (CI already compiles iOS on GitHub's macOS runners)
- [ ] **Test devices:** one low-end Android (2–3 GB RAM) and one iPhone (11 or newer)

### 9.2 Assets
| Asset | Quantity | Source |
|-------|----------|--------|
| Folds: boat / crane / frog / kite | 4 forms | **Procedural geometry (done for boat and crane)**; polish later in Blender |
| The drawing texture (Mira's crayon art) | 1 + 5 colour states | Procedural now; **commission a real child-style crayon drawing** (cheap, and high charm) |
| Animals: firefly, rats, ducks, heron, gulls | 5 | Simple low-poly; CC0 packs (e.g. Quaternius) or commission |
| City kit: gutters, curbs, walls, awnings, pipes, grates, hulls, rocks | ~60 pieces | Procedural now → modular Blender kit |
| Lighthouse + lamp room | 1 set | Commission (hero set-piece) |
| Story cards (Mira's drawings between acts) | 8 | Commission an illustrator, or child-style drawings |
| Music: "Mira's Tune" + 6 act variations | ~7 tracks | Commission a composer (recommended) |
| SFX | ~40 | Procedural (already in the code) + CC0 libraries |
| Fonts | 2 | OFL (open-licence) handwritten + UI fonts |
| Store icon, screenshots, 30 s trailer | 1 set | Captured from the game |

### 9.3 Legal and store
- [ ] Privacy policy URL (required by both stores)
- [ ] Age-rating questionnaires (IARC on Google Play, Apple's on App Store Connect)
- [ ] Store listings and screenshots; check that the name "Paper Sea" is available on both stores
- [ ] Original assets only; credits for CC0 packs

### 9.4 Marketing (from `01-REFERENCE-ANALYSIS.md`)
- [ ] Weekly vertical dev-story clips: *"I folded my drawing into a boat…"*, the heron snatch, the drop off the gutter
- [ ] A store trailer that ends on the lighthouse beam and the logo

---

## 10. Roadmap

| Milestone | Duration | Deliverable |
|-----------|----------|-------------|
| **M0: Pre-production** | done | Story chosen; this plan |
| **M1: Vertical slice** | **in progress** | Chapter 1 "The Gutters" in 3D: boat and crane, currents, drops, integrity, shelters, gushes, vents, whirlpool, rain and thunder, mobile controls, CI builds for Android and iOS |
| **M2: Alpha** | 6 weeks | Chapters 2–4 greyboxed with Frog, rats and Wick; the prologue intro; save system; quality presets |
| **M3: Beta** | 6 weeks | Chapters 5–7 with Kite and the finale; art pass (commissioned drawing, lighthouse); music; story cards; performance pass on low-end phones |
| **M4: Launch** | 2 weeks | Store assets, privacy policy, soft launch, global launch |
| **Post-launch** | — | New boat papers, "Paper Sky" sequel tease |

---

## 11. Open decisions
1. **Business model:** free first chapters plus a one-time unlock (recommended), paid up front, or free with rewarded ads?
2. **Orientation:** landscape-first (more cinematic) or portrait-first (one hand)? The slice supports both.
3. **Art:** commission the crayon drawing and "Mira's Tune" early? Both are cheap and give the game its identity.
4. **Launch languages:** the story is wordless, so adding languages is cheap. Which markets matter most to you?
