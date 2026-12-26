# Exmod

**Expired Modernity: stock visual effects, mass-produced by coding agents**

<p align="center">
<img src="Media/opus-5-6-02.png" width="19%" alt="Exmod effect, Claude Opus 5.6 version">
<img src="Media/6-3-astra-01.png" width="19%" alt="Exmod effect, GPT-6.3 Astra version">
<img src="Media/opus-5-6-05.png" width="19%" alt="Exmod effect, Claude Opus 5.6 version">
<img src="Media/6-3-astra-04.png" width="19%" alt="Exmod effect, GPT-6.3 Astra version">
<img src="Media/sonnet-5-6-01.png" width="19%" alt="Exmod effect, Claude Sonnet 5.6 version">
</p>

Exmod is a benchmark project for coding agents. It measures and compares how
well each agent creates visual effects, and how cost-effectively it does so.

The project turns a camera or video feed of a person into the halftones, stripes
and slices of a familiar kind of motion graphics, cut on the beat. The brief
asked for as many variations as possible. Three coding agents took nearly the
same brief and built it separately, starting from a demo that only composited
the output of Robust Video Matting (RVM). This report compares the results.

| | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: | ---: |
| Agent | Claude Code, xhigh effort | Claude Code, max effort | Codex, Persistent mode |
| Working time | 25m 34s | 35m 24s | 30m 06s |
| Effects | 43 | 35 | 80 |
| Three-color palettes | 14 | 8 | 12 |
| Input + output tokens | 6,630,381 | 20,043,274 | 20,793,575 |
| Estimated API cost | $7.99 | $7.78 | $12.10 |
| Code | [`opus-5-6`](https://github.com/keijiro/exmod/tree/opus-5-6) | [`sonnet-5-6`](https://github.com/keijiro/exmod/tree/sonnet-5-6) | [`6-3-astra`](https://github.com/keijiro/exmod/tree/6-3-astra) |

The figures cover the implementation only. **The runs did not have the same
conditions.** Astra was told to keep improving the result until 30 minutes
had passed. Opus and Sonnet were given no time limit and stopped when they
considered the work done. The effort levels also differ: Sonnet ran at max,
one step above the xhigh of Opus.

[Findings](#findings) ·
[Videos](#videos) ·
[Screenshots](#screenshots) ·
[Implementation](#implementation) ·
[Verification](#what-the-sessions-verified) ·
[Token usage](#time-and-token-usage) ·
[API cost](#estimated-api-cost-in-usd) ·
[Original prompt](#original-user-prompt)

## Findings

| | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: | ---: |
| Cost per effect | $0.19 | $0.22 | $0.15 |
| Effects per minute | 1.7 | 1.0 | 2.7 |
| Output tokens per effect | 3,526 | 9,235 | 706 |

- **Sonnet's lower price did not make it cheaper here.** Its rates are half
  those of Opus, but it used 2.1 times the output tokens and 3.2 times the
  cache reads, so the totals ended up only $0.21 apart.
- **Most of the extra output was thinking.** Sonnet spent 219,519 tokens on it
  against 63,472 for Opus. The rest of the output was much closer, at 103,722
  and 88,128 tokens. The max effort level probably explains part of this, so
  the result says little about Sonnet at a lower one.
- **Sonnet and Opus arrived at a similar design.** Both draw from a signed
  distance field and a flattened tone image, and both add a shared black and
  white to the three key colors. Sonnet built fewer effects in more time.
- **Astra produced the most effects at the lowest cost per effect**, and the
  highest total. It wrote the least output and spent two thirds of its cost
  on cache reads over 148 responses.

An effect count says nothing about how good the effects look. The videos and
screenshots below are there for that judgment. Each agent ran only once, so
the differences may partly be chance.

## Videos

**Warning: the videos contain rapid cuts and flashing images.**

### Claude Opus 5.6

https://github.com/user-attachments/assets/01735274-f13b-44bb-a269-cac07750c5af

### Claude Sonnet 5.6

https://github.com/user-attachments/assets/cae660d6-02ec-4b37-acbd-380163f0cf2d

### GPT-6.3 Astra

https://github.com/user-attachments/assets/f424a07c-76c5-4278-a2d9-1cd580efaa1b

Each video is 15 seconds long, 1920 x 1080 at 60 fps and silent. The
players above show H.264 copies compressed to fit GitHub's attachment limit.
The repository holds H.265 versions in higher quality:
[opus-5-6.mp4](Media/opus-5-6.mp4) ·
[sonnet-5-6.mp4](Media/sonnet-5-6.mp4) · [6-3-astra.mp4](Media/6-3-astra.mp4).

They were recorded in the Editor from commits [`21ea1f5`](https://github.com/keijiro/exmod/commit/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4)
(Opus), [`b65d1e7`](https://github.com/keijiro/exmod/commit/b65d1e74b6bf570728260627fbc8fd6d39d92c75) (Sonnet) and
[`85fc4a5`](https://github.com/keijiro/exmod/commit/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d) (Astra), the state of the code at
the end of each implementation. All use the same
[source clip](https://videos.pexels.com/video-files/8929214/8929214-hd_1920_1080_30fps.mp4)
and start from its first frames. The input selector, which the Opus and
Sonnet versions always display, was hidden for the recording.

## Screenshots

Each row shows the same moment of the source clip. The effects and colors
are drawn at random, so a row does not pair equivalent effects, and another
recording would show different ones.

| Time | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| ---: | --- | --- | --- |
| 0.6 s | ![Claude Opus 5.6 at 0.6 seconds](Media/opus-5-6-01.png) | ![Claude Sonnet 5.6 at 0.6 seconds](Media/sonnet-5-6-01.png) | ![GPT-6.3 Astra at 0.6 seconds](Media/6-3-astra-01.png) |
| 1.1 s | ![Claude Opus 5.6 at 1.1 seconds](Media/opus-5-6-02.png) | ![Claude Sonnet 5.6 at 1.1 seconds](Media/sonnet-5-6-02.png) | ![GPT-6.3 Astra at 1.1 seconds](Media/6-3-astra-02.png) |
| 3.6 s | ![Claude Opus 5.6 at 3.6 seconds](Media/opus-5-6-03.png) | ![Claude Sonnet 5.6 at 3.6 seconds](Media/sonnet-5-6-03.png) | ![GPT-6.3 Astra at 3.6 seconds](Media/6-3-astra-03.png) |
| 4.1 s | ![Claude Opus 5.6 at 4.1 seconds](Media/opus-5-6-04.png) | ![Claude Sonnet 5.6 at 4.1 seconds](Media/sonnet-5-6-04.png) | ![GPT-6.3 Astra at 4.1 seconds](Media/6-3-astra-04.png) |
| 7.6 s | ![Claude Opus 5.6 at 7.6 seconds](Media/opus-5-6-05.png) | ![Claude Sonnet 5.6 at 7.6 seconds](Media/sonnet-5-6-05.png) | ![GPT-6.3 Astra at 7.6 seconds](Media/6-3-astra-05.png) |
| 9.1 s | ![Claude Opus 5.6 at 9.1 seconds](Media/opus-5-6-06.png) | ![Claude Sonnet 5.6 at 9.1 seconds](Media/sonnet-5-6-06.png) | ![GPT-6.3 Astra at 9.1 seconds](Media/6-3-astra-06.png) |
| 10.1 s | ![Claude Opus 5.6 at 10.1 seconds](Media/opus-5-6-07.png) | ![Claude Sonnet 5.6 at 10.1 seconds](Media/sonnet-5-6-07.png) | ![GPT-6.3 Astra at 10.1 seconds](Media/6-3-astra-07.png) |
| 13.0 s | ![Claude Opus 5.6 at 13.0 seconds](Media/opus-5-6-08.png) | ![Claude Sonnet 5.6 at 13.0 seconds](Media/sonnet-5-6-08.png) | ![GPT-6.3 Astra at 13.0 seconds](Media/6-3-astra-08.png) |

## Implementation

All versions run on a silent 120 BPM clock that stands in for music. Every
quarter note triggers a cut, and the default chance of an extra cut halfway
through a beat is 35%. All shuffle the effects so that each one plays once
before any repeats, and all use MoveNet to keep the person inside random
crops.

| | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | --- | --- | --- |
| Crisp mask | [Signed distance field](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/Shaders/DistanceField.shader) derived from the matte | [Signed distance field](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/Shaders/FrameProcessing.shader) from the blurred matte, read with bicubic sampling | [Cubic B-spline interpolation](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/Prints/Screen.hlsl) of the matte, then a threshold |
| Drawing size | Up to twice the output size, then scaled down | Screen size, up to 1440 lines | Size of the RVM output, then scaled to the screen |
| Subject framing | [Subject tracker](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/SubjectTracker.cs) | [Crop planner](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/CropPlanner.cs) · [Pose tracker](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/PoseTracker.cs) | [Portrait framing](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/PortraitFraming.cs) |
| Beat and shuffle | [Beat clock](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/BeatClock.cs) · [Effect director](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/EffectDirector.cs) | [Beat sequencer](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/BeatSequencer.cs) · [Effect director](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/EffectDirector.cs) | [Beat sequence](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/BeatSequence.cs) |
| Palette change per cut | 30% | 25% | 32% |
| Effect passes | [Effects.shader](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/Shaders/Effects.shader) | [Six shader files](https://github.com/keijiro/exmod/tree/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Assets/Demo/Effects/Shaders) | [Exmod.shader](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/Exmod.shader) |
| Holding one effect | Inspector property | Inspector property and keyboard | On-screen selector |
| MoveNet Core ML | 1.1.0 | 1.1.0 | 1.0.0 |
| Written guides | [Architecture](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Docs/Architecture.md) · [Effects](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Docs/Effects.md) | [Effects](https://github.com/keijiro/exmod/blob/b65d1e74b6bf570728260627fbc8fd6d39d92c75/Docs/Effects.md) | [README](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/README.md) |

The Opus guides came from a separate request after the implementation. The
drawing size contributes to the rougher outlines in the Astra screenshots.

## What changed during the runs

Times are minutes from the start of each run, accurate to about a minute.
The milestones come from the session logs.

### Claude Opus 5.6

| Minutes | Milestone |
| ---: | --- |
| 0–1 | Inspected the RVM demo and loaded the Unity style and workflow skills. |
| 1–8 | Planned the design in a single response of 45,803 output tokens. |
| 8–13 | Added MoveNet and the Anton typeface, then wrote the C# code, the shared shader library and the effects. |
| 14–16 | Compiled all 43 effect passes and fixed the shader warnings. |
| 17–18 | Captured contact sheets of every effect. They exposed shadow streaks, muddy gradients, breaks in the mask at thin limbs and a pose that lagged behind the silhouette. |
| 19–20 | Fixed the mask, the pose delay and the colors. Checked the effects with a second video. |
| 21–26 | Made final adjustments, measured the performance and fixed two console warnings. |

Three short requests followed: documentation, a fix for an effect missing
from the first cycle, and the commits. The recorded version includes them.

### Claude Sonnet 5.6

| Minutes | Milestone |
| ---: | --- |
| 0–1 | Inspected the demo and the RVM and MoveNet packages, and extracted sample frames from the test videos. |
| 1–14 | Planned the design, added MoveNet and wrote the mask processing. |
| 14–21 | Wrote the remaining C# code, a built-in block font and all 35 effects before compiling any of them. |
| 21–23 | Fixed name clashes and shader warnings, then wired up the scene. |
| 24–27 | Captured contact sheets of every effect and corrected nine of them. |
| 27–29 | Drew 400 random framings to check their spread, widened the closer shots and timed every effect. |
| 29–31 | Tested two more videos and kept the “KICK” lettering readable behind large figures. |
| 31–35 | Wrote the document, traced a console warning and made final adjustments from an overview of all effects. |

The commit came from a separate session, with no further work on the effects.

### GPT-6.3 Astra

| Minutes | Milestone |
| ---: | --- |
| 0–3 | Inspected the RVM demo, added MoveNet and implemented the beat clock. |
| 5 | Compiled the first six effects, including all three examples in the brief. |
| 6–12 | Tested a close-up and a full-body dance clip. Adjusted lettering and framing. Panels, contours and trails brought the count to 38. |
| 14–20 | Added the effect selector, 3D forms, typography, print textures and wrist-driven graphics, reaching 72 effects. |
| 21–23 | Switched from MoveNet Lightning to Thunder after losing wrists in the dance clip. Ran pose estimation and matting in parallel. |
| 24–30 | Reached 80 effects, checked all shader passes and built the macOS app. |

## What the sessions verified

Each agent chose its own tests, so the results in this section are not
directly comparable.

| | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | --- | --- | --- |
| Timing | A 20-second Editor sample covered 40 beats and produced 55 cuts, 15 of them on offbeats. | An 8-second Editor sample showed 22 shots on the beat grid, 6 of them on offbeats. | A simulation of 50 minutes produced 6,000 quarter-note triggers and 2,115 offbeats. |
| Shuffle | After the bug fix, all 43 effects appeared once each in the first 43 of 172 cuts, with none twice in a row. | No repeats among those 22 shots. A full cycle was not tested. | No repeats within a deck across 112 cycles. |
| Playback | Frame time averaged 16.89 ms at 1080p, or about 59 fps. GPU time averaged 8.46 ms and peaked at 14.29 ms in the heaviest effect. | The same sample ran at 59 fps. Each effect took 0.3 to 1.7 ms to draw at 2337 x 1315. | A 34-second Editor sample averaged 59.4 fps with no missing output frames. |
| macOS build | Not made | Not made | Completed without errors or warnings |
| Test footage | Two video files | Three video files | Two video files |
| Live camera | Not tested | Not tested | Not tested |

The Opus report also notes that fingertips and feet can break off when the
matte gets thin in fast motion. The Astra run did not establish sustained
performance for every effect. The Sonnet report notes that small areas which
RVM picks up by mistake can remain as outlined specks.

## Time and token usage

| Measure | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: | ---: |
| Working time | 25m 33.573s | 35m 23.608s | 30m 06.034s |
| Model responses | 32 | 96 | 148 |
| Tool calls by the model | 66 | 191 | 147 |
| Input | 6,478,781 | 19,720,033 | 20,737,114 |
| ↳ Uncached | 68 | 196 | 203,257 |
| ↳ Cache writes | 469,298 | 660,069 | 0 |
| ↳ Cache reads | 6,009,415 | 19,059,768 | 20,533,857 |
| ↳ Share read from the cache | 92.76% | 96.65% | 99.02% |
| Output | 151,600 | 323,241 | 56,461 |
| ↳ Thinking or reasoning | 63,472 | 219,519 | 7,901 |
| **Input + output** | **6,630,381** | **20,043,274** | **20,793,575** |

Input includes the conversation history and tool results that the model
received again with each response. Tool calls are not comparable one to one,
because a single call in any of the agents can run several commands.

Claude Code compacted the conversation once during each of its
implementations. The logs have no usage entry for those requests, so the
table leaves them out.

## Estimated API cost in USD

The estimates apply the standard API prices of
[Claude](https://platform.claude.com/docs/en/about-claude/pricing) and
[GPT-6.3 Astra](https://developers.openai.com/api/docs/pricing/), as checked on
25 December 2026 for Opus and Astra and on 26 December 2026 for Sonnet.
Each cell shows the rate per million tokens and the resulting cost.

| Billing category | Claude Opus 5.6 | Claude Sonnet 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: | ---: |
| Uncached input | $4.00 → $0.0003 | $2.00 → $0.0004 | $8.00 → $1.6261 |
| Cache writes (1 hour) | $8.00 → $3.7544 | $4.00 → $2.6403 | |
| Cache reads | $0.20 → $1.2019 | $0.10 → $1.9060 | $0.40 → $8.2135 |
| Output | $20.00 → $3.0320 | $10.00 → $3.2324 | $40.00 → $2.2584 |
| **Total** | **$7.99** | **$7.78** | **$12.10** |

The true costs of the Claude implementations are slightly higher because of
the unlogged compactions. Claude Code recorded $8.02 for the whole Sonnet
session, which contains nothing but the implementation and a short recap. The
entire Opus session, with the three later requests, came to $11.00. The Astra
figure excludes separate review sessions.

These are estimates of equivalent API usage, not billing records. They
assume that the recorded cache hits carry over to the API, and exclude
subscription fees, local computing costs and taxes.

## How the figures were calculated

The Opus and Sonnet figures each come from one session in Claude Code
2.1.358, and the Astra figures from one user request in Codex 0.180.0. All
span the prompt through the final report, with usage counted once per unique
model response. The original reports have the full accounting for
[Opus](https://github.com/keijiro/exmod/blob/a3846ae60ec94ccc1d2301414c73a78cd0c8c84e/Docs/Session-2026-12-25.md) and
[Astra](https://github.com/keijiro/exmod/blob/f9753c9db978a15dfff9350c5bbeee9578b8aa3a/Docs/Session-2026-12-25.md).
Sonnet has no such report, so its figures were taken from the session log for
this document. The same method reproduces the token counts of the Opus report.

Opus started from commit [`5578ed6`](https://github.com/keijiro/exmod/commit/5578ed686b1443fce337b2eeef776da877bcccac),
Sonnet and Astra from [`57fbda3`](https://github.com/keijiro/exmod/commit/57fbda37c5fd2efe1fc5fc5703d4529f9299f48e).
The only difference between the two is the development guidelines in
`AGENTS.md`.

## Original user prompt

The Japanese prompt given to Astra is reproduced verbatim. The others were
the same except for two sections. 作業の完了について, which sets the 30-minute
duration, was given only to Astra. 補足, which asks for documents and comments
in English, was given to Astra and Sonnet but not to Opus. Automatically
supplied project instructions and environment metadata are omitted.

<details>
<summary>Show the prompt</summary>

````text
このプロジェクトでは、カメラあるいは動画を映像ソースとして、それに対するリアルタイムビジュアルエフェクトを実装します。

現段階では、このプロジェクトは RVM を使用した単純な合成を行うだけのサンプルとなっています。

この RVM によって生成されたマスクを活用して各種の演出を作成していきます。

# 作業の完了について

Codex の Persistent モードを使用してクオリティの向上とバリエーションの増強を継続して行い、セッション開始から 30 分が経過した時点で作業を終了させてください（その時点で進めていた作業に区切りがついたら後始末を行なって終了とする）

# マスクについて

現状はシンプルにアルファ値を持ちていますが、これはくっきりとした境界線を持つ不透明マスクにしたいです。適切な補間方法を使ってアーティファクトを見えにくくして下さい。

# 演出のバリエーションについて

演出のバリエーションをできるだけ多く作成して下さい。具体的な数を指定はしませんが、少なくとも 20 個以上はあることを期待します。

これらの演出には以下のような要素を盛り込みます。

## 動きの要素

- y=e^-x の曲線を基本とした "fast-in, ease-out" の動きを盛り込みます。これは音楽のビートに合わせた演出とするためです。ビートの打たれる瞬間に演出が切り替わり、速い動きで始まって、それが次のビートまでに落ち着く、というような動きを基本とするわけです。
- それとは別に定常的な動きの要素も盛り込むようにしてださい。

## 描画の要素

- ベクターグラフィックスのような輪郭のくっきりした描画を基本として下さい。
- 単色のベタか、グラデーションを用いて下さい。
- それとは別に、ハーフトーン表現を利用できます。表現のバリエーションとして効果的に使って下さい。

## カラースキーム

- 色彩の強い３色のキーカラーを決め、その組み合わせで描画を行います。
- それらのキーカラーの組み合わせをいく通りか決めておき、パレットとして持ちます。
- 演出を切り替える際に、ランダムな確率でパレットの切り替えが発生します。

## クロップ範囲の変化

入力画像をそのままフルに使用する演出ばかりでは飽きがきてしまいます。入力画像はその中のランダムな一部範囲を切り出して利用するようにして下さい。

ただし、本当にランダムな範囲だと人物が写っていない範囲を切り出してしまう可能性があります。人物の位置を取得する用途に MoveNet を活用して下さい。

https://github.com/keijiro/unity-movenet-coreml

## 演出の例

以下にいくつか演出の例をあげます。これを参考に他のバリエーションを考えて下さい。

- 人物をハーフトーンで白黒描画。塗り潰しカラーの人物シルエットがその背後にスライドして入ってくる。背景は縞模様で、その縞は 0px から適切な太さへ ease-out する。
- 人物を塗り潰し描画するが、ランダムな基準軸をとり、その軸と垂直な方向に一定間隔でスライスしてズラす。そのズラし量が ease-out で 0 になる。背景にはブロック体で "KICK" と書かれており、それは別の基準軸でスライスする。
- 人物をポスタライズして描画。それにラティス変形をかける。変更量は ease-out で 0 になる。背景は変形した 3D 球体（ハーフトーンで描画）で、その球はまた別の方式で変形している。やはり変形量は ease-out する。

# 演出のタイミング

最終的には音楽に合わせることを想定していますが、ここでは仮に BPM 120 に合わせて切り替えを行なって下さい。4分音符で必ず発動し、8部音符ではランダムに発動して下さい。

# 補足

全てのドキュメントとコメントは英語で記してください。
````

</details>
