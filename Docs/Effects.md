# Beat-synced effects

The demo redraws the person with one of many graphic effects and cuts to
another on the beat. This document covers how the parts fit together. The
reasons behind individual values are in the comments beside them.

## Data flow

```
DemoInput ─▶ PresentationPipeline ─▶ FrameProcessor ─▶ EffectDirector ─▶ DemoView
             (frame + its matte)           │                 ▲
                                           └─▶ PoseTracker ──┘
                                        (color)        (joints)
```

`FrameProcessor` turns a frame and its matte into the color, tone and distance
field textures. It runs only when a new matte arrives, while
`EffectDirector` redraws from them on every display frame, so that the beat
motion stays smooth with a slow source or a slow model.

## Coordinates

| Space    | Definition                                          | Used by                           |
|----------|-----------------------------------------------------|-----------------------------------|
| Frame UV | The upright 16:9 frame, (0, 0) at the bottom left   | Textures, joints, framings        |
| Screen   | One unit is the output height, origin center, y up  | Effect shaders                    |
| Framing  | Center in frame UV, size as a fraction of the frame | `CropPlanner`, `_Crop`            |
| Distance | Frame heights in the field texture                  | `PersonDistance` (screen units)   |

## Shots

A shot is one effect with a palette, framings of the person and random values.
Shots start on the kicks and snares of a synthesized house beat, 120 BPM by
default: on every quarter note, and also on the eighth note between when the
drums throw in an extra hit there. Hi-hats alone never cut. Effects take their
fast-in, ease-out motion from `_Env`, which falls from 1 at the cut to almost 0
when the next shot is due, and their steady motion from `_Clock`.

A palette is three saturated key colors, plus a black and a white that all
palettes share. Each shot shuffles which color takes which role (`_ColorA`,
`_ColorB`, `_ColorC`); effects that map tones use the luminance order instead
(`_Dark`, `_Mid`, `_Light`). A cut also changes the palette with the
probability set on `EffectDirector`.

`DrumMachine` picks the extra hits and schedules them ahead, and
`BeatSequencer` derives the shots from its playback position, so the cuts follow
the sound rather than the frame clock. The tempo, the chance of an extra hit and
the drum volume (zero for silent playback) are under `Sequencer` on
`EffectDirector`.

## Adding an effect

Every pass of the shaders listed on `EffectDirector` is one effect, named after
the pass. Add a pass to one of them, or add a shader to the list.

- Draw in screen coordinates with `PersonDistance`, `Tone`, `Fill` and `Stroke`
  from `Common.hlsl`, which keep edges sharp in any framing.
- Let motion driven by `_Env` come to rest, so that a shot resolves before the
  next cut.
- A pass tagged `Tags { "Word" = "KICK" }` always gets that word; other shots
  get a random one. Letters come from `Text.hlsl`, which draws the strokes
  defined in `BlockFont.cs` without font assets.
- A pass tagged `Tags { "Framing" = "Tight" }` is never framed wider than the
  whole person, for drawing styles too coarse to show a small figure.
- Hold the effect being worked on with the `Held Effect` field, or step through
  them with the `,` and `.` keys in Play mode.
