#ifndef EXMOD_EFFECT_COMMON_INCLUDED
#define EXMOD_EFFECT_COMMON_INCLUDED

// Effects work in canvas space: the origin is at the center, Y points up and the
// canvas height is one. All distances are in canvas units, and negative ones are
// inside a shape.

#include "UnityCG.cginc"

static const float PI = 3.14159265;
static const float TAU = 6.28318531;

// Neutral colors that go with any palette
static const float3 Ink = float3(0.008, 0.008, 0.014);
static const float3 Paper = float3(0.95, 0.93, 0.87);

float4 _Canvas;         // x: aspect ratio, y: pixel size
float4 _Beat;           // x: beats since the cut, y: running beats
float4 _Seed;           // Random integers for Rand (x) and CellRand (y), new on every cut
float4 _Crop;           // Source rectangle (xy: origin, zw: size)
float4 _Focus;          // xy: head position, z: head size
float4 _Word;           // x: word index, y: word count
float4 _Joints[17];     // xy: position, z: confidence
float4 _KeyColors[3];   // Shuffled key colors, the first two contrast well

sampler2D _MaskTex;
float4 _MaskTex_TexelSize;
sampler2D _ToneTex;
float4 _ToneTex_TexelSize;
sampler2D _SolidTex;
UNITY_DECLARE_TEX2DARRAY(_WordTex);

#define Key0 (_KeyColors[0].rgb)
#define Key1 (_KeyColors[1].rgb)
#define Key2 (_KeyColors[2].rgb)

// Random numbers

// PCG3D (Jarzynski and Olano, 2020). The arguments must be integers.
float Hash(float3 v)
{
    uint3 x = asuint((int3)round(v)) * 1664525u + 1013904223u;
    x.x += x.y * x.z; x.y += x.z * x.x; x.z += x.x * x.y;
    x ^= x >> 16u;
    x.x += x.y * x.z; x.y += x.z * x.x; x.z += x.x * x.y;
    return (x.x >> 8) / 16777216.0;
}

// Random number that stays constant until the next cut. Solid.shader shares the seed
// and takes the indices from 40 up.
float Rand(int index)
{
    return Hash(float3(index, 7919, _Seed.x));
}

float RandRange(int index, float low, float high)
{
    return lerp(low, high, Rand(index));
}

float RandInt(int index, int low, int high)
{
    return low + min(floor(Rand(index) * (high - low + 1)), high - low);
}

float RandSign(int index)
{
    return Rand(index) < 0.5 ? -1 : 1;
}

// Random number per cell. The index has to stay under 64, or the numbers of
// neighboring rows overlap.
float CellRand(float2 cell, int index)
{
    return Hash(float3(cell.x, cell.y * 64 + index, _Seed.y));
}

// Motion

// Decays from one to zero after a cut. A speed of 5 leaves 8% after an eighth note and
// less than 1% by the next beat, so the motion settles before a cut on either.
float Hit(float speed)
{
    return exp(-speed * _Beat.x);
}

// Rises from zero to one after a cut.
float Rise(float speed)
{
    return 1 - Hit(speed);
}

float HitDelayed(float speed, float delay)
{
    return exp(-speed * max(_Beat.x - delay, 0));
}

// Geometry

float2 Direction(float angle)
{
    return float2(cos(angle), sin(angle));
}

