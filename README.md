# Meridian

![Meridian gameplay](docs/review/relay/spillway.png)

Open this directory’s [project.godot](project.godot) in Godot 4.7 and press **F5**. The spillway, machine hall and ridge form one connected map. Open **M** or **Tab** to see your position, cleared routes, gates and collected shards. Choose **Esc → Controls** for bindings and a hint for the current puzzle.

**Play** starts your first run. **Continue** opens the most recently saved run. **Saves** has three independent slots, with your existing save in slot one. Choose an empty slot to start a separate run. Choosing **New game** on a used slot asks before replacing it. Use **Esc → Main menu** to switch slots. Navigate with the mouse, arrow keys, W and S, or the D-pad.

## Web build

Install the export templates for your Godot version, then run these commands from the project directory:

```sh
mkdir -p release/web
godot --headless --editor --import
godot --headless --export-release Web release/web/index.html
```

Serve the exported files together over HTTP or HTTPS. The single-threaded Web preset uses the Compatibility renderer and [Meridian’s HTML shell](web/meridian.html). The loader and title menu share the [waterwheel artwork](assets/relay/menu/waterwheel.png). Publish the generated `index.png` alongside the HTML so the artwork appears while the game downloads.

## Finding a route

Travel east from the spillway. Complete a full turn at the water clock to power the east lift. The machine hall runs west toward the flywheel. You can also take the open shaft between Stepping stones and The sluice. Hold **W** and tap **E** for each successive pin. Steer left as you reach the last pin. The west lift needs the water clock, generator and flywheel. On the ridge, ride the middle lift down to unlock a shortcut.

Press **F** at a lift. Once you’ve crossed a puzzle, hold **S** and press **F** at its entrance or exit to ride the return rail. Progress saves at checkpoints, when powering machinery or collecting a shard, on pause and on exit. A new run resets the map and collectibles. Older saves resume from the equivalent checkpoint.

## Getting across the first gap

Hold **D**, tap **Q** or **L** near the ring, then keep holding **D**. When the courier swings up the right side and rises above the ledge, press **Space**. For the shard, stay in orbit and travel over the top first.

- Holding one direction keeps the turn going, even when the courier is sideways or upside down. Press the opposite key to reverse. Release to coast. After a short coast, the next direction uses the screen tangent if it is clear.
- Anchor activation accepts a tap up to 160 ms early. Use **Space** or the anchor key again to launch. With two rings in reach the unpowered ring takes priority.
- A gold track around the hub means the door needs power. Complete a full turn on each marked ring. Reversing unwinds partial progress. Completing a gate saves its powered state.
- Grapple with **E**. You keep your pull speed as you pass the pin. Let go of the movement keys to coast, press the opposite direction to brake, or catch another pin or ring in flight.
- Shards are optional. The gold pin with a hanging cable is a grapple target. Mint posts mark open crossings.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move and aim | WASD or arrows | Left stick or D-pad |
| Jump or leap out | Space or Z | A |
| Dash | Shift or X | B |
| Anchor | Q or L | RB |
| Grapple | E | X or RT |
| Climb | Hold C and move up | Hold LB and move up |
| Carry or drop a cell | F | Y |
| Launch | Tap F for preset, hold and aim with WASD | Tap Y or hold and aim with right stick |
| Lift or return rail | F or Down + F | Y or Down + Y |
| Map | M or Tab | Pause menu |
| Retry | R | Back |
| Pause | Esc | Start |
| Navigate menus | Arrows and Enter | D-pad and A |

## Writing the story

Edit [story.gd](scripts/relay/story.gd). The keys in `INTRO` are zero-based site numbers. For instance, this shows a two-line introduction at the spillway and another before the machine hall.

```gdscript
const INTRO := {
    0: "First line\nSecond line",
    5: "A new chapter",
}
```

Each introduction pauses play and the timer until Space, Enter or A. Introductions appear on the first visit to a site. Keep each entry within six lines of 90 characters each. The story is empty by default.

## Editing the world

Open [landscape.tscn](scenes/relay/landscape.tscn) in the 2D editor. Each bank or connector is a Path2D. Edit its Curve2D handles to change the rendered surface and collision chain together. Keep the points ordered left to right, match the ends of adjacent banks, and preserve the gap between Link1_1 and ShaftEast. The campaign assembles all sites at startup.

[rooms.gd](scripts/relay/rooms.gd) holds local positions for puzzle devices, checkpoints and story sites. [atlas.gd](scripts/relay/atlas.gd) maps these into world coordinates, including the mirrored machine hall. [links.gd](scripts/relay/links.gd) contains the climbing pins, lifts and reactive plants and cables. The [art notes](docs/relay-art.md) describe the lighting and pixel grid. The original score is in `assets/relay`. Rebuild it with `python3 tools/score_relay.py` using NumPy and FFmpeg.

## Campaign checks

Run from this directory. The two route runs use movement actions from spawn through the end screen. Test saves are isolated from the player save.

```sh
godot --headless --fixed-fps 60 --script res://tests/relay_title.gd
godot --headless --fixed-fps 60 --script res://tests/relay_camera.gd
godot --headless --fixed-fps 60 --script res://tests/relay_animation.gd
godot --headless --fixed-fps 60 --script res://tests/relay_controls.gd
godot --headless --fixed-fps 60 --script res://tests/relay_save.gd
godot --headless --fixed-fps 60 --script res://tests/relay_branch.gd
godot --headless --fixed-fps 60 --script res://tests/relay_footing.gd
godot --headless --fixed-fps 60 --script res://tests/hook_momentum.gd
godot --headless --fixed-fps 60 --script res://tests/relay_route.gd
godot --headless --fixed-fps 60 --script res://tests/relay_route.gd -- --collect
```

## Recording a run

Godot's movie writer can record the whole route with all 15 shards in fullscreen. The input driver starts a fresh run with saving disabled, records the in-game music and effects, and holds the ending for a moment. The output AVI can be converted to H.264 with FFmpeg.

```sh
godot --fullscreen --disable-vsync --fixed-fps 30 --write-movie /tmp/meridian.avi --script res://tests/relay_route.gd -- --collect --record
ffmpeg -i /tmp/meridian.avi -c:v libx264 -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart meridian.mp4
```

The following notes describe historical control schemes. Use the table above for the current campaign.

