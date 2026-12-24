# Paper Sea

*A storm has cut the harbour town off. Papa's boat, the* Kestrel*, hasn't come home, and the lighthouse is dark.
Ten-year-old Mira draws a lighthouse on a page from her school notebook, folds it into a boat, and
sends it down the gutter with a message. You are that paper boat.*

Paper Sea is a 3D third-person adventure for **iOS and Android**. You play a tiny hero in a giant,
rain-soaked world. Rain soaks the paper, which is your health. Shelters dry you out and act as
checkpoints. Over the course of the game you refold into new shapes: Boat, Crane, Frog and Kite.

## Chapter 1, "The Gutters" (Godot 4.8, `godot/`)
A complete, playable first chapter in the realistic miniature style. Everything is at true scale and seen from a 12 cm paper boat.

![Chapter 1: the street gutter](docs/screenshots/ch1-street.jpg)

| | |
|---|---|
| ![The viaduct and the high street](docs/screenshots/ch1-street-viaduct.jpg) | ![Corner shops](docs/screenshots/ch1-street-shops.jpg) |
| ![Folding the boat](docs/screenshots/ch1-intro-fold.jpg) | ![Into the gutter](docs/screenshots/ch1-intro-boots.jpg) |
| ![Harbour Steps lane](docs/screenshots/ch1-lane.jpg) | ![Papa's shed](docs/screenshots/ch1-shed.jpg) |
| ![The culvert](docs/screenshots/ch1-culvert.jpg) | ![Over the quay wall](docs/screenshots/ch1-waterfall.jpg) |
| ![Bats roosting by a culvert lamp](docs/screenshots/ch1-culvert-bats.jpg) | ![A mouse on a brick in the culvert](docs/screenshots/ch1-culvert-mouse.jpg) |
| ![Lamp pools in the brick culvert](docs/screenshots/ch1-culvert-lamps.jpg) | ![Moths round a culvert lamp](docs/screenshots/ch1-culvert-moths.jpg) |
| ![Papa's oilskin and sou'wester](docs/screenshots/ch1-oilskin.jpg) | ![The town canal](docs/screenshots/ch1-town-canal.jpg) |
| ![The town canal from a footbridge](docs/screenshots/ch1-town-bridge.jpg) | ![Storm on the canal](docs/screenshots/ch1-storm-canal.jpg) |
| ![Night: the viaduct](docs/screenshots/ch1-night-viaduct.jpg) | ![Night: the town canal](docs/screenshots/ch1-night-town.jpg) |
| ![Camera: Alongside](docs/screenshots/ch1-cam-alongside.jpg) | ![Camera: Grown-up's eye](docs/screenshots/ch1-cam-wide.jpg) |
| ![The brick-arch culvert with its walkways](docs/screenshots/ch1-culvert-arch.jpg) | ![A narrowboat moored in the town canal](docs/screenshots/ch1-narrowboat.jpg) |
| ![A rower heading for the harbour](docs/screenshots/ch1-rower.jpg) | ![Fishing boats in the harbour](docs/screenshots/ch1-harbour-boats.jpg) |
| ![Papa's empty mooring](docs/screenshots/ch1-mooring.jpg) | ![The lighthouse lit at last](docs/screenshots/ch1-lighthouse-lit.jpg) |

**The run (about 6 to 8 minutes):** Mira folds the boat at her bedroom window and sets it in the gutter outside her
door. From there the boat runs down an English street with a brick railway viaduct on the far side (cafe, chip shop,
launderette and lock-ups in its arches), corner shops, telegraph wires and double yellow lines. It goes down the gutter, past a downpipe outlet, a crushed can, a brick and a hungry
gully grate, and threads a chicane of twigs. It goes under the end pavement into the *Harbour Steps* lane drain, through
Papa's net shed (shelter: the paper dries out, and his oilskin and sou'wester hang by the door), past a broken trash screen, and into the culvert under the harbour
road: a brick tunnel with a horseshoe arch, brick rings at every lamp, a deep water channel down the middle and a stone walkway on each side. Caged lamps hang from the crown, each throwing its light down and ahead in a pool. Animals use the walkways to get at the boat: a rat runs alongside and leaps for it, a spider lets itself down on a thread and rides on the deck, a frog jumps in ahead and its splash rocks the hull. Webs hang in the corners and from the springing, moths circle the lamps, cockroaches work the walls, a mouse bolts for a side drain and bats stream out of the mouth.
The culvert pours over the quay wall into **the town canal**: terraces and shops on both quays, two stone footbridges, a moored narrowboat that leaves only a narrow way past, painted dinghies, a rower going down to the harbour and back, quay steps, lamps and bunting. Ducks, gulls, rising fish and the rower's wash all push the boat about; the bridge arches keep the rain off for a moment.
**The harbour finale:** out of the canal mouth, between a stone pier and the fishermen's pontoon, past moored fishing boats, while a launch crosses the fairway and its wake rocks the boat. At Papa's empty mooring buoy Old Nell, the lighthouse keeper, sees the boat with her lantern, lifts it out and reads Mira's message, and the dark lighthouse is lit for the first time in weeks. The end card shows your time (and best time), the paper's condition, crayons and lucky stars.

- **Real boat physics:** the boat is moved by forces, not scripted speeds. The current drags the hull, the keel resists sliding sideways (so you turn to change lanes), the wind pushes on the paper sail, and the hull heels in gusts and rights itself. A hard knock on a wall creases the hull and a creased hull leaks. A gust that drives you into a wall, or a roll past the limit, sinks the boat.
- **Difficulty:** *Gentle*, *Normal* or *Hard* scales the wind, the cross-currents, how fast rain soaks and how much knocks hurt. The boat doesn't steer itself: eddies wander across every channel and the wind pushes you off line, so you have to keep correcting.
- **Weather:** *Changing* (rain, a storm, the rain stopping, drizzle, in turn), or any one of *Drizzle*, *Steady rain*, *Storm* or *Rain stopping*. Weather sets the rain, the wind and its gusts, thunder and lightning, the fog and the light. The HUD has a wind arrow.
- **Night:** a moonlit night where the street lamps, shop windows, quay lamps and culvert lamps do the lighting.
- **Animals that affect the boat:** a duck's wake shoves it and bumping a duck is a jolt; a gull swooping low heels it with the downdraught of its wings; fish rising make ripples that nudge it; in the culvert a rat leaps at it, a spider drops aboard and a frog's splash rocks it.
- **Real boats:** a narrowboat with its painted cabin, brass portholes, chimney and pot plants; dinghies; a rower; fishing boats with wheelhouses, masts, net drums and buoys; a motor launch. They ride the swell on their moorings, the moving ones give way to the paper boat, and their bow waves and wakes push it and show on the water.
- **Realistic animals:** ducks, ducklings, gulls, rats, mice, frogs, spiders, moths and cockroaches are smooth lofted 3D bodies (`AnimalKit`) with their own shaders: overlapping feathers with sheen and iridescence on the drake, fur with strands and rim light, wet skin and glossy chitin.
- **Checkpoints that are kept:** Mira's door, the lane, Papa's shed, the culvert, the town canal and the harbour. Reaching one saves to the device; *Continue* on the title screen picks up there with the crayons you found and the paper as it was. A bar at the top shows how far along the middle of the water you are, from the door to the harbour, and where the last checkpoint is.
- **Light:** a low evening sun breaks under the rain cloud, so the wet road glares and the posts, poles and viaduct throw long shadows. Underground, light comes only from the lamps.
- **Growth and wildlife:** grass, weeds and ferns are real blade geometry at true scale; wet river pebbles gather at the wall feet; slime and algae line every waterline.
- **The boat is folded from yellow paper** and glows faintly at its edges, so it stays visible in dark lanes, the culvert and at night.
- **Paper and hull are your health.** Rain, knocks and leaks soak the paper; shelter dries it. If it soaks through, breaks up, capsizes or a drain takes it, you restart at the last checkpoint.
- **Collect** Mira's three crayons and twelve folded paper lucky stars along the way; they are saved with each checkpoint, and the best time and most stars are kept.
- **Story through the world:** Mira's chalk drawing, the evening paper, the street plate, the *Kestrel*'s lifebuoy and Papa's oilskin in the shed, and the harbour master's notice.
- **Sound:** rain on open streets and on the tin roof, gutter and channel water, the culvert's echo, the waterfall, thunder with lightning, footsteps, paper folds, squeaks, wingbeats, ducks, gulls and a piano theme. All of it is generated by `tools/gen_audio.py`.
- **Music across the whole chapter:** a piano and string-pad theme on the street, a music box in the lane and the shed, a dark drone with a bowed line in the culvert, an accordion waltz in the town, a tin whistle air on the harbour and a driving storm cue when the weather turns. They crossfade as the boat moves and loop seamlessly; `tools/gen_music.py` generates them.
- **Controls:** the left half of the screen steers (floating stick), and dragging on the right half looks around. On desktop use WASD. The **◎** button cycles the camera: *Chase*, *Waterline*, *Overhead*, *Alongside*, *On board* and *Grown-up's eye*. The camera looks down the water rather than along the bow, so left on the stick always means left across the stream. The title and pause menus set difficulty, weather and time of day; the pause menu also has quality (Low, Medium, High), sound, a performance overlay and a performance test.

## Chapter 2, "The Kestrel" (first playable)
Dawn after the storm. Old Nell sets the paper boat on the water at the foot of the lighthouse slipway, and it goes out to sea to find Papa's boat.

- **The route:** out of the harbour along the breakwater, past the lighthouse and the harbour mouth, round the headland under photo-scanned cliffs and the rock stacks Papa calls *the Teeth*, through a narrow gully under a sea arch (shelter: the paper dries), and across open water past lobster-pot floats, floating wreckage, a launch and a tall ship at anchor, to the *Kestrel*, drifting with her engine dead.
- **Ending:** Papa finds the boat and reads Mira's note, the lighthouse beam shows behind him, the engine coughs into life and the *Kestrel* turns for home.
- **Real swell:** the sea surface is displaced by two travelling wave trains (`Swell`), shared by the water shader, the boat physics and the moored boats. The swell lifts, pitches and pushes the boat, and it grows from the harbour to the open sea.
- **Fishing boats** have weathered paint (a scanned, scratched steel plate projected over the hull and wheelhouse), old tyres for fenders, scanned fish crates and lifebuoys, and a net drum wound with netting.
- **Photo-scanned props and landscape** from Poly Haven (CC0): coastal cliffs, rock shelves, mossy stacks, barrels, crates, lamps, lifebuoys, buoys, a channel marker and a tall ship. `tools/fetch_models.py` downloads them and slims them for phones with gltfpack (fewer triangles, 512 px textures for small props).
- **Sound:** a dawn theme, a surf ambience and the *Kestrel*'s engine, generated by `tools/gen_music.py dawn` and `tools/gen_audio.py sea`.
- **Chapters:** the title screen can switch chapter, the end card has *Next chapter*, and *Continue* returns to the chapter you saved in. Run Chapter 2 directly with `-- --chapter=2`; the autotest and `--shots=DIR` work with it.

## Chapter 3, "Homecoming" (first playable)
Halfway home the fog comes down. Papa can't see his own bow, so the paper boat leads the *Kestrel* back to harbour: Papa follows her yellow through the murk.

- **Lead, don't lose him:** the *Kestrel* follows the paper boat's own track a few boat-lengths astern. Go too fast and he falls back into the fog; go where a fishing boat can't, and he'll try to follow. Three strikes on rock and she's holed (back to the last checkpoint); the HUD shows how she's holding up, and the end card counts the scrapes.
- **The route:** out of a fog bank, through *the Skerries* (rows of rocks with white water between; each row has one gap wide enough for the *Kestrel*, the rest are paper-only), across a bed of kelp that drags at both boats, past the ringing bell buoy and into the harbour mouth, where the lighthouse beam sweeps through the fog.
- **Fog:** sea fog at its own density, whatever the rain is doing; it thins as you come into the harbour and lifts at the end. Out in it the paper slowly takes up the damp. The foghorn sounds every 14 seconds and the bell buoy rings with the swell, both placed in 3D, and the *Kestrel*'s engine grows louder as she closes. The searchlight on her wheelhouse follows you.
- **Ending:** Mira has been waiting on the slipway since the foghorn started. She lifts the boat out and finds *I'M COMING* in Papa's pencil under her drawing; then the *Kestrel* comes alongside, Papa waves, and Old Nell puts the lamp out.
- **New assets:** Mira in her yellow jacket and red boots (`tools/gen_people.py`, from MakeHuman's CC0 body), a foghorn, a bell buoy and an engine loop (`tools/gen_audio.py fog`), and two music cues: a slow fog theme in D minor and a homecoming theme in D major (`tools/gen_music.py`).
- Run it with `-- --chapter=3`; the autotest (it fails if the *Kestrel* is holed on the way) and `--shots=DIR` work with it. CI plays it through on every push.

## Chapter 4, "The Regatta" (first playable)
Midsummer. The valley races its toy boats every year, from the reservoir in the hills down the river to the town, and this year Mira enters the paper boat that found the *Kestrel*. Five rivals: Leo's clockwork tin steamer, Sami's bath-toy tug, the twins' cork raft, Ines's racing yacht and Max's RC speedboat.

- **A race:** a 3-2-1 countdown on the start line, then places count. The HUD shows your place (*2nd of 6*), a toast when someone gets past you or you pass them, and each skipper has something to say the first time you beat them. Rivals ride the current at their own pace (the steamer is steady, the yacht quick in open water, the cork raft slow but unstoppable, the RC boat fast on the straights and stalled by rough water), keep to their lanes, take their own side at each split, and shove the paper boat if you meet. The field is kept close, so it is a race to the end.
- **The course:** the reservoir in a bowl of green hills, over the dam's stepped spillway, under the valley road through a concrete culvert, across the water meadows (willows, oaks and alders, buttercups and poppies on the banks, people waving, fish jumping), the old stone mill on its island (left: the calm mill race under the mill floor, past the turning waterwheel; right: over the weir, fast and rough), a limestone gorge with rapids, a rock pillar that splits it into *the Gut* (smooth and quick, but the dam's sluices send a surge down it) and the rocky main channel, the *Needle's Eye* rock arch, and into the town at sunset: stone quays, footbridges, bunting, the crowd, and paper lanterns that light up as the sun goes down. The finish is under the Regatta Bridge.
- **Prizes:** 150 caps for first, down to 20 for sixth; the best place and time are saved. It never rains on the regatta, whatever the weather setting.
- **New assets:** five toy boats (`ToyBoats`), oaks, alders and willows (`TreeKit.broadleaf_mesh`), leaf, willow and wildflower textures (`tools/gen_summer.py`), a concrete tunnel style, and two music cues: a reel for the race and a waltz in the town (`tools/gen_music.py`).
- Run it with `-- --chapter=4`; the autotest prints the place the autopilot finished, and `--shots=DIR` renders every stretch with the rivals round the boat.

## Chapter 5, "The Lamp" (first playable)
The great lamp in the harbour lighthouse is cracked and failing, and the only spare glass is in the old boathouse under the island light, past the tide race. The *Kestrel* takes Mira out to the edge of the race at night; the paper boat goes the rest of the way, trailing the end of her kite string with a paperclip hook on the stern.

- **Night:** moonlight on the water ahead, the harbour light flickering behind you (dark, light, dark), the *Kestrel*'s riding lights, and plankton that glows in the boat's wake. It is always night and always clear in this chapter, whatever the settings.
- **The string:** every metre the boat sails pays out a metre of string from Mira's reel (250 m; the HUD shows what's left). Wander, spin in a whirlpool or go the long way and you pay for it; if the reel runs out before the boathouse, it's back to the last checkpoint. The string lies on the water behind the boat all the way back to the *Kestrel*.
- **The course:** open water off the harbour, past winking buoys; the **tide race**, where the current sets you sideways, the waves stand up short and steep, and three **whirlpools** pull the boat in and spin it (stay in the dark eye too long and it goes under); the **reef**, split by a spine of rock into *the Teeth* (rocks to weave through, but the tide carries you along) and *the Back Door* (open water, until a big ocean set breaks across it behind you); the island's **cove** under black cliffs with seabirds asleep on the ledges; the **sea cave**; and the old **boathouse**, its roof half fallen in and the moon shining down on a wooden box on a cork float.
- **Ending:** the paperclip catches the box's rope handle; far away on the *Kestrel*, Mira feels the tug, and Papa pulls the box out through the cave with the paper boat riding on top. By one o'clock Old Nell has the new glass in, and the beam swings out steady over the bay. The end card counts the string to spare and sets up Chapter 6.
- **New assets:** a whirlpool shader, the island (`Ch5Land`), the old light and the boathouse, and a slow 6/8 sea-song for the crossing (`tools/gen_music.py lamp`).
- Run it with `-- --chapter=5`; the autotest prints how much string the autopilot had to spare, and `--shots=DIR` renders every stretch.

## Chapter 6, "The Drowned Village" (first playable)
The keeper's chart leads up the coast to Saltmere, a fishing village the sea took fifty years ago when a great storm broke its sea wall. At low tide its streets are only a hand-span deep; roofs, chimneys and the church spire stand out of the water. The chart marks the church tower and says just "the bell". The *Kestrel* anchors outside the wall and the paper boat goes in.

- **Houses on raised footways:** the doors open onto flagstone pavements with granite kerbs a hand above low water, weed on the kerb faces where the tide washes them.
- **The tide:** the HUD shows it beside the stars. On the way in the water is low: cobble humps, kerbs, sunken rowing boats and the pew backs stand out of it, so the way through is narrow. When you take the tin the tide turns and the water climbs steadily. The flood runs in against you, and things that blocked the way go under one by one: the garden walls, then the sea wall itself, so you sail out over the top.
- **The lychgate:** the way out of the churchyard is under the lychgate's low beam. Once the tide turns, the HUD counts down until the water is too close to the beam to fit under. Miss it and you go back to the churchyard.
- **The route:** in through the gap the storm broke in the **sea wall**, then the **high street**, past shop signs just above the water and lamp posts standing up out of it. The old **ropewalk** splits the lanes: **Fish Lane** (quick, with cobble humps to weave between) or **Chapel Row** (sunken rowing boats). Then the **square**, with its market cross and a gull minding it. Through the west door into the **church**: light through tall windows, pews either side of the aisle. Finally the **tower**, where the bell hangs high up in the dark and a little tin is tied below its rope's tail, just above the water.
- **The way out:** the **churchyard** and the lychgate, the **back lanes** filling up, the **gardens** going under, over the sea wall, and out to the *Kestrel*.
- **Ending:** the tin is a rusted tobacco tin with FOR NELL scratched in the lid. Papa won't open it. Behind them the sea fills Saltmere again until only the roofs and the spire are left, and the bell is still swinging. The end card has the letter inside, from the old keeper to his daughter, Nell. That night her barometer falls faster than she has ever seen it fall, which leads into Chapter 7.
- **New assets:** the village (`Ch6Land`: stone cottages, the ropewalk, the church and tower with a bell on its headstock, the churchyard, sheds and garden walls, hills behind) and a slow 3/4 music-box tune (`tools/gen_music.py saltmere`). Houses now have gable ends and back walls, so they are closed from every side.
- Run it with `-- --chapter=6`; the autotest prints the tide when the autopilot reaches the *Kestrel*, and `--shots=DIR` renders every stretch at low and high water.

## Chapter 7, "The Last Light" (the last chapter; the story ends here)
The worst storm in fifty years, with the whole fleet still at sea: the *Mary Ann*, the *Puffin*, the *Harvest Moon* and the *Kestrel*, with Papa aboard. At nine o'clock lightning strikes the island and the great lamp goes out. Nobody can find the way in between the rocks without it. Nell remembers her father's letter ("I'm going to ring the bell"): fifty years ago, on a night like this, the bell of Saltmere brought the boats home. She and Mira take the launch up the coast. The storm has pushed the sea up over Saltmere's doorsteps and the launch can't get through the wall, so Mira's little boat goes in, whichever one you sail (paper, wooden, RC or Nell's letter, chosen in the shop).

