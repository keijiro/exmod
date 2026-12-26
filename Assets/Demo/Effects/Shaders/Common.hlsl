// Shared by the effect shaders. EffectDirector sets these uniforms on the active
// material before every draw.
#ifndef RVM_DEMO_EFFECT_COMMON_INCLUDED
#define RVM_DEMO_EFFECT_COMMON_INCLUDED

#include "UnityCG.cginc"

sampler2D _MainTex;         // Upright 16:9 frame color
sampler2D _ToneTex;         // Smoothed luminance of the frame, sRGB-encoded
float4 _ToneTex_TexelSize;
sampler2D _FieldTex;        // Signed distance to the person, in frame heights
float4 _FieldTex_TexelSize;
float2 _Levels;             // Black and white points of the person's tones

float4 _OutputSize;         // Width, height, 1 / width, 1 / height
float4 _Crop;               // Frame region of this shot: xy center, z size
float4 _BodyCrop;           // Region framing the whole person
float4 _FaceCrop;           // Region framing the face
float4 _Focus;              // Screen positions of the head (xy) and torso (zw)

float _Env;                 // Beat envelope: 1 at the trigger, ~0 at the next one
float _ShotTime;            // Seconds since the trigger
float _Clock;               // Seconds, for steady motion
float4 _Seed;               // Random values in [0, 1), fixed for the shot
float2 _Axis;               // Random unit vector, fixed for the shot

float3 _ColorA;             // Key colors in roles shuffled for every shot
float3 _ColorB;
float3 _ColorC;
float3 _Dark;               // Key colors sorted by luminance
float3 _Mid;
float3 _Light;
float3 _Ink;                // Neutral black
float3 _Paper;              // Neutral white

static const float Aspect = 16.0 / 9;
static const float Pi = 3.14159265;
static const float Tau = 6.28318531;

void VertEffect(float4 position : POSITION,
                float2 texCoord : TEXCOORD0,
                out float4 outPosition : SV_Position,
                out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
}

//
// Coordinates
//
// Effects work in screen coordinates: the origin at the center, y up, and one
// unit equal to the output height, so one output pixel is Pixel() wide. A crop
// maps them into the frame: a crop of size s maps the screen height to a part s
// of the frame height.
//

float2 ScreenPoint(float2 texCoord)
{
    return (texCoord - 0.5) * float2(Aspect, 1);
}

float Pixel()
{
    return _OutputSize.w;
}

float2 FrameUV(float2 p, float4 crop)
{
    return crop.xy + p * float2(1 / Aspect, 1) * crop.z;
}

//
// Sampling the person
//

// Cubic B-spline sampling. Crops magnify these textures several times, where
// bilinear sampling would draw outlines as straight segments with visible
// corners and posterized tones as blocks.
float SampleSmooth(sampler2D map, float4 texelSize, float2 uv)
{
    float2 size = texelSize.zw;
    float2 texel = uv * size - 0.5;
    float2 i = floor(texel);
    float2 f = texel - i;
    float2 f2 = f * f;
    float2 f3 = f2 * f;
    float2 w0 = (1 - 3 * f + 3 * f2 - f3) / 6;
    float2 w1 = (4 - 6 * f2 + 3 * f3) / 6;
    float2 w3 = f3 / 6;
    float2 w2 = 1 - w0 - w1 - w3;
    float2 g0 = w0 + w1;
    float2 g1 = w2 + w3;
    float2 h0 = (i - 0.5 + w1 / g0) / size;
    float2 h1 = (i + 1.5 + w3 / g1) / size;
    float a = tex2Dlod(map, float4(h0.x, h0.y, 0, 0)).r;
    float b = tex2Dlod(map, float4(h1.x, h0.y, 0, 0)).r;
    float c = tex2Dlod(map, float4(h0.x, h1.y, 0, 0)).r;
    float d = tex2Dlod(map, float4(h1.x, h1.y, 0, 0)).r;
    return g0.y * (g0.x * a + g1.x * b) + g1.y * (g0.x * c + g1.x * d);
}

