# Aryan Kart

An arcade kart racer for Godot 4.8 and Windows x64. The game adapts the main racing lines from the supplied `mk64-master` source tree. It builds its own roads, scenery, drivers, textures, HUD, engine sounds and effects. No ROM or asset extraction is required.

## Play

Run `build/AryanKart.exe` if you have the local Windows build. For source checkout, import `game/project.godot` in Godot 4.8 and press **F5**. The build directory is ignored by Git.

Use **W/S**, **up/down** or the **D-pad** to select a row, **left/right** to change it and **Enter/A** to confirm. **Esc/B** goes back. **F11** toggles fullscreen. In solo races either keyboard layout below works.

Choose **2P split screen** to race on the same PC. The upper view is P1. Two pads are assigned automatically. With one connected pad the **Gamepad** row switches it between P1 and P2. Both sets of keyboard controls remain available. On a keyboard that limits simultaneous keys, use a controller for one player.

| Action | Controller | P1 keyboard | P2 keyboard |
| --- | --- | --- | --- |
| Steer | Left stick or D-pad | A / D | Left / Right |
| Accelerate | RT or A | W | Up |
| Brake, then reverse | LT or B | S | Down |
| Drift | RB | Space | Shift |
| Use item | X | E | Ctrl |
| Recover to center | Y | R | Backspace |
| Look behind | LB | Q | Slash |
| Pause | Start | Esc or P | Esc or P |

## Custom drivers

1. Pick **Character creator** or press **C** on the main menu or race setup screen. Choose P1 or P2. Each player has a separate profile.
2. Select **Name**, press **Enter**, type up to 12 characters and press **Enter** again. The retro font accepts English letters, numbers, spaces, hyphens, apostrophes and periods. Your name appears in the race HUD and standings.
3. Use **Choose photo** or drop a PNG, JPEG or WebP file into the creator. Pick a front-facing headshot up to 32 MB. Use the wheel to zoom, drag to align the face, or adjust the rows with arrow keys. Rotate sideways photos in 90-degree steps.
4. Pick hair, hair color, skin tone and kart color. **Save and return** saves both players. **Esc** discards edits. Select **Restore stock driver** and save to return to a helmeted driver.

Custom drivers race without helmets. The game maps a 48 × 54 pixel portrait onto the head and shows a badge next to the HUD. Hold **Q** or **LB** for a front view. Photos stay on the PC. The game stores a working copy up to 1024 pixels on its longest side in `user://drivers.cfg` so you can adjust it later. **Remove photo** followed by **Save and return** removes the saved copy while keeping the name and appearance. The original file is untouched.

## Racing

* **Single race** puts one or two players in a field of eight. **Duel** puts the two players head to head.
* **Grand Prix** has four cups of four races. Points per race run from 12 to 1 in the order 12, 9, 7, 5, 4, 3, 2, 1. Ties go to the better finisher in the last race.
* **Time trial** runs solo without items. Personal records are saved per track, engine class, lap count and assist setting in `user://settings.cfg`.
* Pick 100, 150 or 200 cc and one to five laps. Steer assist reduces the outward pull in turns. All eight drivers share the same handling.
* Press the accelerator on **1** for a launch boost. Hold drift while steering at speed and release after charging. A longer drift gives a stronger boost. Follow another kart closely for a slipstream and drive over orange arrows for more speed.
* Drive through a rotating box for a turbo, homing rocket, mine, shield or short-range pulse. Shields protect against attacks. A pulse also gives a brief speed boost.
* In split screen the other player has 35 seconds to finish after the first player crosses the line. Unfinished racers are ranked by distance when the race ends.

## Project and checks

The game uses a shared 3D world with a chase camera per player. Driving uses distance along the course, lateral position and heading relative to the road. It follows the main route through forks. The geometry is adapted for kart and camera clearance. Original shortcuts, battle arenas, character sprites, music and game physics are outside this build.

The baked paths are checked in. Run these commands from the repository root to regenerate them, inspect clearance, test race logic or export with the matching Godot templates installed.

```powershell
python tools/courses.py
python tools/check_courses.py
godot --headless --path game --script ../tools/smoke.gd -- --test
New-Item -ItemType Directory -Force build
godot --path game --script ../tools/creator_test.gd -- --test
godot --path game --script ../tools/preview.gd -- --test --courses
godot --headless --path game --export-release "Windows Desktop" ../build/AryanKart.exe
```

The smoke test injects keyboard and gamepad events, builds every course, checks both cameras and finishes a two-player cup. The preview tool captures staged screenshots in `build/`. Hardware controller detection and button layout still depend on the device and OS.
