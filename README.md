# Aryan Kart

An arcade kart racer for Godot 4.8 and Windows x64. The ten active tracks are Prison, Fiume 1919, Hyperborea, Warsaw 1945, Shopping Mall, Beach, Montana, Casino, City and Agartha. It builds its own roads, scenery, drivers, textures, HUD, engine sounds and effects. No ROM or asset extraction is required.

## Play

On Windows, double-click `Play.cmd`. It prefers a source checkout with Godot 4.8 on your Desktop or PATH and falls back to `build/AryanKart.exe`. You can also import `game/project.godot` in Godot 4.8 and press **F5**. The build directory is ignored by Git.

Use **W/S**, **up/down** or the **D-pad** to select a row, **left/right** to change it and **Enter/A** to confirm. **Esc/B** goes back. **F11** toggles fullscreen. In solo races either keyboard layout below works.

Choose **2P split screen** to race on the same PC. The upper view is P1. Two pads are assigned automatically. With one connected pad the **Gamepad** row switches it between P1 and P2. Both sets of keyboard controls remain available. On a keyboard that limits simultaneous keys, use a controller for one player.

| Action | Controller | P1 keyboard | P2 keyboard |
| --- | --- | --- | --- |
| Steer | Left stick or D-pad | A / D | Left / Right |
| Accelerate | B or X | W | Up |
| Brake, then reverse | A | S | Down |
| Drift | Hold RB or RT while steering | Left Shift | Right Shift or K |
| Jump / Trick | RB or RT | Space | J |
| Use item | LB or LT | E | Ctrl |
| Recover to center | Right stick click | R | Backspace |
| Admin menu | View | Y | Y |
| Look behind | Y | Q | Slash |
| Pause | Start | Esc or P | Esc or P |

## Renaming drivers, vehicles and tracks

Press **Y** to open the Admin Menu. Switch between power-ups, drivers, vehicles and tracks with left/right. Scroll with the mouse wheel, arrow keys or D-pad. Choose a row with **Enter/A**. Vehicle and track names allow 20 characters, driver names allow 12 and power-ups allow 16. On a controller, use left/right to pick a character, up/down to change it and **X** to delete. Confirm with **Enter/A**. Use **Save**, **Ctrl+S** or **Start** to write the names. **Esc/B** cancels an edit or closes the menu. Local races pause while editing. LAN races continue.

On the **Drivers** page highlight a stock driver. Press **F / RB** to adjust the existing portrait or **P / X** to replace it. You can also drop a PNG, JPEG or WebP. Drag or use arrows to position the face, zoom with the wheel, **+ / -** or the shoulder buttons, and rotate with **R / X**. **Enter / A** saves the 48×54 crop, framing and a local copy of the source image (up to 1024 pixels on its longest side) in `user://stock_faces.cfg` immediately. **Esc / B** cancels. **Delete / Back (View)** restores the original face. LAN players receive the cropped face of your selected driver when you join or change drivers in the lobby.

The Windows build writes `powerups.json` beside the executable. Running from Godot writes `game/powerups.json`. Keep the game in a writable folder. Names apply to this installation and leave power-up behavior and network IDs unchanged.

## Browser play and mobile controls

See [Browser Party](web/PLAY.md) for Wi-Fi hosting, player names, touch controls and rematches. Browser rooms support up to ten racers and are separate from native LAN rooms.

## Shared PC in a party

Open **LAN party** or **Browser party** and set **Local players** to 1–4 before accepting or sending an invitation. Each extra seat has a driver and kart row. Use left/right to cycle stock drivers and saved characters. One Ready action covers everyone on this PC. Choose **Create lobby** to host with just local seats or invite another machine. Use matching builds for shared play.

Connect controllers before starting. The Local players row shows inputs in seat order. Four pads can drive four karts. With fewer pads, the first keyboard seat uses WASD and a second keyboard seat uses arrows if needed. Connect another pad if a seat shows NO PAD. Three drivers get a wide upper view and two lower views. Four drivers get a 2×2 grid.

## LAN party

