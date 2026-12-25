#include "UnityCG.cginc"

sampler2D _MainTex;
float4 _MainTex_TexelSize;
float3 _Ink, _Accent, _Paper;
float4 _Crop, _Variation;
float2 _Focus;
float _Decay, _Clock;

static const float Tau = 6.283185307;
#define Axis _Variation.xy
#define Rise (1 - _Decay)
#define Aspect (_MainTex_TexelSize.z / _MainTex_TexelSize.w)
#define Pixel _MainTex_TexelSize.y

// Work in picture heights so a disk stays round at every framing.
void VertPrint(float4 position : POSITION,
               float2 texCoord : TEXCOORD0,
               out float4 outPosition : SV_Position,
               out float2 p : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    p = (texCoord - 0.5) * float2(Aspect, 1);
}

float2 Turn(float2 p, float angle)
{
    float s, c;
    sincos(angle, s, c);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float2 Perp(float2 p) { return float2(-p.y, p.x); }
float2 Project(float2 p, float2 axis) { return float2(dot(p, axis), dot(p, Perp(axis))); }
float2 Canvas(float2 p) { return p / float2(Aspect, 1) + 0.5; }
float2 Source(float2 p) { return _Crop.xy + p * _Crop.zw / float2(Aspect, 1); }
float2 Anchor() { return (_Focus - _Crop.xy) * float2(Aspect, 1) / _Crop.zw; }
float Hash(float n) { return frac(52.982 * frac(0.06711056 * n + _Variation.z)); }
float Saw(float x) { return frac(x + 0.5) - 0.5; }
float2 Tile(float2 p) { return frac(p + 0.5) - 0.5; }

float Edge(float d)
{
    return saturate(0.5 - d / max(fwidth(d), 0.00001));
}

float Box(float2 p, float2 radius)
{
    float2 d = abs(p) - radius;
    return max(d.x, d.y);
}

float Stripe(float phase, float duty)
{
    float w = clamp(fwidth(phase), 0.0001, 1);
    float d = abs(Saw(phase)) * 2;
    float a = clamp((duty - d) / (2 * w) + 0.5, 0, min(1, duty / w));
    return max(a, 1 - (1 - duty) / w);
}

float Dots(float2 p, float tone)
{
    // Switch to holes in a solid plate past half coverage. This avoids
    // leaving a visible grid of pinholes in the brightest highlights.
    float2 q = Tile(p + step(0.5, tone) * 0.5);
    float d = abs(q.x) + abs(q.y);
    float shape = lerp(length(q), d * 0.8, smoothstep(0.26, 0.5, min(tone, 1 - tone)));
    float radius = sqrt(saturate(2 * min(tone, 1 - tone))) * 0.4;
    float w = max(length(fwidth(p)) * 0.34, 0.0001);
    float a = smoothstep(-w, w, radius - shape);
    return tone < 0.5 ? a : 1 - a;
}

float4 Print(float3 color) { return float4(color, 1); }

// Reconstruct the confidence field before cutting it. Group the 16 cubic
// B-spline taps into four bilinear fetches. Nonnegative weights keep stray
// highlights and overshoot from punching holes along the silhouette.
float4 Cubic(float2 uv)
{
    float2 size = _MainTex_TexelSize.zw;
    float2 q = uv * size - 0.5;
    float2 t = frac(q);
    float2 s = 1 - t;
    float2 w0 = s * s * s / 6;
    float2 w1 = (4 - 6 * t * t + 3 * t * t * t) / 6;
    float2 w3 = t * t * t / 6;
    float2 w2 = 1 - w0 - w1 - w3;
    float2 a = w0 + w1;
    float2 b = w2 + w3;
    float2 lo = (floor(q) + 0.5 - w0 / a) / size;
    float2 hi = (floor(q) + 1.5 + w3 / b) / size;
    return lerp(lerp(tex2D(_MainTex, lo), tex2D(_MainTex, float2(hi.x, lo.y)), b.x),
                lerp(tex2D(_MainTex, float2(lo.x, hi.y)), tex2D(_MainTex, hi), b.x), b.y);
}

float Cut(float confidence)
{
    // Only the contour gets fractional pixel coverage. Cap the derivative
    // across unrelated slices of the picture.
    float width = clamp(fwidth(confidence), 0.025, 0.65);
    return smoothstep(-0.65, 0.65, (confidence - 0.5) / width);
}

float Lightness(float3 rgb)
{
#ifndef UNITY_COLORSPACE_GAMMA
    rgb = LinearToGammaSpace(rgb);
#endif
    return dot(rgb, float3(0.299, 0.587, 0.114));
}

// x = luminance, y = silhouette coverage
float2 Portrait(float2 p)
{
    float2 uv = Source(p);
    float4 c = Cubic(uv);
    float inside = all(abs(uv - 0.5) <= 0.5);
    return float2(Lightness(c.rgb), Cut(c.a) * inside);
}

float Mask(float2 p) { return Portrait(p).y; }

float3 Poster(float l)
{
    float3 c = lerp(_Ink, _Accent, Edge(0.32 - l));
    return lerp(c, _Paper, Edge(0.62 - l));
}

float3 Duotone(float l)
{
    return lerp(_Ink, _Paper, smoothstep(0.12, 0.8, l));
}
