# Endless Runner

A 2D physics driving game in the spirit of *Hill Climb Racing*, built with Godot 4.4
(GDScript, Compatibility renderer, Web export). You drive a custom-built rig over
endless procedural hills, collect coins and fuel, and the only thing that ends a run
is running dry or landing on your roof.

The point of the game is the garage: **every physical property of the vehicle is a
slider.** Body length and height, ground clearance, wheelbase, wheel radius, chassis
mass, engine power, tire grip, suspension give, fuel tank, dual rear tires, rear wing,
and the paint/rim/accent colours. Those values are not cosmetic — they build the rigid
bodies, so a long low speedster and a short-wheelbase monster truck really do drive
differently.

## Play

Open the exported build in a browser (desktop or mobile), or run it from the editor.

| Action | Keyboard | Touch |
| --- | --- | --- |
| Accelerate | `→` / `D` | right pedal |
| Reverse / brake | `←` / `A` | left pedal |
| Start / retry | `Enter` / `Space` | tap **DRIVE** |
| Pause | `Space` / `Esc` | `II` button |

In the air the same pedals pitch the chassis: throttle rotates the nose up, brake
rotates it down. Land wheels-first.

## Run it

Requires [Godot 4.4](https://godotengine.org/download) (standard build, no .NET).

```bash
# play from the editor
godot --path godot

# or export the web build (needs the Web export templates installed)
godot --headless --path godot --export-release Web ../game/index.html

# serve the export (correct MIME types, gzip, ETags)
python3 tools/serve.py                  # http://127.0.0.1:12000
python3 tools/serve.py --bind 0.0.0.0   # reachable from another machine
```

## Headless smoke test

The game can drive itself with no window, which makes the physics testable in CI:

```bash
godot --headless --path godot --fixed-fps 60 -- --sim
godot --headless --path godot --fixed-fps 60 -- --sim --preset=2
```

It prints one line per simulated second (position, speed, fuel, chassis rotation,
ground contact) and exits after 90 s or on game over. `--preset=N` picks an entry from
the garage preset list so each build can be checked. A stock rig should cover well over
1000 m in that window; a run that stalls on a hill shows up immediately.

## Layout

```
godot/
  project.godot        # 800x600, canvas_items stretch, GL Compatibility
  export_presets.cfg   # single-threaded Web export -> ../game/index.html
  main.tscn            # single root node, everything else is built in code
  main.gd              # state machine (garage / run / game over), camera, input
  car.gd               # rigid body rig: chassis + wheels on pin joints, motor, air control
  car_art.gd           # shared vector drawing (live car and garage preview)
  terrain.gd           # endless chunked terrain, coins and fuel pickups
  garage.gd            # customisation screen, one slider per physics parameter
  hud.gd               # distance, coins, fuel, speed, pedals, game-over card
  backdrop.gd          # sky gradient, sun, clouds, parallax hills
  tuning.gd            # parameter ranges, presets, derived stats
  save.gd              # coins / best distance / current build in user://climb.cfg
  ui.gd                # small styling helpers
tools/serve.py         # static server for the exported build
```

## How the driving works

The chassis is a `RigidBody2D` with a capsule collider (rounded ends so it rides over
crests instead of high-centering). Two wheels are `RigidBody2D` circles on `PinJoint2D`
axles; the joint's `softness` is the suspension slider, and chassis/wheel collisions are
excluded from each other. Each physics tick a P controller applies torque to the wheels
toward a target angular velocity, so engine power sets the torque ceiling and top speed,
wheel radius converts that speed to a target spin, and tire grip is the wheel friction.
When no wheel touches the ground the pedals instead apply torque to the chassis.

Terrain is generated from a seeded sum of sines plus `FastNoiseLite`, sampled every
24 px into chunked `ConcavePolygonShape2D` colliders that are created ahead of the car
and freed behind it. Coins and fuel cans are spawned deterministically as chunks are
created. The visual is redrawn from the same height function, so what you see is what
you collide with.

Coins earned in a run are added to a persistent wallet, and the best distance is kept
per install (`user://climb.cfg`, IndexedDB in the browser).

## Bonus: LAUDE KA CHUNAV (browser satire runner)

`chunaav-runner/index.html` is a self-contained 18+ political-satire endless runner.
It is plain HTML5 canvas: no build step, no dependencies, no assets.

You ride a scooter through an Indian election, dodge EVMs, cows, CBI vans, police
barricades and press mics, collect votes and black money, and unleash a gaali bomb
when the meter fills. Four netas (MODI JI, DIDI JI, BHAIYA JI, NETA JI), a day/night
cycle, a recurring **CID CHASE** event, jumla-flavoured power-ups (56-inch shield,
chai slow-mo, IT-cell magnet) and a very rude game-over roast generator.

```bash
python3 -m http.server 12000 --bind 0.0.0.0 --directory chunaav-runner
# open http://127.0.0.1:12000/
```

| Action | Keyboard | Touch |
| --- | --- | --- |
| Jump / double jump | `Space` / `↑` / `W` | tap |
| Slide | `↓` / `S` | swipe down |
| Gaali bomb (meter full) | `G` | GAALI button |
| Pause | `P` / `Esc` | `II` button |
| Mute | `M` | speaker button |

Best score and selected neta are stored in `localStorage`.

### Story mode: SCANDAL FILES

Press **STORY MODE** on the title screen (or `S`). Six chapters, each a fictional
composite inspired by a documented Indian political-corruption case:

1. Spectrum of Greed (2G-type)
2. Games of Glory (CWG-type)
3. Coal in the Soul (coalgate-type)
4. The Fodder Files (fodder-type)
5. Caught on Tape (Narada-type)
6. Bonds of Power (electoral bonds-type)

Each chapter has storybook panels, a choice that moves **POWER / PAISA / JANTA**, and a
short runner challenge. Clear the run for +1 POWER; fail or skip for -1 JANTA. Choices
and runs lead to one of five endings (JANTA KA NETA, SWISS VAULT, CHAIRMAN, JANTA NE
NIKAAL DIYA, COALITION OF VIBES).

| Action | Keyboard |
| --- | --- |
| Advance panel / continue | `Space` / `Enter` |
| Choose option | `1` / `2` / `3` |
| Start run | `Space` on the challenge screen |
| Skip run | `X` |
| Retry failed run | `R` |
| Sources: next / prev / back | `→` / `←` / `Enter` |
| Ending: play again / sources / menu | `1` / `2` / `3` |
| Back to menu | `Esc` |

Deep links for QA or sharing: `?story`, `?chapter=3`, `?choice`, `?runprompt`,
`?storyrun`, `?ending`, `?sources`.

The story uses fictional netas only. The **Sources** screen lists the real cases that
inspired each chapter, with legal status and links to public summaries; follow those
links for primary judgments and reports. No real person's private life is depicted.

### Sound

- Every click/tap (and `Space`) plays a random meme SFX: vine-boom style drop,
  airhorn, record scratch, censor beep, slap or a deadpan "bruh".
- The title screen has a **MEME SOUNDBOARD**: BOOM / HORN / BRUH / DUN / SCR / CID.
- **CID CHASE**: the first chase starts at ~90 m, then every ~650 m. A CID officer on
  a scooter pulls up behind you for 7 seconds, siren blaring, shouting meme lines (`AE CHATRI!`, `KUCH TOH GADBAD
  HAI`, `DAYA, DARWAZA KHOLO!`, `EK GAAND PE LAAT MAARI NA?`). Survive and you get
  +300 and +50% points during the chase.
- CBI vans trigger a siren + `CBI! RUKO! <gaali>`.
- The gaali bomb is an airhorn + record scratch + shout; game over speaks
  `Zamaanat zabt! <gaali>`. `M` or the speaker button mutes everything.

To use real meme clips (only ones you have the rights to), drop them in
`chunaav-runner/sounds/` and edit `CUSTOM_SOUNDS` near the top of the script:

```js
var CUSTOM_SOUNDS = {
  gaali: ["sounds/gaali1.mp3", "sounds/gaali2.mp3"],
  cid: "sounds/cid.mp3",
  hit: "sounds/hit.mp3",
  bomb: "sounds/bomb.mp3",
  coin: "sounds/coin.mp3",
  jump: "sounds/jump.mp3",
  boom: "sounds/vine-boom.mp3",
  dun: "sounds/dun-dun-dun.mp3",
  bruh: "sounds/bruh.mp3",
  scratch: "sounds/scratch.mp3"
};
```

Custom clips take priority over the built-in synthesized sounds.

### Deploying

The repository root now has a small `index.html` that redirects to
`chunaav-runner/`, so a static host (Vercel, Netlify, GitHub Pages) can serve the
repo root directly. Vercel preview deployments may still show
"Protected by Vercel Authentication"; that is project-level Deployment Protection,
not a game crash. Turn it off in Vercel → Project → Settings → Deployment
Protection, or use the preview while logged in.
