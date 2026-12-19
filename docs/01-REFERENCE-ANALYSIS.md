# Reference Analysis — "Lost Host" (5 video clips)

All five uploaded clips are marketing / devlog footage for **Lost Host**, an indie 3D
adventure on Steam (solo dev, ~3 years of work, $14.99, shown at -40% in the Winter Sale).
This document breaks down what the game is, why its marketing works, and what we take
(and deliberately do **not** take) into our own game.

| Clip | Format | Length | What it shows |
|------|--------|--------|---------------|
| 1 | 9:16 vertical | 38 s | Dev story reel: expo booth → "I spent almost 3 years creating a game about a little RC car searching for its missing owner" → "games can be made in one day (AI) … but every game needs a little soul" → Steam page |
| 2 | 16:9 | 19 s | "POV: you're a tiny toy car solving all kinds of puzzles" — music studio level, ends on a cassette-tape lore pickup |
| 3 | 9:16 vertical | 18 s | Steam Winter Sale ad (-40%, $8.99), bedroom / laundry / bathroom areas, turret attachment, flashlight |
| 4 | 16:9 | 31 s | v1.1.0 patch trailer: grass/dirt particles, reworked physics + driving modes, damage visuals, ~100 fixes, easter eggs |
| 5 | 9:16 vertical | 26 s | Story trailer, subtitled word-by-word: the boy *Mark* "disappeared… I'm his toy car… to find him… he left notes… every single one… I'm coming" |

---

## 1. Core fantasy

> *"A little RC car searching for its missing owner."*

- **Scale fantasy** — you are toy-sized; ordinary objects (pianos, couches, traffic cones,
  a fireplace, a robot vacuum) become giant terrain, obstacles and enemies.
- **Emotional hook** — a child has vanished; the toy that loved him is the only one looking.
  The narrative is delivered almost entirely through the environment.
- **Loyalty / reunion** — the toy's devotion is the emotional motor ("I'm coming").

## 2. Gameplay systems observed

| System | Evidence in footage | Notes |
|--------|---------------------|-------|
| 3rd-person vehicle control | Every clip; chase cam behind the car | Arcade physics, v1.1 adds selectable driving modes |
| Platforming with a car | Driving on piano keys, up crates, onto shelves | Verticality from stacked props |
| Collectibles | "0/20" counter, gold stars on shelves | Per-level completion tracking |
| Lore pickups | Cassette tape: *"Dad says music lives inside, but I don't see any musicians"*; "Boy's Notes" drawings | Child's voice; "Press {Pick_up} to continue" (a placeholder-token bug visible in the build) |
| Interact prompts | Floating **(Y)** button prompt | Controller-first design |
| Attachments / upgrades | Roof turret, flashlight, gamepad-on-roof gag | Changes car silhouette |
| Hazards | Robot vacuum chasing the car, water puddles, darkness | Household objects as "enemies" |
| Light & darkness | Night garden, flashlight cones, dark bathroom | Mood + visibility gameplay |
| Damage model | v1.1 "visual damage effects" — scratched paint | Cosmetic wear tells a story |
| Hub-like world | Bedroom → hallway → living room → bathroom → laundry → garden → shed / music studio | Semi-open house, interconnected |

## 3. Art direction

- Realistic-stylised PBR, warm interior lighting, saturated neon accents (purple, magenta, cyan)
  in the kid's bedroom; teal/orange grade.
- Hero object = **yellow off-road SUV** with roof rack — very readable silhouette, pops against
  every background.
- Low camera, wide FOV, shallow depth of field → sells "tiny".
- Child character is a stylised big-eyed 3D kid (Pixar-ish), contrasting the realistic world.

## 4. Narrative technique

- **Show, don't tell**: notes ("I dont wanna go skool", "NEVER"), drawings, cassette tapes.
- **Word-by-word subtitles** in trailer — every line ends on a cliff-hanger beat.
- Mystery is unanswered in marketing ("uncover what happened to its missing owner").

## 5. Marketing playbook (worth copying for our launch)

1. **Dev-story hook** ("In the age of AI the hardest part of making a game is getting people
   to notice it") — personal, relatable, contrarian.
2. **POV hook** ("POV: you're a tiny toy car…") — native TikTok/Reels format.
3. **Vertical 9:16 cuts with big centred captions**, 15–40 s, a single message each.
4. **Sale overlays** (Steam-style -40% badge) for conversion.
5. **Patch-note trailers** to re-engage existing players.
6. Always end on the **logo + platform** card.

## 6. Strengths & weaknesses

**Strengths:** instantly understandable premise, strong emotional hook, highly
"clippable" moments (vacuum chase, piano keys), cohesive hero design.

**Weaknesses / risks:** PC/controller-only (Y prompts), heavy 3D (not mobile friendly),
visible localisation-token bug, slow pacing for short-session players, the hook relies on
narrative that mobile players often skip.

## 7. What we take vs. what we change

| Take the *principle* | Our different execution |
|----------------------|-------------------------|
| Tiny hero in a giant everyday world | Not a toy car — a **firefly** whose glow is its life |
| Story told through found objects | Memories of an **old woman** (Grandma Ada) who is losing them, not a missing child |
| Collectibles with counter | **Memory Shards** that literally re-light the house |
| Household hazards | Moths attracted to **your own light**, spiders, draughts |
| Darkness / flashlight mood | Darkness is the core mechanic: **light = health = vision = attraction** |
| Controller 3D driving | **One-thumb touch** 2D top-down flight, sessions of 2–4 min per room |
| Puzzles | **Light puzzles**: pulse your glow to wake light-sensitive flowers and open gates |

See `02-GAME-DESIGN.md` for the full concept.
