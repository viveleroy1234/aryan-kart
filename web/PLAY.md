# Browser Party

## Play on the same Wi-Fi

1. On one PC with Python 3.11 or newer installed, extract the ZIP and open **web/Start Browser Party.cmd**. First launch installs the web server dependency in a local virtual environment. Leave this window running. Use a trusted network.
2. On the PC and each phone, open the same private address printed by the server, for example `http://192.168.0.20:8088/`. If port 8088 is busy, the launcher tries the next available port through 8107. Use the exact port printed in the same server window for every player. The 127.0.0.1 address only works on the PC itself. If Windows prompts, allow the server on private networks only.
3. Set **Player name** on the home screen and enter **Browser party**. The first player to select **Invite** becomes the race host. Numbers distinguish players with the same name. The invited player selects **Join**. Use **Pick driver** and **Kart** before readying up.
4. The host chooses the track and laps. Each guest selects **Ready**, then the host selects **Start race**. Changing track or laps clears readiness.
5. Choose **Return to lobby** after the podium. Guests who return before the host stay connected. The host picks the next race. Use **Leave lobby** to disconnect.

For a shared PC, set **Local players** to 2–4 and choose the extra drivers and karts in the party list. Press a button on each controller to let the browser detect it before starting. The room holds ten drivers total. The touchscreen controls P1 only.

Use a current WebGL 2 browser. Keep the host tab in the foreground. The browser room is separate from the desktop ENet lobby. The PC serving the page and the player hosting the race can be different. The game doesn't migrate the race to a new host if the host leaves. Stop the server with Ctrl+C.

## Touch driving

Rotate to landscape. Press the fullscreen button where supported. Tap menu rows or use the directional buttons and **OK**. Drag the left steering pad horizontally. A small motion turns gently. Release it to hold your heading. Auto-acceleration starts enabled. Toggle **AUTO** to expose a manual gas button. Hold **Brake** to stop or reverse. Hold **Drift** while steering and release for a mini-turbo. **Jump**, **Item**, **Rear** and **Reset** work independently. Hold **Rear** while firing to shoot backwards.

## Server and rebuild notes

From the repository root with Godot 4.8 and matching Web export templates installed, run the following. The ZIP already contains the export, so skip the first two lines for that version.

```sh
mkdir -p build/web
godot --headless --path game --export-release Web ../build/web/index.html
python -m pip install -r web/requirements.txt
python web/serve.py --bind wifi --port 8088
```

By default the Python server binds to loopback only. Use `--bind` with a specific private address if automatic discovery misses an adapter. Browser clients use the same origin for assets, invitations, signaling and fallback traffic. Static file hosting alone cannot run parties. This server is for trusted groups. Player names are session labels, not authenticated accounts. No public matchmaking, public hosting or TURN credentials are included.

The race host simulates collisions and pickups. Browsers negotiate unordered WebRTC data channels and use the WebSocket relay if direct paths are unavailable. The relay carries reliable lobby and finish messages. To test ten browser transports, start the server, install Playwright with Chrome available, then run `python tools/web_party_test.py --url http://127.0.0.1:8088`. Run the Godot scripts `tools/lan_room_test.gd` and `tools/party_scene_test.gd` to test native packet transport and scene behavior separately.