1. Launch the same build on each PC on a trusted local network. Open **LAN party** or press **L** at the main menu. Hosts and guests can use **Pick driver** and **Kart** in the lobby. If already ready, cancel ready before changing either selection.
2. Select **Invite** next to an available player. On the other PC, open **LAN party**, choose **Join**, then **Ready**.
3. The host chooses the track and laps and selects **Start race** when everyone is ready. LAN Sprint supports 2–10 human drivers, up to four per PC. Drive through a box and press **E** or **LB/LT** to use an item. If a guest leaves with at least two players remaining, a CPU takes their place until the next lobby. If only the host remains, the race ends. After a finish, choose **Return to lobby** to stay together. The host chooses the next track and laps. Guests ready up again after settings change.

Update both PCs for 60 Hz race snapshots and recovery of missed steering and button inputs. Compatible older peers can still connect at 30 Hz. The host decides collisions, item pickups and results. Guests simulate their own steering immediately, correct it against host updates and interpolate other karts between updates.

Press **F3** during a LAN race to check performance. **PEAK** shows the longest frame in the last sample. **RTT** is the ENet round-trip estimate (the highest peer on the host). Compare host **TICKS** and guest **UPDATES** per second. A healthy updated pair should average close to 60 on both. Guests count all arriving snapshots, including those combined in one tick (**MERGED**). They also show playback delay, arrival jitter, cumulative ticks extrapolated (**COAST**) and the current position correction. Hosts show recovered and trimmed inputs. If both rates fall, check the host's frame times first. If only guest updates drop, check the connection and guest frame times.

While the game is open, it announces your driver name, short session ID, kart color and availability on the local network. Lobby members also receive your driver's appearance and 48 × 54 pixel portrait. Your original photo and editable copy stay on your PC.

If nobody appears, check that both PCs can communicate on the same subnet. Guest Wi-Fi or client isolation can block discovery. Allow the game through Windows Firewall on private networks. Discovery uses UDP 42864–42867 and racing uses UDP 42874–42877.

## Custom drivers

Choose **Single player** or **2P split screen** to open **Choose Driver**. Pick a stock driver or a saved character. In split screen P1 chooses first, then P2. Move with arrows or the D-pad and confirm with Enter or A. The **Choose drivers** row in race setup reopens the grid.

1. Select **New driver** or press **C** on the grid to create another character. To edit an existing driver, select them, then open the creator with **C** in race setup. Highlight the P2 kart row first to edit P2.
2. Select **Name**, press **Enter**, type up to 12 characters and press **Enter** again. The retro font accepts English letters, numbers, spaces, hyphens, apostrophes and periods. Your name appears in the race HUD and standings.
3. Use **Choose photo** or drop a PNG, JPEG or WebP file into the creator. Pick a front-facing headshot up to 32 MB. Use the wheel to zoom, drag to align the face, or adjust the rows with arrow keys. Rotate sideways photos in 90-degree steps.
4. Pick hair, hair color and kart color. Portrait edges set the skin tone automatically. **Save and return** updates the selected profiles. **Save as new driver** keeps the original and adds a copy. To remove a custom driver, highlight it on the grid, press **Delete** and confirm with Enter. Existing custom drivers from older saves appear automatically. **Esc** discards edits. Select **Restore stock driver** and save to return to the selected stock driver.

Custom drivers race without helmets. The game maps a 48 × 54 pixel portrait onto the head and shows a badge next to the HUD. Hold **Q** or **LB** for a front view. The game stores a working copy up to 1024 pixels on its longest side in `user://drivers.cfg` so you can adjust it later. **Remove photo** followed by **Save and return** removes the saved copy while keeping the name and appearance. The original file is untouched.

## Racing

Select **P1 kart** or **P2 kart** in Race setup and use left/right to preview vehicles. Paint and drivers are independent. In LAN party, highlight **Kart** to preview vehicles and compare stats with left/right. Both PCs need the same vehicle list. Speed determines maximum pace, acceleration affects recovery, handling changes steering response, and weight reduces knockback. Time trials keep separate records for each vehicle. The 12-vehicle catalog contains Kubelwagen, Panzer IV, Six Wheel Mercedes, Motorcycle, Motorcycle + Basket, Horse, Velociraptor, Glocke, Schwerer Gustav, Motorcycle Chariot, Tiger and Bicycle. Each uses its own arcade stats and dimensions. Military-shaped racers are cosmetic models and use the same standard race items as every other kart. Bicycle drifts inward, like Motorcycle, Horse and Velociraptor; other vehicles swing outward first. Both LAN players need the updated roster.

