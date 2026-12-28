Karts:

1\. Kubelwagen

2\. Panzer IV

3\. Six wheel Mercedes

4\. Motorcycle

5\. Motorcycle + basket

6\. Horse

7\. Velociraptor

8\. Glocke/Wunderwaffe

9\. Schwerer Gustav

10\. Motorcycle chariot


## Fiume sound context

- The Fiume-specific music file was originally referenced but missing from GitHub. The map now has a checked-in original instrumental loop and seven English synthesised voice clips based on its existing historical chapter captions.
- Each player hears their own local narration once per chapter per race. Music ducks under the voice and returns to its normal level afterward; menu music is separate.
- A reported silence issue remained after the first audio commit: the loop was mastered very quietly and window-focus logic could pause music. The follow-up raises the music level, removes focus-dependent audio pausing, and exposes the Sound On/Off setting directly in the LAN lobby.
- Both players should pull the same current commit and launch through Play.cmd. If audio remains silent, check the lobby Sound setting, Windows Volume Mixer and the selected output device. Preserve the existing chapter text and don't substitute unprovided recordings.
