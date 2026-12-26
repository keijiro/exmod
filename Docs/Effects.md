Effects
=======

This is the specification that all the effects share. The header of `Effects.shader` tells
how to add one, and `EffectCommon.hlsl` has the building blocks.

The collection should have as many variations as possible, and never less than 20.

Timing
------

Effects switch on the kicks and snares of a 120 BPM house beat: always on a quarter note,
and on the eighth notes in between when the drums throw in an extra hit. An effect may therefore last for only half a beat. It has to be readable from its
first frame, and can't save its point for the end.

Motion
------

Every effect combines two kinds of motion.

- **The hit** follows y = e^-x. It starts fast on the cut and settles by the next beat, so
  the picture lands on the rhythm.
- **The steady motion** goes on at the pace of the beat. It keeps the picture alive while
  the hit fades out.

Drawing
-------

The style is that of vector graphics: crisp shapes with flat colors or gradients.
Halftones, line screens and other print techniques add variety on top of it.

- Nothing is blurred or translucent.
- Shapes come in by moving, growing or dissolving into dots. Fades are avoided, as they go
  through dull in-between colors.
- The subject needs an outline or a clear contrast wherever its fill may match the
  background. Hair is often as dark as `Ink`.

Color
-----

A palette has three strong key colors. A cut changes the palette at random, and shuffles
the roles of the colors every time.

- `Key0` is the background, `Key1` its main contrast, and `Key2` the accent. Only the first
  two are picked to differ in brightness, and an effect has to work with any palette.
- `Ink` and `Paper` are near black and white, and go with all of them.
- A plain `lerp` between two key colors is only for coverage, where it paints one over the
  other. Many pairs are complementary, and anything in between turns gray. `VividMix` is
  for gradients. For a subtle variation, darken a key color or tint it with `Paper`.

Framing
-------

An effect shows a random part of the frame rather than always the whole, and the part has
to contain the person. The `Shot` tag narrows the choice:

- `Wide` for effects that rely on the entire outline, such as repeated silhouettes, or
  that need space around the body
- `Close` for effects that are about the tone, such as engravings, and for those that
  repeat the picture in small cells
- `Any` for the rest, which should be most of them

Checking an effect
------------------

`SoloEffect` on `EffectDirector` stays on a single effect. These cases have exposed most of
the problems so far:

- The first frames after a cut, and the end of a beat
- Several palettes, as a color problem often shows in only one of them
- A subject in fast motion, whose matte gets thin at the hands and feet
- A subject that is cut off by the edge of the frame
- A portrait canvas