**Fiume 1919** is a fictional harbour circuit set in present-day Rijeka. Select it after Prison in the track list. Seven optional [spoken chapters](Fiume.md) follow the occupation from September 1919 to December 1920. Mussolini published D'Annunzio's letters and collected donations, then urged him to withdraw during the Italian intervention. The course compresses the city and the timeline for racing. See [In search of the nation in Fiume](https://onlinelibrary.wiley.com/doi/10.1111/nana.12583) and [1914-1918 Online](https://encyclopedia.1914-1918-online.net/article/dannunzio-gabriele/).

The revised Fiume route climbs 26 metres from the quays to the ridge, then descends diagonally past the palace. It has a separate time-trial record. All LAN racers need the new layout to race here.

**Prison** is the default track for Single race, Duel and Time trial. Pass through the brick gatehouse, link the two yard hairpins and straighten out early for the boost pads. The last two S-bends lead back to the iron finish arch.

**Hyperborea** is a 1.80 km snowbound circuit with a single unlettered arch at the start. Follow the mammoth caravan into the opening right, change drift direction through the rising S and look for the outside boost pads after the two hairpins. The high causeway climbs 22 metres before the downhill sweeps. The race loops `Svetovid.mp3`. Every LAN player needs a build with this track for the host to select it.

* **Single race** puts one or two players in a field of eight. **Duel** puts the two players head to head.
**Warsaw 1945** is a fictional 1.91 km route through the ruins of the city in early 1945. Follow the tram rails, link the first two bends and brake for the turn around the fallen column. The route features drifting smoke, localized flashes and dense distance fog. The [Museum of Warsaw collection](https://muzeumwarszawy.pl/en/the-warsaw-uprising-of-1944/) informed the scenery. Everyone in the LAN lobby needs the Warsaw update to select it.

**Shopping Mall** threads three floors over 2.12 km. Follow the mint escalator arrows uphill, dodge the opposing pink belt and tap Space on the way up a jump to trick. The first ramp spans the racing line, the last two leave a flat lane. All LAN players need the mall update to select it.

**Beach** is a 2.13 km coastal circuit. Six landing craft send staggered groups of five across the shore road toward the bunkers. Six wedge ramps include two full-width jumps. Follow the green flags through the inside of the right switchback and then the left to shorten the route. Each shortcut has a jump of its own. Everyone in the LAN lobby needs Beach to select it. Beach has its own looping soundtrack.

**Montana** winds through pine forest and crosses a creek twice. Look for the cabin, bulldozer and animal spectators. Watch for robots carrying signs on the road. Only here, Squirrel gives the Chocolate Super Boost and Package Bomb works like a Mine. Everyone in the lobby needs the course to select it. Montana has its own looping soundtrack.

**Casino** loops through a pair of galleries and an atrium. Press **E** or **LB/LT** once after collecting a mystery box to reveal and immediately use its contents. Casino items include the Bomb and Casino Chip. Casino has its own looping soundtrack. Everyone in the lobby needs Casino to select it.

**City** runs through 1.96 km of Manhattan-inspired blocks with crossing pedestrians, yellow cabs and a 1990s skyline. Its soundtrack is `newyork.mp3`.

**Agartha** is a 2.42 km run with three continuous stages. Pass the Antarctic research station, dodge the ice spires in the tunnel and finish in the jungle beneath the inner sun. The lap setting applies only to circuit races. Every lobby member needs the new courses to select them.

* **Grand Prix** runs the ten-race Aurora Cup in order from Prison to Fiume 1919 to Hyperborea to Warsaw 1945 to Shopping Mall to Beach to Montana to Casino to City to Agartha. Points per race run from 12 to 1 in the order 12, 9, 7, 5, 4, 3, 2, 1. Ties go to the better finisher in the last race.
* **Time trial** runs solo without items. Personal records are saved per track, engine class, lap count and assist setting in `user://settings.cfg`.
* Pick 100, 150 or 200 cc and one to five laps. Steer assist defaults to off. Release steering to hold your heading through a bend until you steer or hit the rail. Turn assist on in race setup for automatic alignment and edge correction. The 16 stock characters and custom drivers use the handling of their selected vehicle.
* At speed, tap Space to hop over rough ground. Small hops and drift hops cannot trick. Tap Space at a ramp lip or in the air during a large jump for a camera-facing wave worth 35 Vril on landing. Ground slowdown resumes on touchdown. Drifts no longer charge Vril.
* Moving obstacles gesture like the spectators and leave a red mark only after impact. Hitting one gives 20% Vril at an 8% speed cost. Targets return after six seconds or with the next landing wave on Beach. Time trials have no targets. Use a Coin from a red item box for 40% Vril, equal to two obstacle hits. A full meter grants four seconds of Super Boost. Charging pauses during Super Boost.
* Press the accelerator on **1** for a launch boost. Steer and press Drift for a tiny entry hop into a slide. Motorcycle, Horse, Velociraptor and Bicycle turn inward. Other vehicles swing outward first. Release on blue, orange or purple sparks for 0.74, 1.32 or 1.90 seconds of mini-turbo. Stronger steering into the slide builds charge faster. Charge stays at maximum until you release Drift. Braking hard, spinning or scraping a rail pauses charging without losing the stored turbo. Release and press again to start another slide. Follow another kart closely for a slipstream and drive over orange arrows for more speed.
* **Panzerfaust** follows its lane. **Evil Eye** homes in on a nearby rival. Hold look behind to fire either backward. A flashing **!** warns of an incoming projectile.
* The white **Monster** can grants 2.35 seconds of boost. **Chocolate** gives four seconds at a higher top speed. Trailing racers get better odds of Chocolate and Panzerfaust.
* **Gas** drops five green clouds behind you. Each disperses after four seconds. **Flamethrower** sweeps the lane ahead for 2.4 seconds. Both spin out unshielded rivals. Mines, shields and pulse remain available.
* In split screen the other player has 35 seconds to finish after the first player crosses the line. Unfinished racers are ranked by distance when the race ends.

## Project and checks

The game uses a shared 3D world with a chase camera per player. Driving uses distance along the course, lateral position and heading relative to the road. It follows the main route through forks. The geometry is adapted for kart and camera clearance. Original shortcuts, battle arenas, character sprites, music and game physics are outside this build.

Updated hosts compress each race snapshot independently when every guest supports it. A missed update does not block the next one. Mixed-version rooms retain the original layout. Run `godot --headless --path game --script ../tools/net_bench.gd` for the ten-seat payload comparison and simulated packet loss tests. For the ten-seat loopback test, start three instances of `godot --headless --path game --script ../tools/lan_test.gd -- --test --lan-test --full` together, adding `--host` to one instance only.

The 16 earlier routes are preserved in `archive/circuits.json` outside the game project. The two Python commands below regenerate and check those archived paths only. The ten active routes are built in Godot. Run the tests and export commands from the repository root.

```powershell
python tools/courses.py
python tools/check_courses.py
godot --headless --path game --script ../tools/smoke.gd -- --test
godot --headless --path game --script ../tools/vehicles_test.gd -- --test
New-Item -ItemType Directory -Force build
godot --path game --script ../tools/creator_test.gd -- --test
godot --path game --script ../tools/preview.gd -- --test --courses
godot --headless --path game --export-release "Windows Desktop" ../build/AryanKart.exe
```

The smoke test injects keyboard and gamepad events, builds every course, checks both cameras and finishes a two-player cup. The preview tool captures staged screenshots in `build/`. Hardware controller detection and button layout still depend on the device and OS.

Warsaw races loop [8-bit: Chopin, Funeral March by 2e8u](https://www.youtube.com/watch?v=CODmvzK25dI). The menu soundtrack resumes when you leave the course.

### Fiume audio
In the LAN lobby, **Sound** shows whether audio is on. When Fiume is selected, **Fiume audio** lets each player choose a mix before the start. In solo play, pausing holds the English narrator’s place until you resume.

Press **F6** during a Fiume race to switch between the Italian Futurismo mix and seven narrated English chapters with an original instrumental backing. The Italian mix uses speech separated from the supplied recording, the [opening orchestral phrase](https://www.youtube.com/watch?v=hVhG2p1Hlow) and artillery effects. Each player’s choice is saved locally. The regular soundtrack resumes in menus.

Run `godot --headless --path game --script ../tools/fiume_audio_test.gd -- --test --audio-test` to validate the audio assets and playback state.
