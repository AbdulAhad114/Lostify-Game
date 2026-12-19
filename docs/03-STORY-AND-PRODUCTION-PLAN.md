# LOSTIFY 3D: Story, Game Design and Production Plan

> **Direction:** a 3D third-person game about a tiny hero in a giant, dark house, the same *type* of
> game as the reference clips (`01-REFERENCE-ANALYSIS.md`), with our own original story, hero and world.
> It has to stay **lightweight** on Android and iOS.

> **Status:** the story in §2–§6 (Grandma Ada / Tick) is **on hold**. Three new story concepts are in
> `04-STORY-OPTIONS.md`. Once one is chosen, this plan will be rewritten around it. §1 and §7–§11 (benchmark,
> lightweight tech plan, checklist, roadmap) still apply.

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
11. [Decisions needed from you](#11-decisions-needed-from-you)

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
- **Toy scale lets us feel just as big at a fraction of the size.** Measured in vehicle lengths, a 1,000 km² map is about 31.6 km across, or roughly **7,000 car lengths** (4.5 m car). For a **9 cm toy**, 7,000 lengths is only about **630 m**. A toy-scale world of a few hundred metres (one city block, a bazaar lane, a house and garden) gives a tiny hero a journey that *feels* comparable, with far more detail per square metre and a fraction of the download.
- **Report both numbers.** Stores show download size and players feel installed size, so we track both, and we'll avoid hidden post-install downloads where possible.
- **"Chaos" moments are shareable:** knocking things over with physics (books toppling like dominoes, a marble avalanche) makes good short clips. We borrow that *feeling* in small doses.
- **Few permissions:** we aim for 1–3 permissions (vibrate, plus internet only if we add ads). Parents and stores notice this.
- **Language count matters:** we design the story to be **mostly wordless** (notes, objects, music), so localising is cheap.

We copy nothing from Payback 3 (no names, cars, maps or art). It's a market and technical benchmark only.

---

## 2. The game in one page

| | |
|---|---|
| **Title** | LOSTIFY |
| **Logline** | *When Grandma Ada starts forgetting, the toys in her attic set out to bring her memories back, one delivery at a time.* |
| **Hero** | **Tick**, a hand-built wind-up tin delivery van, 9 cm long |
| **Genre** | 3D third-person adventure with toy-scale driving, light puzzles, stealth and collect-a-thon |
| **Camera** | Low chase camera behind Tick; the house towers over you |
| **Platforms** | Android 7+ and iOS 16+, portrait or landscape (we recommend **landscape** for driving) |
| **Session** | 5–10 min per objective, with autosave at every winding station |
| **Length** | 3–4 h main story; 6 h for 100% |
| **Rating target** | PEGI 7 / 9+ (no violence; spooky moments only) |
| **Size target** | **< 60 MB** install |
| **Hook for clips** | *"POV: you're a 60-year-old wind-up toy and you have one night to make Grandma remember."* |

### How this differs from the reference game
| Lost Host (reference) | Lostify |
|---|---|
| Battery RC SUV, yellow | **Wind-up tin van**, teal and cream, brass key on its back |
| A missing **boy** | A grandmother **losing her memories**; nobody is missing |
| Find the owner | **Deliver** keepsakes back to Ada before dawn |
| Robot vacuum, darkness | **Mr. Biscuit the cat**, the house-clearance crew, a ticking clock to morning |
| Battery is unlimited | **The spring is your fuel and your life**: wind it up or stop |

---

## 3. Storyline

### Premise
Ada Bell is 82 and lives alone in the big old house she shared with her late husband **Thomas**.
She has dementia. She hides things without remembering where, and she forgets names, but
she still hums the song Thomas wrote for her.

Tomorrow morning her daughter **Rosie** arrives with a moving crew. The house will be cleared,
and Ada is going into a care home. Everything left behind will be boxed up or thrown away.

### The inciting moment (Prologue, 2:00 AM)
Ada climbs to the attic in her nightgown, looking for "the little van." She finds a dusty shoebox,
takes out **Tick**, turns his brass key three times, and smiles. Then she forgets why she came up.
She sets him down and shuffles back to bed.

Tick wakes up.

He sees the house the way Ada left it. Small treasures are hidden everywhere: a ring in a
slipper, a recipe card behind the fridge, a music-box cylinder in a flowerpot. Each one is a
**Keepsake**, an object tied to a memory. When Tick drives near one it glows, and we briefly
*see* the memory as a warm, dream-like flashback.

The attic toys explain the stakes: *"If the keepsakes are boxed up tomorrow, the memories go with them.
Put them in her memory box before sunrise, and maybe she'll remember."*

### Act structure
| Act | Time | What happens | Emotional beat |
|-----|------|--------------|----------------|
| **Prologue: The Attic** | 2:00 AM | Wake up, learn to drive, meet the toys | Wonder |
| **Act I: The Lived-in House** | 2:15–3:30 | Bedroom → Kitchen → Living room. First keepsakes. Mr. Biscuit the cat becomes the constant threat | Warmth, then loss: Ada's sticky notes say *"WHO IS ROSIE?"* |
| **Act II: Thomas's Secret** | 3:30–4:45 | Basement workshop. Tick finds **his own blueprint**, signed by Thomas in 1998: *"For when I'm gone. So she has someone to send notes to."* | **Twist:** Tick was built to be a messenger *after* Thomas died |
| **Act III: The Long Night** | 4:45–5:40 | The garden in a rainstorm, then back inside. The last keepsake is the **acorn from the oak** they planted | Determination |
| **Finale: Dawn** | 5:40–6:00 | The moving van arrives early. A chase through the house while boxes are taped up around you, carrying every keepsake to Ada's bedside | Climax |

### Ending
Ada wakes up to find the memory box full. She picks up Tick, winds his key and says,
*"Thomas's little van... Tick."* For the first time in months she calls Rosie by her name.
Rosie stands in the doorway and quietly cancels the movers. Ada is coming to live with her,
**with Tick**.

**Post-credits:** Tick is on a new windowsill. A tiny new note sits in his cargo box, in a child's
handwriting: *"Grandma says you deliver memories. Can you deliver one to her?"* That's the hook for a sequel or DLC.

### Story delivery: lightweight and almost wordless
- **Keepsake flashbacks:** 10–15 s sepia scenes rendered *in engine*, using the same room with warm light and ghost-like silhouettes. No new levels or character models are needed.
- **Sticky notes and letters:** Ada's handwriting all over the house. These are short texts and easy to translate.
- **Toy dialogue:** speech bubbles plus murmur sounds, with no voice acting.
- **Ada and Rosie** appear only as **large silhouettes and hands** in 3D (the toy's-eye view), with one painted 2D illustration at the end. That saves full human models and animation, which are the most expensive mobile assets.

---

## 4. Characters

| Character | Role | Look | Personality |
|-----------|------|------|-------------|
| **Tick** (hero) | Wind-up tin delivery van, built by Thomas | Teal and cream tin, rust spots, brass wind-up key, a hand-painted "T & A" heart on the side, round headlamp, cargo box | Brave and earnest. Communicates in ticks, bell dings and headlamp blinks |
| **Ada Bell** | The person we're saving | Seen as giant slippers, hands and a silhouette | Gentle, hums constantly, frightened by her own forgetting |
| **Thomas Bell** | Late husband, inventor | Only in flashbacks and his handwriting | Playful, sentimental tinkerer |
| **Rosie** | Daughter | Phone voice and a silhouette | Exhausted and loving. Not a villain |
| **Sergeant Bolt** | Tin soldier with one arm, attic quest-giver | Chipped red coat | Gruff, secretly soft |
| **Duchess** | Porcelain doll, lore keeper | Cracked face, lace | Speaks in lines from Ada's song |
| **Knots** | Sock-monkey mechanic | Button eyes, belt of pins | Fast-talking. Builds Tick's upgrades from junk |
| **Mr. Biscuit** | The old ginger cat, the main hazard | Huge, fluffy, half-asleep | Not evil, just a cat. Pounces on moving lights and noises |

---

## 5. Gameplay design

### 5.1 Core loop
```
Explore a room → find a keepsake (puzzle / stealth / platforming)
   → watch the flashback → carry it back to a "dumbwaiter" delivery point
   → spend Gears on upgrades with Knots → new areas open up → next room
```

### 5.2 Driving (feel first)
- Arcade physics: snappy acceleration, drifting on wooden floors, grip on rugs, sliding on kitchen tiles.
- Climb ramps made of books, rulers and cutting boards. Jump off stair steps.
- **Wind-up Boost:** release spring tension for a burst of speed. You can use it to jump gaps.

### 5.3 The Spring (signature mechanic)
The spring is **fuel, health and light** in one meter.
- It drains while you drive. Boosts drain it fast, and taking a hit loses a chunk.
- **Winding stations** (old clocks, music boxes, a pencil sharpener crank) rewind it and act as **checkpoints**.
- When it runs out, Tick slows to a stop and the headlamp fades. You restart at the last station, and collected items are kept, so it's never punishing.
- This carries over the "glow" system from our 2D prototype, so its tuning and tests transfer.

### 5.4 Headlamp and stealth
- Turn the headlamp **on** to see; turn it **off** to hide.
- Mr. Biscuit follows **moving light and noise**. Turn the lamp off and roll slowly past him.
- Horn upgrade: honk to **distract** the cat toward a spot.

### 5.5 Upgrades (Knots' workshop, gate new areas)
| Upgrade | Unlocks |
|---------|---------|
| **Winch** (fishing line + paperclip hook) | Pull drawers open, swing across gaps, drag the keepsake cart |
| **Grip tyres** (rubber bands) | Climb steep ramps, drive on wet garden paths |
| **Bigger spring** | Longer runs between stations |
| **Horn** (bicycle bell) | Distract the cat, trigger echo puzzles |
| **Balloon** (party balloon) | Glide down from tables and shelves |
| **Plough bumper** (bent spoon) | Push heavy objects and topple "domino" chains for shareable chaos moments |

### 5.6 Collectibles
- **Keepsakes**: required, 2–3 per room, 18 in total. Each one plays a flashback.
- **Gears**: currency for upgrades, scattered around and earned from chaos moments.
- **Ada's Notes**: optional lore, 10 per room. Collecting them all unlocks the full love letter from Thomas.
- **Postage Stamps**: hidden challenge collectibles that unlock cosmetic paint jobs for Tick.

### 5.7 Hazards (household, non-violent)
Mr. Biscuit, mousetraps (they snap and flip you), stair edges, hot radiators, the dripping sink,
garden sprinklers and the neighbour's dog behind the fence. In the finale, the movers' boxes and tape guns.

### 5.8 Controls (mobile)
| Action | Touch | Gamepad (optional) |
|--------|-------|--------------------|
| Drive / steer | Left virtual joystick (camera-relative) | Left stick |
| Camera | Drag on the right side | Right stick |
| Boost | Button | RT |
| Headlamp on/off | Button | Y |
| Horn / Winch / Interact | Context button | A |

All controls also work on Bluetooth controllers, which costs us almost nothing to support.

---

## 6. Chapters and level plan

| # | Area | New mechanic | Keepsakes (memory) | Set-piece moment |
|---|------|--------------|--------------------|------------------|
| 0 | **Attic** (hub) | Driving, spring, stations | Shoebox label "Tick, for Ada" | Racing down the attic ladder |
| 1 | **Ada's Bedroom** | Headlamp, first stealth | Wedding ring (in a slipper), hairbrush | Sneaking past the sleeping cat on the bed |
| 2 | **Kitchen** | Counters, tile drifting, winch | Cinnamon-bun recipe card, Rosie's first spoon | Riding the lazy Susan; a dominoes chain of jars |
| 3 | **Living Room** | Horn, cat distraction | Music-box cylinder, the gramophone record | Riding the spinning record to drop the needle |
| 4 | **Basement Workshop** | Upgrades rush, balloon | **Tick's blueprint (twist)**, Thomas's glasses | Model-railway ride through the workshop |
| 5 | **Garden at Night** | Grip tyres, rain, dog | Carved bark, the acorn | Storm drain flood escape |
| 6 | **Dawn Finale** | Everything | Delivering every keepsake | Chase through the house as movers tape boxes |

Each area is one **self-contained scene**, loaded and unloaded separately. That keeps memory low (§8).

---

## 7. Art, audio and UI direction

**Art: "stylised low-poly with baked light."** Clean chunky shapes, hand-painted textures
and warm lamp light against cool blue night. Think of a toy museum at night. This style is both
cheap to render and charming, unlike photoreal PBR, which is heavy on phones.

- **Colour script:** attic is dusty amber; bedroom is moonlight blue; kitchen is fridge-light cyan; living room is ember red; basement is workbench green; garden is storm violet; dawn is gold.
- **Tick's silhouette** must read at 40 px tall: a boxy van, a big round headlamp and the key on top.
- **Flashbacks** use a sepia post-filter, soft vignette and floating dust.

**Audio**
- Music is built on a **clockwork tick**. The ticking tempo follows the spring level, which tells you the spring is low without you looking at the meter.
- One original **leitmotif, "Ada's Song"**: hummed by Ada, played by the music box, and in full orchestration at the ending.
- SFX: tin rattles, a spring-winding ratchet and a bicycle bell. Many can be synthesised procedurally, as in our prototype's WebAudio engine.

**UI:** handwritten-note style (paper, pencil, tape), with large touch targets and no clutter while driving.

---

## 8. How we keep it lightweight

### 8.1 Targets
| Metric | Target | (Payback 3 for comparison) |
|--------|--------|----------------------------|
| Download size | **< 60 MB** (stretch goal: 40 MB) | 165–200 MB |
| Installed size on device | **< 120 MB**, with no mandatory extra download on first launch | ~250–370 MB (player reports) |
| World size | One dense toy-scale area per chapter (a few hundred metres real-scale, about 3,000–7,000 hero lengths across the game) | ~1,000 km² claimed, low density |
| RAM | < 400 MB | n/a |
| Frame rate | 60 fps on mid-range (e.g. Galaxy A54 / iPhone 11), 30 fps on low-end (2 GB RAM) | n/a |
| Load time per room | < 3 s | n/a |
| Permissions | 1–3 | 17 |
| Min OS | Android 7.0 (API 24), iOS 16 | n/a |

### 8.2 Engine choice
| Option | App size | Pros | Cons |
|--------|----------|------|------|
| **Three.js + Capacitor** (current repo) | ~10–25 MB + assets | Already set up, with CI building the APK. Tiny runtime. One codebase. Testable in any browser. Quick to iterate on | WebView 3D is slower than native, so we must be disciplined (fine for room-sized levels, not a city). Physics comes from a library (Rapier, about 1.5 MB WASM) |
| **Godot 4** | ~35–45 MB + assets | Free and open source, built-in physics and editor, good mobile export | New project setup; the editor is needed for level work |
| **Unity (URP)** | ~50–80 MB + assets | Industry standard, huge asset store, best tooling | Heaviest. License terms. Slower builds |

**Recommendation:** build the **vertical slice in Three.js + Capacitor** (Attic + Bedroom), because the
pipeline, CI and Android APK build already work. Then measure frame rate on a real low-end phone.
If we hit a performance wall, port to **Godot 4**; the design, story and level layouts carry over unchanged.

### 8.3 Lightweight techniques we'll use
- **Baked lighting** (lightmaps) for every static room, with only **one real-time shadow-casting light** (Tick's headlamp). This is the single biggest performance win.
- **Low-poly budgets:** Tick at 3–5k tris; props 200–2,000 tris; each room under 150k tris on screen.
- **Texture atlases** (a few 1024² sheets per room) compressed as **KTX2/Basis**, about 4–8× smaller in memory than PNG.
- **glTF models compressed with Meshopt/Draco.**
- **Instancing** for repeated props (books, jars, screws).
- **Room streaming:** load only the current room and unload the rest.
- **No video files:** cutscenes run in-engine.
- **Audio:** mono Opus/AAC at 64–96 kbps, music as short loops and stems, and procedural SFX where possible.
- **Wordless storytelling** keeps localisation tiny (only UI strings and notes).
- **Quality presets:** Low (no real-time shadow, 0.75× resolution), Medium and High, picked automatically from a quick benchmark on first launch.

---

## 9. What we need: checklist

### 9.1 Decisions (from you, see §11)
- [ ] Hero: **Tick the wind-up van** (recommended) or Lumi the firefly
- [ ] Orientation: landscape (recommended for driving) or portrait
- [ ] Business model (see §11)
- [ ] Final title (keep "Lostify"?) and check the store name is available

### 9.2 Accounts and hardware
- [ ] **Google Play Console**: $25 one-time
- [ ] **Apple Developer Program**: $99 per year (required for TestFlight and the App Store)
- [ ] **A Mac** for iOS signing and upload. Our CI already compiles iOS on GitHub's macOS runners, but release signing needs your Apple certificates
- [ ] **Test devices:** at least one low-end Android (2–3 GB RAM) and one iPhone (11 or newer)

### 9.3 Assets
| Asset | Quantity | Source options |
|-------|----------|----------------|
| Tick (hero model, animated key and wheels) | 1 | Commission a 3D artist (recommended, since it's the brand) or model it in Blender |
| Toy NPCs (Bolt, Duchess, Knots) | 3 | Commission, or simple stylised models |
| Mr. Biscuit the cat (rigged: walk, sleep, pounce) | 1 | Commission. The most complex animation in the game |
| Room props (furniture, kitchenware, tools…) | ~150 | **CC0 low-poly packs** (e.g. Kenney, Quaternius: free, commercial use allowed) plus custom hero props |
| Rooms (modular walls, floors, stairs) | 7 | Built in Blender from a modular kit |
| Textures | ~10 atlases | Hand-painted or generated, then compressed |
| Music | ~6 loops + "Ada's Song" | Commission a composer (recommended) or license royalty-free music |
| SFX | ~60 | CC0 libraries plus procedural sounds (already in the prototype) |
| Fonts | 2 | Open Font License (OFL) fonts: handwritten + UI |
| App icon, store screenshots, trailer | 1 set | Made from in-game captures |

**Prototype path (no budget needed):** I can build the whole vertical slice with **procedural geometry
plus CC0 assets**, then swap in commissioned art later without code changes.

### 9.4 Legal and store requirements
- [ ] **Privacy policy URL** (required by both stores, even when no data is collected)
- [ ] Age-rating questionnaires (IARC on Google Play, Apple's on App Store Connect)
- [ ] App Store and Play listings: description, screenshots (phone and tablet), feature graphic
- [ ] Original names and art only. Nothing from Lost Host or Payback 3
- [ ] If we use ads: consent management (GDPR/UMP) and the data-safety form

### 9.5 Marketing (from the reference analysis)
- [ ] TikTok/Reels/Shorts account; a dev-story clip every week
- [ ] Hook formats: "POV: you're a wind-up toy…", "the cat almost caught me", flashback tear-jerkers
- [ ] A store-page trailer (30 s) ending on the logo and store badges

---

## 10. Roadmap

Rough estimate for a small team (1 developer plus an outsourced artist and composer):

| Milestone | Duration | Deliverable |
|-----------|----------|-------------|
| **M0: Pre-production** | 1 week | This plan approved, decisions made, art style frames, Tick concept sketch |
| **M1: Vertical slice** | 3 weeks | Attic + Bedroom playable in 3D: driving physics, spring, headlamp, cat stealth, 2 keepsakes + 1 flashback, CI builds installed on real phones |
| **M2: Alpha** | 6 weeks | All 7 areas greyboxed and playable start to finish, upgrades, save system, quality presets |
| **M3: Beta** | 5 weeks | Final art and audio, flashbacks, the finale chase, performance pass on low-end devices, localisation of UI and notes |
| **M4: Launch** | 2 weeks | Store assets, soft launch (1–2 countries), fixes, global launch |
| **Post-launch** | ongoing | Paint jobs, a new chapter (the "new owner" post-credits hook), short marketing clips |

About **4 months** to launch for a polished small game. The slice (M1) gives a playable build to show people early.

### What carries over from the current repo
- **Capacitor Android/iOS projects and the CI** (APK and iOS builds), already working
- **Room data and solvability tests:** the grid layout system is reused for 3D room blockouts
- **Mechanics:** glow becomes the spring and headlamp; moths become the cat; candles become winding stations; shards become keepsakes; flowers and gates become switches and drawers
- **Procedural audio engine, save system, haptics, HUD and menus**

---

## 11. Decisions needed from you

1. **Hero:** Tick the wind-up tin van *(recommended; it's the same toy-driving fantasy as the reference but clearly original)* or Lumi the firefly *(flying instead of driving)*?
2. **Orientation:** landscape *(recommended for driving)* or portrait?
3. **Business model:**
   - **Premium-lite** *(recommended for a story game)*: free Prologue and Chapter 1, then a one-time unlock (~$3.99)
   - **Free with ads** (like Payback 3): rewarded ads only (e.g. "watch an ad for a free winding")
   - **Paid up front:** $2.99–4.99
4. **Art budget:** prototype with procedural and CC0 art first *(recommended)*, or commission Tick and the cat now?
5. **Languages at launch:** English only, or add a few (e.g. Urdu, Hindi, Spanish, Portuguese, Arabic)?