// Signed distance to the person's outline in screen units, negative inside. The
// frame's edges bound the person too, so that a shifted or scaled copy ends in a
// straight edge rather than in smeared border pixels.
float PersonDistance(float2 p, float4 crop)
{
    float2 uv = FrameUV(p, crop);
    float2 q = (abs(uv - 0.5) - 0.5) * float2(Aspect, 1);
    float bounds = length(max(q, 0)) + min(max(q.x, q.y), 0);
    return max(SampleSmooth(_FieldTex, _FieldTex_TexelSize, uv), bounds) / crop.z;
}

float PersonDistance(float2 p)
{
    return PersonDistance(p, _Crop);
}

// Tone of the frame at p, stretched so that the person spans black to white
float Tone(float2 p, float4 crop)
{
    float t = SampleSmooth(_ToneTex, _ToneTex_TexelSize, FrameUV(p, crop));
    return saturate((t - _Levels.x) / (_Levels.y - _Levels.x));
}

float Tone(float2 p)
{
    return Tone(p, _Crop);
}

//
// Antialiasing
//

// Coverage of the shape of a signed distance, with one pixel of antialiasing
float Fill(float d)
{
    return saturate(0.5 - d * _OutputSize.y);
}

float Stroke(float d, float width)
{
    return Fill(abs(d) - width * 0.5);
}

float Person(float2 p)
{
    return Fill(PersonDistance(p));
}

// Antialiased step for values other than screen distances. The ramp width is
// capped so that discontinuities, such as slice seams, stay sharp.
float Above(float value, float threshold)
{
    float width = clamp(fwidth(value), 1e-4, 0.1);
    return saturate((value - threshold) / width + 0.5);
}

// Three flat tones, split at one third and two thirds
float3 Posterize(float tone, float3 shadow, float3 middle, float3 highlight)
{
    return lerp(lerp(shadow, middle, Above(tone, 0.33)), highlight, Above(tone, 0.66));
}

//
// Halftone
//

// Center of one of the four cells around p, of a dot grid rotated by angle
float2 DotCenter(float2 p, float cell, float angle, int index)
{
    float s, c;
    sincos(angle, s, c);
    float2 q = float2(c * p.x + s * p.y, c * p.y - s * p.x) / cell;
    float2 center = (floor(q - 0.5) + float2((uint)index % 2, (uint)index / 2) + 0.5) * cell;
    return float2(c * center.x - s * center.y, s * center.x + c * center.y);
}

// Coverage of a dot whose area follows the value sampled at its center. At 1 the
// dots overlap enough to close the gaps between them.
float HalftoneDot(float2 p, float2 center, float cell, float value)
{
    float radius = sqrt(saturate(value)) * cell * 0.76;
    return Fill(length(p - center) - radius + Pixel());
}

//
// Shapes and noise
//

float2 Rotate(float2 p, float angle)
{
    float s, c;
    sincos(angle, s, c);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float SdBox(float2 p, float2 extent)
{
    float2 q = abs(p) - extent;
    return length(max(q, 0)) + min(max(q.x, q.y), 0);
}

float SdSegment(float2 p, float2 a, float2 b)
{
    float2 pa = p - a;
    float2 ba = b - a;
    return length(pa - ba * saturate(dot(pa, ba) / max(dot(ba, ba), 1e-8)));
}

float Hash11(float n)
{
    n = frac(n * 0.1031);
    n *= n + 33.33;
    n *= n + n;
    return frac(n);
}

float Hash21(float2 p)
{
    float3 q = frac(p.xyx * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return frac((q.x + q.y) * q.z);
}

float2 Hash22(float2 p)
{
    float3 q = frac(p.xyx * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return frac((q.xx + q.yz) * q.zy);
}

float Noise(float2 p)
{
    float2 i = floor(p);
    float2 f = p - i;
    f = f * f * (3 - 2 * f);
    return lerp(lerp(Hash21(i), Hash21(i + float2(1, 0)), f.x),
                lerp(Hash21(i + float2(0, 1)), Hash21(i + float2(1, 1)), f.x), f.y);
}

#endif
