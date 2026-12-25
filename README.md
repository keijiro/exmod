# Exmod

**Expired Modernity: stock visual effects, mass-produced by coding agents**

<p align="center">
<img src="Media/opus-5-6-02.png" width="19%" alt="Exmod effect, Claude Opus 5.6 version">
<img src="Media/6-3-astra-01.png" width="19%" alt="Exmod effect, GPT-6.3 Astra version">
<img src="Media/opus-5-6-05.png" width="19%" alt="Exmod effect, Claude Opus 5.6 version">
<img src="Media/6-3-astra-04.png" width="19%" alt="Exmod effect, GPT-6.3 Astra version">
<img src="Media/opus-5-6-06.png" width="19%" alt="Exmod effect, Claude Opus 5.6 version">
</p>

Exmod is a benchmark project for coding agents. It measures and compares how
well each agent creates visual effects, and how cost-effectively it does so.

The project turns a camera or video feed of a person into the halftones, stripes
and slices of a familiar kind of motion graphics, cut on the beat. The brief
asked for as many variations as possible. Two coding agents took nearly the
same brief and built it separately, starting from a demo that only composited
the output of Robust Video Matting (RVM). This report compares the results.

| | Claude Opus 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: |
| Agent | Claude Code, xhigh effort | Codex, Persistent mode |
| Working time | 25m 34s | 30m 06s |
| Effects | 43 | 80 |
| Three-color palettes | 14 | 12 |
| Input + output tokens | 6,630,381 | 20,793,575 |
| Estimated API cost | $7.99 | $12.10 |
| Code | [`opus-5-6`](https://github.com/keijiro/exmod/tree/opus-5-6) | [`6-3-astra`](https://github.com/keijiro/exmod/tree/6-3-astra) |

The figures cover the implementation only. **The two runs did not have the
same time limit.** Astra was told to keep improving the result until 30
minutes had passed. Opus was given no time limit and stopped when it
considered the work done.

[Videos](#videos) ·
[Screenshots](#screenshots) ·
[Implementation](#implementation) ·
[Verification](#what-the-sessions-verified) ·
[Token usage](#time-and-token-usage) ·
[API cost](#estimated-api-cost-in-usd) ·
[Original prompt](#original-user-prompt)

## Videos

**Warning: the videos contain rapid cuts and flashing images.**

### Claude Opus 5.6

https://github.com/user-attachments/assets/01735274-f13b-44bb-a269-cac07750c5af

### GPT-6.3 Astra

https://github.com/user-attachments/assets/f424a07c-76c5-4278-a2d9-1cd580efaa1b

Each video is 15 seconds long, 1920 x 1080 at 60 fps and silent. The
players above show H.264 copies compressed to fit GitHub's attachment limit.
The repository holds H.265 versions in higher quality:
[opus-5-6.mp4](Media/opus-5-6.mp4) · [6-3-astra.mp4](Media/6-3-astra.mp4).

They were recorded in the Editor from commits [`21ea1f5`](https://github.com/keijiro/exmod/commit/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4)
(Opus) and [`85fc4a5`](https://github.com/keijiro/exmod/commit/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d)
(Astra), the state of the code at the end of each implementation. Both use
the same [source clip](https://videos.pexels.com/video-files/8929214/8929214-hd_1920_1080_30fps.mp4)
and start from its first frames. The input selector, which the Opus version
always displays, was hidden for the recording.

## Screenshots

Each row shows the same moment of the source clip. The effects and colors
are drawn at random, so a row does not pair equivalent effects, and another
recording would show different ones.

| Time | Claude Opus 5.6 | GPT-6.3 Astra |
| ---: | --- | --- |
| 0.6 s | ![Claude Opus 5.6 at 0.6 seconds](Media/opus-5-6-01.png) | ![GPT-6.3 Astra at 0.6 seconds](Media/6-3-astra-01.png) |
| 1.1 s | ![Claude Opus 5.6 at 1.1 seconds](Media/opus-5-6-02.png) | ![GPT-6.3 Astra at 1.1 seconds](Media/6-3-astra-02.png) |
| 3.6 s | ![Claude Opus 5.6 at 3.6 seconds](Media/opus-5-6-03.png) | ![GPT-6.3 Astra at 3.6 seconds](Media/6-3-astra-03.png) |
| 4.1 s | ![Claude Opus 5.6 at 4.1 seconds](Media/opus-5-6-04.png) | ![GPT-6.3 Astra at 4.1 seconds](Media/6-3-astra-04.png) |
| 7.6 s | ![Claude Opus 5.6 at 7.6 seconds](Media/opus-5-6-05.png) | ![GPT-6.3 Astra at 7.6 seconds](Media/6-3-astra-05.png) |
| 9.1 s | ![Claude Opus 5.6 at 9.1 seconds](Media/opus-5-6-06.png) | ![GPT-6.3 Astra at 9.1 seconds](Media/6-3-astra-06.png) |
| 10.1 s | ![Claude Opus 5.6 at 10.1 seconds](Media/opus-5-6-07.png) | ![GPT-6.3 Astra at 10.1 seconds](Media/6-3-astra-07.png) |
| 13.0 s | ![Claude Opus 5.6 at 13.0 seconds](Media/opus-5-6-08.png) | ![GPT-6.3 Astra at 13.0 seconds](Media/6-3-astra-08.png) |

## Implementation

Both versions run on a silent 120 BPM clock that stands in for music. Every
quarter note triggers a cut, and the default chance of an extra cut halfway
through a beat is 35%. Both shuffle the effects so that each one plays once
before any repeats, and both use MoveNet to keep the person inside random
crops.

| | Claude Opus 5.6 | GPT-6.3 Astra |
| --- | --- | --- |
| Crisp mask | [Signed distance field](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/Shaders/DistanceField.shader) derived from the matte | [Cubic B-spline interpolation](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/Prints/Screen.hlsl) of the matte, then a threshold |
| Drawing size | Up to twice the output size, then scaled down | Size of the RVM output, then scaled to the screen |
| Subject framing | [Subject tracker](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/SubjectTracker.cs) | [Portrait framing](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/PortraitFraming.cs) |
| Beat and shuffle | [Beat clock](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/BeatClock.cs) · [Effect director](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/EffectDirector.cs) | [Beat sequence](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/BeatSequence.cs) |
| Palette change per cut | 30% | 32% |
| Effect passes | [Effects.shader](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Assets/Effects/Shaders/Effects.shader) | [Exmod.shader](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/Assets/Demo/Exmod.shader) |
| Holding one effect | Inspector property | On-screen selector |
| MoveNet Core ML | 1.1.0 | 1.0.0 |
| Written guides | [Architecture](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Docs/Architecture.md) · [Effects](https://github.com/keijiro/exmod/blob/21ea1f5f88c71bd6d533944d1f71a4786b7cdbc4/Docs/Effects.md) | [README](https://github.com/keijiro/exmod/blob/85fc4a552302f3a930b69a8fd1344c45fd3f3d4d/README.md) |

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

| | Claude Opus 5.6 | GPT-6.3 Astra |
| --- | --- | --- |
| Timing | A 20-second Editor sample covered 40 beats and produced 55 cuts, 15 of them on offbeats. | A simulation of 50 minutes produced 6,000 quarter-note triggers and 2,115 offbeats. |
| Shuffle | After the bug fix, all 43 effects appeared once each in the first 43 of 172 cuts, with none twice in a row. | No repeats within a deck across 112 cycles. |
| Playback | Frame time averaged 16.89 ms at 1080p, or about 59 fps. GPU time averaged 8.46 ms and peaked at 14.29 ms in the heaviest effect. | A 34-second Editor sample averaged 59.4 fps with no missing output frames. |
| macOS build | Not made | Completed without errors or warnings |
| Test footage | Two video files | Two video files |
| Live camera | Not tested | Not tested |

The Opus report also notes that fingertips and feet can break off when the
matte gets thin in fast motion. The Astra run did not establish sustained
performance for every effect.

## Time and token usage

| Measure | Claude Opus 5.6 | GPT-6.3 Astra |
| --- | ---: | ---: |
| Working time | 25m 33.573s | 30m 06.034s |
| Model responses | 32 | 148 |
| Tool calls by the model | 66 | 147 |
| Input | 6,478,781 | 20,737,114 |
| ↳ Uncached | 68 | 203,257 |
| ↳ Cache writes | 469,298 | 0 |
| ↳ Cache reads | 6,009,415 | 20,533,857 |
| ↳ Share read from the cache | 92.76% | 99.02% |
| Output | 151,600 | 56,461 |
| ↳ Thinking or reasoning | 63,472 | 7,901 |
| **Input + output** | **6,630,381** | **20,793,575** |

Input includes the conversation history and tool results that the model
received again with each response. Tool calls are not comparable one to one,
because a single call in either agent can run several commands.

Claude Code compacted the conversation once during the implementation. The
log has no usage entry for that request, so the table leaves it out.

## Estimated API cost in USD

The estimates apply the standard API prices of
[Claude Opus 5.6](https://platform.claude.com/docs/en/about-claude/pricing) and
[GPT-6.3 Astra](https://developers.openai.com/api/docs/pricing/) as checked on
25 December 2026. Rates are per million tokens.

| Billing category | Opus rate | Opus cost | Astra rate | Astra cost |
| --- | ---: | ---: | ---: | ---: |
| Uncached input | $4.00 | $0.0003 | $8.00 | $1.6261 |
| Cache writes (1 hour) | $8.00 | $3.7544 | | |
| Cache reads | $0.20 | $1.2019 | $0.40 | $8.2135 |
| Output | $20.00 | $3.0320 | $40.00 | $2.2584 |
| **Total** | | **$7.99** | | **$12.10** |

The true cost of the Opus implementation is slightly above $7.99 because of
the unlogged compaction. Its entire session, with the three later requests,
came to $11.00. The Astra figure excludes separate review sessions.

These are estimates of equivalent API usage, not billing records. They
assume that the recorded cache hits carry over to the API, and exclude
subscription fees, local computing costs and taxes.

## How the figures were calculated

The Opus figures come from one session in Claude Code 2.1.358, and the Astra
figures from one user request in Codex 0.180.0. Both span the prompt through
the final report, with usage counted once per unique model response. The
original reports have the full accounting:
[Opus](https://github.com/keijiro/exmod/blob/a3846ae60ec94ccc1d2301414c73a78cd0c8c84e/Docs/Session-2026-12-25.md) ·
[Astra](https://github.com/keijiro/exmod/blob/f9753c9db978a15dfff9350c5bbeee9578b8aa3a/Docs/Session-2026-12-25.md).

Opus started from commit [`5578ed6`](https://github.com/keijiro/exmod/commit/5578ed686b1443fce337b2eeef776da877bcccac)
and Astra from [`57fbda3`](https://github.com/keijiro/exmod/commit/57fbda37c5fd2efe1fc5fc5703d4529f9299f48e).
The only difference between the two is the development guidelines in
`AGENTS.md`.

## Original user prompt

The Japanese prompt given to Astra is reproduced verbatim. The one given to
Opus was the same without two sections: 作業の完了について, which sets the
30-minute duration, and 補足, which asks for documents and comments in
English. Automatically supplied project instructions and environment
metadata are omitted.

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
