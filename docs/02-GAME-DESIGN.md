# LOSTIFY — Game Design Document *(superseded by docs/03 — Paper Sea)*

> *Grandma Ada is forgetting. Every forgotten memory has gone dark somewhere in her old house.
> You are Lumi — the firefly she caught in a jar when she was seven. Light them up again.*

**Genre:** cozy-tense top-down light-exploration puzzle adventure
**Platforms:** iOS + Android (one codebase: TypeScript + HTML5 Canvas, packaged with Capacitor)
**Orientation:** portrait, one-thumb play
**Session:** 2–4 minutes per room
**Audience:** 10+, fans of *Limbo*-style mood and *Alto*-style calm, with short mobile sessions

---

## 1. Pillars

1. **Light is everything.** Your glow is your health, your vision, and the thing that puts you in danger.
2. **Small and fragile.** You're a bug in a giant, dark, human world.
3. **Memories, not dialogue.** The story is told one shard at a time, in Ada's own words.
4. **One thumb.** Everything is playable with a single thumb: drag to fly, tap to pulse.

## 2. Core loop

```
Enter a dark room → explore by your own glow → collect Memory Shards
   ↑                    ↓ (moths chase bright light, spiders guard corners)
Read the memory ← Open the jar door ← Pulse light-flowers to open gates
```

## 3. Mechanics

### 3.1 Glow (the main resource)
- Glow from 0–100 sets the **radius of your light** (what you can see).
- It drains slowly over time and **recharges at candles** (candles are also checkpoints).
- At 0 glow Lumi fades out and respawns at the last lit candle. Shards collected since that candle stay collected, so the game is forgiving.

### 3.2 Dim (hold)
- Hold the **Dim** button to shrink your glow. You drain less and **moths lose interest**, but you see almost nothing.
- This is the central risk/reward choice: bright and safe to navigate, or dark and hidden.

### 3.3 Pulse (tap)
- Costs 12 glow. Sends out a bright ring of light that:
  - **stuns moths** and pushes them away,
  - **wakes light-flowers** (sensors) in range,
  - briefly reveals the room.

### 3.4 Light-flowers and gates
- A flower stays awake for a few seconds after a pulse.
- A gate opens only while **all flowers in its group are awake at the same time**. That makes them timing and routing puzzles.

### 3.5 Hazards
| Hazard | Behaviour | Counter |
|--------|-----------|---------|
| **Moth** | Drawn to bright glow. Hits drain glow. | Dim, or pulse to stun |
| **Spider** | Patrols a fixed route on a thread | Read the pattern and time your move |
| **Draught** | A wind zone that pushes Lumi | Fly against it, or use it as a boost |
| **Water drop** (later rooms) | Falls on a timer and puts out your glow | Timing |

### 3.6 Collectibles
- **Memory Shards**: required, 3–6 per room. Each one reveals a line of Ada's memory.
- **Star Petals**: optional and hidden in dark corners. They give a per-room score (0–3 petals) that you can replay for.

## 4. Rooms (v1 content)

| # | Room | New idea | Memory theme |
|---|------|----------|--------------|
| 1 | The Attic | Glow, candles, shards | Childhood: catching Lumi in a jar |
| 2 | The Hallway | Moths and Dim | Her first dance, the music box |
| 3 | The Kitchen | Flowers, gates, Pulse | Baking with her daughter |
| 4 | The Garden at Night | Spiders, draughts, everything combined | The day she planted the oak; the ending |

Ending: the final shard relights Ada's window. Her face appears in the glass, and she smiles and says, *"Lumi? …I remember you."*

## 5. Controls (touch)
- **Floating joystick.** Touch anywhere on the screen and drag; Lumi flies in that direction, and the drag distance sets the speed.
- **PULSE button** (bottom right): tap.
- **DIM button** (above Pulse): hold.
- **Desktop/dev controls:** WASD or arrows to move, Space to pulse, Shift to dim.

## 6. Feel and presentation
- **Visuals:** everything is drawn in code, so there's no asset pipeline. The world is near-black with warm amber light, and memories show up in sepia text cards.
- **Audio:** procedural WebAudio. A soft drone pad, glassy chimes for shards, and a low thump for hits.
- **Haptics:** a light tap on pulse and a heavier one when hit (Capacitor Haptics, with `navigator.vibrate` as a fallback).
- **Persistence:** unlocked rooms, best petals and the shard journal are saved locally.

## 7. Monetisation (proposal)
Premium-lite: the first two rooms are free, and a one-time unlock covers the full house plus future rooms. No ads during play, because ads would break the mood.

## 8. Roadmap
| Milestone | Content |
|-----------|---------|
| **M1 (this repo)** | Core engine, 4 rooms, all mechanics, save system, Capacitor projects for Android and iOS |
| M2 | Art pass (hand-painted sprites), music, accessibility options (colour-blind mode, hold-to-toggle Dim) |
| M3 | Rooms 5–10 (Basement, Library, Nursery, Greenhouse, Rooftop, Ada's Room), memory journal screen |
| M4 | Store launch, then vertical "POV: you're a firefly…" marketing clips (see the analysis doc, §5) |
