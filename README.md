# Exmod

Exmod cuts live camera or MP4 footage into animated, three-color prints.
Open `Assets/Main.unity` in Unity 6000.7 on macOS with Metal and enter
Play Mode. The scene uses [RVM](https://github.com/keijiro/unity-rvm-coreml)
for matting and [MoveNet](https://github.com/keijiro/unity-movenet-coreml)
for single-person framing and wrist tracking.

## Playing the set

- Click the picture to show or hide the controls.
- The first selector lists cameras and MP4 files under `Assets/StreamingAssets`.
  Add clips before starting playback. The selected source is remembered.
- The second selector starts on **Shuffle**. Pick a named print to repeat it
  with fresh motion and framing on each hit. Return to Shuffle to resume
  automatic cuts.
- Enter a tempo from 40 to 240 in the **BPM** field and press Return.
  The new tempo takes effect on the next beat that can still be scheduled.
  Set the starting tempo in the **Output** Inspector (120 BPM by default).
- In the **Output** object's Inspector, set **Drum Volume** to zero for
  silent playback. **Offbeat Chance** sets the probability of an extra
  hit (35% by default). **Palette Chance** sets the probability of changing
  the three inks on a cut (32% by default).

The synth drums start with the first picture. The kick plays
on every quarter note, with a snare on beats two and four. Halfway through
each beat, an extra kick or snare can join the open hi-hat. Each kick or
snare triggers a cut. Hi-hats alone leave the current print on screen.

Rapid cuts and high contrast can produce flashing images.

## Adding a print

Write a fragment function in `Assets/Demo/Prints` and give it a named pass
in `Assets/Demo/Exmod.shader`. The passes populate both the shuffle deck and
the selector. Use the `Contours` pass tag with value `On` for prints that
sample the signed distance field. Shared sampling and shape functions live
in `Prints/Screen.hlsl`. The palette table lives in `BeatSequence.cs`.