- **The storm:** night, rain and a full gale, with lightning the only light apart from the launch's searchlight on the gap in the wall. The sea surges in through the breach and drains out again, pushing you up the high street and then back.
- **The route:** the first half of Saltmere at storm height: the breach, the high street, Fish Lane, the square, the church and the tower. The churchyard door is shut tonight.
- **The bell rope:** in the tower the rope's tail lies in the water. Catch it, then paddle back down the aisle to haul on it. The bell swings over and rings, and the rope drags you back under it. Each ring turns one boat for home; the HUD counts the rings.
- **Ending:** the bell rings out over the storm and the masthead lights pass the wall one after another, the *Kestrel* last of all. She turns in to the launch and Papa waves from the wheelhouse door. The next evening, on the island, Old Nell sets the torn paper boat in the lamp-room window and throws the switch. The lamp blazes, the beam swings out over the sea, and each time it passes the window the shape of a little paper boat sails across the low cloud. "The End", the credits, and then a week later Mira at her window folding a new boat ("for the next storm"). The end card marks the story finished.
- **New assets:** the island lighthouse (`Ch7Ending`: a rock island with scanned boulders, a whitewashed tower, a gallery and railing, a glazed lantern with a brass lamp, and a rotating beam (`shaders/beam.gdshader`, `beam_spot.gdshader`) that carries the boat's shadow). Two new music cues: `lastlight` for the storm and `light` for the ending (`tools/gen_music.py`).
- Run it with `-- --chapter=7`. The autotest prints each ring of the bell, and `--shots=DIR` (or `--only=intro|play|end`) renders the intro, every stretch, the rope, the fleet, the lighthouse, the credits and the coda.

### Across all chapters
- **Shadows on the water:** the sun's shadows (walls, houses, boats, the paper boat itself) fall on the water as well as on the ground, softer by moonlight and under cloud.
- **The boat sits in the water:** a darker patch the shape of the hull's waterline, with a thin bright line where the water climbs the paper.
- **Hard knocks ship water:** hitting a wall, a quay edge or something solid in the water fast slops water in over the side (the wet gauge jumps, "Water over the side!"), and a hard hit on a wall's edge can roll the boat over.
- **The tide:** water that meets the sea (Chapter 1's canal and harbour, and the sea in Chapters 2, 3 and 5) rises and falls a hand's breadth over a few minutes, with the moored boats, ducks and everything afloat riding it. Saltmere's tide in Chapter 6 is the big one.
- **Boat names:** every fishing boat in the harbours carries its own sign-written name (*Kestrel*, *Mary Ann*, *Puffin*, *Sea Holly*, *Harvest Moon*, *Bonny Lass*), painted letter by letter along the sheer line so it sweeps up with the bow and follows the hull's curve, cream on dark hulls and black on pale ones, darkening as the rain wets it.
- **The town canal (Chapter 1)** has things adrift to weave between: a baulk of timber, a lifebuoy, a jerrycan, a crate and a half-sunk oil drum, with duckweed in the still corners.
- **Wildlife:** families of ducks paddle about off the course line in Chapters 2, 4 and 6 as well as 1 and 3.
- **People:** Mira, Papa and Nell have hair that thins into strands at the hairline instead of ending in a cut edge, smaller, more natural eyes and softer lashes, and matt skin; Nell's coat is wool.

### Longer chapters: new landscapes, split paths, tunnels
- **Chapter 2** now climbs inland before the open sea: a sea loch, a canal lock up into the mountains, a burn running down through the forest, then an island that splits the stream (a fast chute on the left, gentle pools on the right) and a waterfall. Over the ridge is a desert town on the coast (a fictional one): a sandy wadi, the stone *falaj* channel through a palm grove, a canal through the new town (souk arcade on one side, promenade on the other), and a creek full of water taxis.
- **Chapter 3** opens in the north, in a glacier lagoon: bergs split it into wide water for the *Kestrel* and a crack just wide enough for paper. Black-sand outlet with ice floes riding the current, basalt columns, then an old ship canal cut through the forest, a pond with an island and a backwater, and out into the fog.
- **Every landscape is entered through its own tunnel** (`TunnelKit`): a rock cave under the headland, a sandstone tunnel through the ridge into the desert, an arch of glacier ice, and a brick canal tunnel with lanterns into the forest. Each has its own lighting and echo, and shelters the paper from the rain.
- **Waves to outrun:** take the chute in Chapter 2 and a flash flood comes roaring down it behind you; take the crack in the ice in Chapter 3 and the glacier calves, sending a wave after you. Paddle hard for the far end, or the wave breaks over the boat and sinks it. On the safe branch it only rocks you.
- **Things in the water:** fish leap across your path (a swirl on the surface and a boil of droplets warn you a second before; the fish are big and silver-green with eyes, a mouth and a forked tail; one landing on the boat knocks it sideways and splashes the paper), floes and bergs to steer round, rocky banks. Birds wheel over the loch, the mountains, the desert and the lagoon. Rowing boats go to and fro on the loch, the canal basin and the reservoir, and rowers sitting in moored boats paddle slowly to hold their place.
- **Story:** each chapter's end card tells what happens next and leads into the following chapter.
- Boat names are painted on the hulls (no floating labels), and every hull's two sides now close cleanly at the bow stem.

### Bottle caps and the boat shop
- **Bottle caps** float in trails along every route (picking them off the water is how you earn them; Paper Run banks one every 4 m). The HUD shows the caps picked up this run and the total banked.
- **Boats** (title screen *Boats ›*, or *Shop* in the pause menu): the *Paper boat* (free); cheap paper folds: the *Paper tub* (40 caps; slow, hard to tip), the *Tall-sail fold* (60; quicker, tips more), the *Waxed paper boat* (90; crayon wax, soaks slower), the *Cereal-box boat* (120; takes knocks) and the *Paper catamaran* (150; two hulls and a lolly stick, steady); the *Paper canoe* (200 caps; quicker, tips more easily), *Nell's letter* (100 caps, on sale once the story is finished: the boat Mira folds from the old keeper's last letter, the pencil writing still on it; soaks slowly and takes a knock), the *Wooden toy boat* (1,200 caps; varnished pine, hardly soaks, shrugs off knocks) and the *RC speedboat* (2,500 caps; sealed, fast, with a **boost** button that throws a jet of water off the stern while the battery lasts, then recharges).
- **Getting unstuck:** when the wooden boat or the RC boat is pinned against something it shoulders itself free, but each time strains the hull. The wooden boat manages it 3 times and the RC boat 5 times per life; after that the hull cracks and it sinks. The toast tells you how many are left.
- **The wet gauge** (top left): a round tank that fills as the paper soaks, with a little boat riding the waterline and a red line where it goes down. It turns red and pulses past 80%, with *sinking soon!* beside it.
- **Checkpoints** are marked on the water by a pair of orange floats with pennants, one each side; the pennants turn gold once the checkpoint is saved.

### Controls and the pause menu
- **Steering, three ways**, picked from the pictures at the top of the pause menu: *Joystick* (drag on the left of the screen), *Buttons* (◀ ▶ bottom left; both together go straight ahead) or *Tilt* (tip the phone left and right; however you hold it when you choose is straight ahead). Drag on the right of the screen looks around in every mode. The choice is saved.
- **Pause menu:** the control pictures, *Resume*, music and sound icons that turn each on and off, *Shop*, *Settings ›* (restart, difficulty, weather, time of day, quality, performance) and *Quit to title*.
- Tilt steering uses the phone's accelerometer; it has only been tested in code and in the desktop build, not yet on a phone.
- `godot --path godot -- --chapter=2 --shots=DIR --only=ui` renders the pause menu, the shop, the chapter list, the boat folded from Nell's letter, the RC boost, the flash flood and a fish leap.

Chapter 1 also uses the scanned props now: a fire hydrant, bins, bin bags, a manhole cover and a lost bath duck on the street; tyre fenders, a lifebuoy, crates, barrels, a channel marker and a navigation buoy at the harbour; and a scanned storm lantern for Old Nell.

## Reasons to come back
- **Lucky-star bank:** every finished run banks the lucky stars you found, plus 3 for finishing and 2 more if the boat never sank. The bank is never spent; as it grows, new **boat papers** unlock: *Evening paper* (15), *Postbox red* (30), *Sea glass* (50), *Kite blue* (75) and *Gold foil* (110). Pick one with *Boat paper* on the title screen.
- **Daily challenge:** one a day, the same for everyone: a chapter and a goal, such as *finish without sinking once*, *find 8 lucky stars*, *finish in under 6:30*, *keep the paper above 60%*, or finish in the storm, on Hard or at night. Doing it banks a bonus of 10 stars, plus 2 for each day of your streak (up to 7). Miss a day and the streak starts again.
- **Three-star stretches:** every stretch between checkpoints is scored as you reach the next one. One star for getting through, two if the boat never sank on the way, three if it also beat the par time. The checkpoint banner shows the stars and your time against par; the end card lists every stretch, and the best for each is kept. Every new star you earn on a stretch banks a lucky star.
- **Paper Run (endless):** from the title screen. The sea never ends: it is laid down a stretch at a time ahead of the boat and cleared away behind it. The further out you get, the faster the tide, the narrower the gaps and the bigger the swell. Dodge scanned rocks, storm wreckage (crates, barrels, jerrycans, tyres, boxes), channel markers, moored fishing boats and gulls that lift off the water as you pass; follow trails of lucky stars between them. Two finds help for a while: **candle wax** seals the paper (no soaking, no creasing, no capsizing) and a **fridge magnet** pulls in every star nearby. Score is metres plus 10 a star; the best is kept, and every 100 m and every star is banked. When the boat goes down you may spend 5 banked stars, once a run, to keep going.
- **The story's landmarks in Paper Run:** each chapter you finish adds a landmark that turns up now and then beside the endless sea, and the HUD names it as you pass: the end of the harbour wall at home (Ch 1), the *Kestrel* at anchor with Papa waving (Ch 2), ice floes and a berg (Ch 3), a regatta mark and a launch (Ch 4), a sea stack with its gull (Ch 5), a drowned church tower and cottage roof (Ch 6) and the island lighthouse, lamp lit (Ch 7). They are solid, so steer round them. Built in `scripts/world/run_scenery.gd`; `--chapter=0 --shots=DIR --only=scenery` films each one.
- **Chapter select:** *Chapters ›* on the title screen lists all seven with a tick for each one finished, your best time and best stars, and a *Play* button. Once Chapter 7 is done it also says the story is finished and points to Nell's letter in the shop.
- Logic lives in `scripts/core/rewards.gd` and `scripts/chapters/paper_run.gd`; `tools/test_rewards.gd` checks the rewards (CI runs it). Start the run directly with `-- --chapter=0`; the autotest (`-- --chapter=0 --autotest`) sails 800 m on autopilot and checks that the start is fair and that hazards are cleared behind the boat, and `--shots=DIR` renders it.

### How it's built (reusable for later chapters)
| Folder | What it holds |
|---|---|
| `scripts/core/` | `WaterCourse` (a chain of channel reaches: flow, width, cover, drops), `BoatController` (force-based hull physics: water and air drag, keel, heel, wall strikes, leaks, capsize, soaking, falls), `Weather` (rain, wind and gusts, thunder, changing over time), `SaveGame` (settings and checkpoints on the device), `ChaseCamera` (follows within each reach's walls and ceilings, cinematic shots), `TouchControls`, `RainFX`, `DebrisField`, `GameHUD`, `AudioDirector`, `Quality` |
| `scripts/world/` | `AnimalKit` (lofted animal bodies and their feather, fur, skin and silk materials), `PersonKit` (realistic people built from MakeHuman's CC0 body: skin, eyes, hair and fabric shaders, bone poses such as rowing, steering and holding a lantern), `BoatKit` (narrowboat, fishing boat with wheelhouse kit, varnished launch, clinker rowing boat, their crews and the lighthouse keeper), `BoatTraffic` (moored and moving boats, their wakes and colliders), `Critters` (mice and bats that react to the boat), `Wildlife` (moths, midges, webs and spiders, cockroaches, a ledge rat, a dropping spider, a frog, ducks, gulls and fish; the ones on the water push the boat through its physics), `TownKit` (stone footbridges, dinghies, quay steps, bollards, bunting), `StreetKit` (street plus dressing: poles and wires, road markings, cones, bikes, guard rail, tower blocks), `ViaductKit` (railway arches with shops), `Buildings` (terraced houses and shopfronts), `ChannelKit` (drainage channels including trapezoid ones, lids, the arched brick tunnel with walkways and rings, waterline algae, water), `ShelterKit`, `HarbourKit`, `Props`, `Mats`, and `WorldBuilder` (merges geometry per material and zone to keep draw calls low) |
| `scripts/chapters/` | `chapter_1.gd` describes the course, obstacles, story beats and sound zones; `ch1_intro.gd` holds the opening |

To make a new chapter, write a new `chapter_N.gd` that describes its course and calls the same kits.

### Run and test
- Open `godot/project.godot` in Godot 4.8, or install the APK from the **Paper Sea (Godot)** workflow run on GitHub Actions (the `paper-sea-android-debug-apk` artifact).
- `godot --headless --path godot -- --autotest` plays the whole chapter on autopilot through the real physics and fails if the boat doesn't reach the harbour (add `--weather=storm` or `--difficulty=hard` to try other conditions). CI runs this on every push.
- `godot --headless --path godot -- --controltest` checks that the boat answers the player through the real input path: keys and a touch drag steer it left, right, ahead and back against the current, the bow turns, a storm blows it off line, there's no wind in the culvert, a hard knock creases the hull, a big roll capsizes it and a small one rights itself.
- `godot --path godot -- --shots=DIR` renders the review screenshots (the `paper-sea-screenshots` artifact).
- `python3 -I godot/tools/fetch_assets.py` downloads the CC0 materials ([Poly Haven](https://polyhaven.com), see `godot/assets/CREDITS.md`). `tools/gen_textures.py` and `tools/gen_story_textures.py` generate the paper, leaf and story textures. `python3 godot/tools/gen_people.py` (needs `numpy scipy fast-simplification pygltflib`) rebuilds the people in `godot/assets/people/` from MakeHuman's CC0 files, and `godot --path godot -- --people=DIR` renders them and the crewed boats for review. `godot --path godot -- --boats=DIR` renders every boat and the traffic cone close up. The boats are built in code (`scripts/world/boat_kit.gd`): lofted hulls with bulwarks, gunwale rails and rubbing strakes, cabins and fittings with rounded edges and smooth shading, an outboard motor, scanned crates, tyres and lifebuoys. The traffic cone is a lathed shell with a micro-prism reflective sleeve, a rounded-square rubber base and per-cone road grime. Poly Haven has no modern small boats or cones to scan from.

The web prototype below (`src/`) is kept only for reference.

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
