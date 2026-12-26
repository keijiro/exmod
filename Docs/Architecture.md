Architecture
============

The project turns a camera or video feed of a person into graphic effects that cut on
the beat. This document covers the decisions that span several files. The comments in
each file explain the rest.

From the source to the screen
-----------------------------

```
DemoInput                camera or video frames
  PresentationPipeline   picks a frame and runs both models on it
    MatteGenerator       matte (RVM)      -> SubjectFrame     mask and tone
    PoseDetector         keypoints        -> SubjectTracker   joints and crop
  EffectDirector         cuts on the beat and draws one pass of Effects.shader
DemoView                 shows the result, and the input in a corner, with UI Toolkit
```

Inference and drawing run at different rates. `PresentationPipeline` hands over a frame
only when its own matte is ready, so the silhouette always matches the picture.
`EffectDirector` draws on every display frame with the latest subject it has. The motion
stays smooth when the video or the inference is slower than the display, and a cut never
waits for either.

The pose is looser. The tracker takes the keypoints whenever they arrive, because they
only steer crops and ornaments, where being off by a frame is hard to notice.

Assemblies
----------

`Assets/Demo` handles the input, the user interface and the matte. It started as the demo
of the RVM package. `Assets/Effects` holds everything about the effects and knows nothing
about RVM: it receives a frame and a matte as plain textures. The dependency goes only
from the former to the latter.

The assembly in `Assets/Demo` has to keep the name `Rvm.Demo`. `PresentationPipeline`
pairs frames with mattes through `MatteGenerator.OutputVersion`, which is internal to the
RVM package and visible only to an assembly with that name.

What the effects see
--------------------

Effects get neither the video nor the matte. They draw from two textures that
`SubjectFrame` derives from them.

- **The mask is a signed distance field.** Crops magnify the 1280 x 720 matte more than
  three times, which would turn a soft alpha edge into a wide blur with the original
  background in it. A distance field gives an opaque edge that is one pixel wide at any
  scale. It also makes outlines, contour bands and shadows cheap, and many effects build
  on them.
- **The tone is a flattened luminance.** It is leveled for the subject and has no color,
  so posterization and halftones look alike in any footage, and all the color comes from
  the palette.

Coordinates
-----------

| Space  | Extent                                  | Used for                          |
| ------ | --------------------------------------- | --------------------------------- |
| Source | 0 to 1 over the whole video frame       | Keypoints from MoveNet            |
| Frame  | 0 to 1 over the 16:9 center of a source | Matte, mask, tone, joints, crops  |
| Canvas | Height of one, origin at the center     | Everything that an effect draws   |

Three places crop a source to its center and have to agree: the RVM package,
`FragNormalize` in `SubjectFrame.shader`, and `SubjectTracker.Submit`. If they don't, the
tone or the joints slide off the silhouette on sources that aren't 16:9.

Drawing without a scene
-----------------------

Every effect is a full-screen pass into a render texture. The 3D shapes don't use scene
objects either. The effects need their shading, depth order and coverage as data to paint
in flat colors, not a lit image, and `SolidRenderer` provides just that at the resolution
of the canvas.

All the shaders set `editor_sync_compilation`. By default, the Editor draws with a
placeholder until a shader variant is compiled. It would flash on the first cut to an
effect, and the word atlas, which is baked once at startup, would keep it for good.

Beat
----

The cuts follow a house beat that `DrumMachine` plays from clips synthesized by `DrumKit`.
It picks the extra hits at random and schedules them ahead on the audio clock. `BeatClock`
reads the playback position back and fires on the kicks and snares, so the picture follows
the sound and not the other way around. `BeatClock` has the tempo, the probability of an
extra hit and the drum volume, where zero gives silent playback.

The drums are a stand-in, and the goal is to follow music. The clock is the only part that
deals with musical time: the effects just see the beats since the last cut and a running
position. Synchronization should therefore only have to replace the drums behind the clock.