float2 Rotate(float2 p, float angle)
{
    float s, c;
    sincos(angle, s, c);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float2 ToCanvas(float2 texCoord)
{
    return (texCoord - 0.5) * float2(_Canvas.x, 1);
}

float SdBox(float2 p, float2 extent)
{
    float2 d = abs(p) - extent;
    return length(max(d, 0)) + min(max(d.x, d.y), 0);
}

float SdSegment(float2 p, float2 a, float2 b)
{
    float2 pa = p - a;
    float2 ba = b - a;
    return length(pa - ba * saturate(dot(pa, ba) / max(dot(ba, ba), 1e-6)));
}

float SdTriangle(float2 p, float r)
{
    const float k = 1.7320508;
    p.x = abs(p.x) - r;
    p.y = p.y + r / k;
    if (p.x + k * p.y > 0) p = float2(p.x - k * p.y, -k * p.x - p.y) / 2;
    p.x -= clamp(p.x, -2 * r, 0);
    return -length(p) * sign(p.y);
}

float SdCross(float2 p, float r)
{
    p = abs(p);
    p = p.y > p.x ? p.yx : p;
    return SdBox(p, float2(r, r * 0.3));
}

// Smooth value noise
float2 Noise2(float2 p, int salt)
{
    float2 i = floor(p);
    float2 f = p - i;
    f = f * f * (3 - 2 * f);
    float2 n00 = float2(CellRand(i, salt), CellRand(i, salt + 1));
    float2 n10 = float2(CellRand(i + float2(1, 0), salt), CellRand(i + float2(1, 0), salt + 1));
    float2 n01 = float2(CellRand(i + float2(0, 1), salt), CellRand(i + float2(0, 1), salt + 1));
    float2 n11 = float2(CellRand(i + float2(1, 1), salt), CellRand(i + float2(1, 1), salt + 1));
    return lerp(lerp(n00, n10, f.x), lerp(n01, n11, f.x), f.y) * 2 - 1;
}

// Antialiased drawing. These return the coverage of a pixel. The width of an edge
// comes from the canvas instead of derivatives, which spike where an effect cuts the
// coordinates into cells. In return, distances have to be in canvas units: one taken
// at scaled coordinates needs the scale multiplied back.

float Fill(float d)
{
    return saturate(0.5 - d / _Canvas.y);
}

// Lines thinner than a pixel fade instead of breaking up.
float Stroke(float d, float width)
{
    return Fill(abs(d) - width / 2) * saturate(width / _Canvas.y);
}

// Stripes along x. The duty is the painted ratio.
float Stripes(float x, float pitch, float duty)
{
    float d = abs(frac(x / pitch) - 0.5) * pitch;
    return Fill(d - duty * pitch / 2) * saturate(duty * pitch / _Canvas.y);
}

// Tone above a threshold. The slope of a tone is unknown, so this one does depend on
// derivatives. The clamp keeps their spikes small.
float Above(float tone, float threshold)
{
    float w = clamp(fwidth(tone), 1e-4, 0.2);
    return saturate((tone - threshold) / w + 0.5);
}

float3 KeyAt(float index)
{
    return _KeyColors[(uint)(index - 3 * floor(index / 3) + 0.5) % 3].rgb;
}

// Endless bands of the key colors, one per unit of x. The scale converts x to
// canvas units.
float3 KeyBands(float x, float scale)
{
    float i = floor(x);
    float f = x - i;
    float edge = min(f, 1 - f) * scale / _Canvas.y;
    return lerp(KeyAt(f < 0.5 ? i - 1 : i + 1), KeyAt(i), saturate(edge + 0.5));
}

// Subject

float2 CanvasToSource(float2 p)
{
    return _Crop.xy + (p / float2(_Canvas.x, 1) + 0.5) * _Crop.zw;
}

// B-spline filter built from four bilinear samples. Crops magnify the textures a
// lot, and bilinear filtering alone would show the pixel grid on every contour.
float4 SampleBicubic(sampler2D tex, float4 texelSize, float2 uv)
{
    float2 x = uv * texelSize.zw - 0.5;
    float2 i = floor(x);
    float2 f = x - i;
    float2 w0 = (1 - f) * (1 - f) * (1 - f) / 6;
    float2 w1 = (4 + f * f * (3 * f - 6)) / 6;
    float2 w3 = f * f * f / 6;
    float2 w2 = 1 - w0 - w1 - w3;
    float2 g0 = w0 + w1;
    float2 g1 = w2 + w3;
    float2 h0 = (i - 0.5 + w1 / g0) * texelSize.xy;
    float2 h1 = (i + 1.5 + w3 / g1) * texelSize.xy;
    return g0.y * (g0.x * tex2Dlod(tex, float4(h0.x, h0.y, 0, 0)) +
                   g1.x * tex2Dlod(tex, float4(h1.x, h0.y, 0, 0))) +
           g1.y * (g0.x * tex2Dlod(tex, float4(h0.x, h1.y, 0, 0)) +
                   g1.x * tex2Dlod(tex, float4(h1.x, h1.y, 0, 0)));
}

// Signed distance from the silhouette. The mask has it in frame heights.
float PersonDistance(float2 p)
{
    float2 uv = CanvasToSource(p);
    return SampleBicubic(_MaskTex, _MaskTex_TexelSize, uv).r / _Crop.w;
}

// x: tone, y: ink line response
float2 PersonTone(float2 p)
{
    return SampleBicubic(_ToneTex, _ToneTex_TexelSize, CanvasToSource(p)).rg;
}

// Gradients

float3 ToOklab(float3 c)
{
    float3 lms = float3(dot(c, float3(0.4122215, 0.5363325, 0.0514460)),
                        dot(c, float3(0.2119035, 0.6806995, 0.1073970)),
                        dot(c, float3(0.0883025, 0.2817188, 0.6299787)));
    lms = pow(max(lms, 0), 1.0 / 3);
    return float3(dot(lms, float3(0.2104543, 0.7936178, -0.0040720)),
                  dot(lms, float3(1.9779985, -2.4285922, 0.4505937)),
                  dot(lms, float3(0.0259040, 0.7827718, -0.8086758)));
}

float3 FromOklab(float3 lab)
{
    float3 lms = lab.x + float3(dot(lab.yz, float2(0.3963378, 0.2158038)),
                                dot(lab.yz, float2(-0.1055613, -0.0638542)),
                                dot(lab.yz, float2(-0.0894842, -1.2914855)));
    lms = lms * lms * lms;
    return saturate(float3(dot(lms, float3(4.0767417, -3.3077116, 0.2309699)),
                           dot(lms, float3(-1.2684380, 2.6097574, -0.4131940)),
                           dot(lms, float3(-0.0041961, -0.7034186, 1.7076147))));
}

// Mixes two key colors without the gray that a plain mix of complementary colors goes
// through. Similar hues connect around the hue circle. Between distant hues, that way
// leads through colors foreign to the palette, so they connect through Paper instead.
float3 VividMix(float3 color1, float3 color2, float t)
{
    float3 lab1 = ToOklab(color1);
    float3 lab2 = ToOklab(color2);
    float hue1 = atan2(lab1.z, lab1.y);
    float hue2 = atan2(lab2.z, lab2.y);
    float turn = hue2 - hue1;
    turn -= TAU * round(turn / TAU);
    if (abs(turn) > PI / 2) return lerp(t < 0.5 ? color1 : color2, Paper, 1 - abs(t * 2 - 1));
    float chroma = lerp(length(lab1.yz), length(lab2.yz), t);
    return FromOklab(float3(lerp(lab1.x, lab2.x, t), chroma * Direction(hue1 + turn * t)));
}

// Tonal rendering

// Three-level posterization. The thresholds lie around the mean tone of the subject,
// which is always 0.5.
float3 Poster(float tone, float3 dark, float3 middle, float3 light)
{
    return lerp(lerp(dark, middle, Above(tone, 0.36)), light, Above(tone, 0.64));
}

// Hand-drawn style contour lines
float Lines(float ink)
{
    return Above(ink, 0.3);
}

// Round-dot screen. Returns the ink coverage for the given darkness.
float Dots(float2 p, float darkness, float pitch, float angle)
{
    float2 s, c;
    sincos(Rotate(p, angle) / pitch * TAU, s, c);
    float value = (c.x + c.y) / 4 + 0.5;
    float slope = length(s) / 4 * TAU / pitch;

    // The overshoot leaves no specks at zero and no pinholes at one.
    float level = lerp(1.04, -0.04, saturate(darkness));
    return saturate((value - level) / max(slope * _Canvas.y, 0.002) + 0.5);
}

// Line screen. The angle is the direction of the lines.
float LineScreen(float2 p, float darkness, float pitch, float angle)
{
    return Stripes(Rotate(p, -angle).y, pitch, saturate(darkness));
}

// Letters

// Signed distance from a word that fills x: [-1, 1], y: [-0.5, 0.5]. The factors follow
// from the slice layout in WordAtlas.cs. Outside a slice, the distance to its border
// continues the field.
float WordDistance(float2 q, float index)
{
    float2 uv = q * float2(0.4, 0.8) + 0.5;
    float slice = index - _Word.y * floor(index / _Word.y);
    float2 inside = saturate(uv);
    float d = UNITY_SAMPLE_TEX2DARRAY_LOD(_WordTex, float3(inside, slice), 0).r / 0.8;
    return d + length((uv - inside) / float2(0.4, 0.8));
}

// 3D shapes

// Output of Solid.shader. W is the coverage, and XYZ depend on the shape: either the
// weights of the key colors, or x: shade, y: one in front of the subject and zero
// behind it, z: rim. Multisampling blends the edges with the empty background, hence
// the division.
float4 SolidSample(float2 p)
{
    float4 s = tex2Dlod(_SolidTex, float4(p / float2(_Canvas.x, 1) + 0.5, 0, 0));
    return float4(s.rgb / max(s.a, 1e-3), s.a);
}

#endif
