Shader "Hidden/RVM/Effects/Silhouette"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Common.hlsl"

// A black and white halftone portrait. A flat silhouette slides in behind it
// over stripes that grow out of nothing.
float4 FragHalftoneSlide(float4 position : SV_Position,
                         float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);

    float2 normal = normalize(float2(1, _Seed.x < 0.5 ? 1 : -1));
    float period = 0.12;
    float width = period * 0.5 * (1 - _Env);
    float phase = dot(p, normal) / period - _Clock * 0.6;
    float stripe = Fill(abs(frac(phase) - 0.5) * period - width * 0.5 + Pixel() * 0.5);
    float3 color = lerp(_ColorA, _ColorB, stripe);

    float side = _Seed.y < 0.5 ? -1 : 1;
    float2 slide = float2(side * (0.07 + 1.2 * _Env), 0.025 + 0.01 * sin(_Clock * 2.5));
    color = lerp(color, _ColorC, Person(p - slide));

    float d = PersonDistance(p);
    float cell = 0.012;
    float ink = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 center = DotCenter(p, cell, Pi / 12, i);
        ink = max(ink, HalftoneDot(p, center, cell, 1.05 - 1.1 * Tone(center)));
    }
    color = lerp(color, lerp(_Paper, _Ink, ink), Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.007));
    return float4(color, 1);
}

// Three ink silhouettes out of register settle toward a dot portrait, like a
// misprint.
float4 FragTripleInk(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float3 inks[3] = { _ColorA, _ColorB, _ColorC };
    float spin = _Clock * 0.9 + _Seed.x * Tau;
    float radius = 0.022 + 0.3 * _Env;

    float3 color = _Paper;
    for (int k = 0; k < 3; k++)
    {
        float angle = spin + k * Tau / 3;
        float2 offset = float2(cos(angle), sin(angle)) * radius;
        color *= lerp((float3)1, inks[k], Person(p - offset));
    }

    // The inks pile up dark over the figure, so its highlights are drawn as paper
    // dots on top.
    float cell = 0.01;
    float light = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 center = DotCenter(p, cell, Pi / 4, i);
        light = max(light, HalftoneDot(p, center, cell, 1.6 * Tone(center) - 0.5));
    }
    color = lerp(color, _Paper, light * Person(p));
    return float4(color, 1);
}

// Contour lines flow out of the outline. On the beat a wavefront sweeps out from
// the figure and draws them again.
float4 FragContourRipple(float4 position : SV_Position,
                         float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float d = PersonDistance(p);

    float spacing = 0.07;
    float ring = d / spacing - _Clock * 0.9;
    float band = Fill((abs(frac(ring) - 0.5) - 0.24) * spacing);
    float3 ringColor = frac(floor(ring) * 0.5) < 0.25 ? _Mid : _Light;
    float front = (1 - _Env) * 1.5;

    float3 color = _Dark;
    color = lerp(color, ringColor, band * Fill(d - front));
    color = lerp(color, _Paper, Stroke(d - front, 0.022 + 0.1 * _Env));
    color = lerp(color, Posterize(Tone(p), _Ink, _Mid, _Paper), Fill(d));
    color = lerp(color, _Paper, Stroke(d, 0.01));
    return float4(color, 1);
}

// Scaled copies of the silhouette nest around the figure, thrown outward on the
// beat and breathing afterwards.
float4 FragEchoScale(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float3 inks[3] = { _ColorA, _ColorB, _ColorC };
    float2 anchor = _Focus.zw;
    float spread = 0.14 + 0.4 * _Env + 0.012 * sin(_Clock * 3);

    float3 color = _Ink;
    for (int k = 5; k > 0; k--)
    {
        float scale = 1 + k * spread;
        float d = PersonDistance(anchor + (p - anchor) / scale) * scale;
        color = lerp(color, inks[(uint)k % 3], Fill(d));
    }

    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.012));
    color = lerp(color, Posterize(Tone(p), _Ink, _Mid, _Paper), Fill(d));
    return float4(color, 1);
}

// Flat design: the figure over a disc that pops in, casting a long shadow that
// stretches away from it.
float4 FragLongShadow(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float radius = 0.38 * (1 - _Env) + 0.008 * sin(_Clock * 2);
    float3 color = lerp(_ColorA, _ColorB, Fill(length(p - _Focus.xy) - radius));

    // The shadow is the silhouette swept along its direction, which sphere
    // tracing back toward the figure finds.
    float2 direction = normalize(float2(_Seed.x < 0.5 ? 1 : -1, -0.75));
    float reach = 1.6 * (1 - _Env);
    float t = 0;
    float nearest = 1e3;
    [loop]
    for (int i = 0; i < 48; i++)
    {
        float step = PersonDistance(p - direction * t);
        nearest = min(nearest, step);
        if (t >= reach || nearest < -Pixel()) break;
        t = min(t + max(step, 0.004), reach);
    }
    // Squaring deepens the color without graying it.
    color = lerp(color, color * (0.8 * color + 0.1), Fill(nearest));

    float d = PersonDistance(p);
    color = lerp(color, Posterize(Tone(p), _Dark, _ColorC, _Paper), Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.006));
    return float4(color, 1);
}

// A line splits the screen into two color worlds. It whips around on the beat
// while the halves slide apart.
float4 FragDuotoneSplit(float4 position : SV_Position,
                        float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float turn = _Seed.y < 0.5 ? Pi : -Pi;
    float angle = _Seed.x * Pi + _Env * turn + _Clock * 0.15;
    float2 normal = float2(cos(angle), sin(angle));
    float side = dot(p, normal);
    float2 along = float2(-normal.y, normal.x);
    float2 q = p + along * (side > 0 ? 0.2 : -0.2) * _Env;

    float d = PersonDistance(q);
    float tone = Tone(q);
    float3 front = lerp(_ColorA, Posterize(tone, _Ink, _ColorB, _Paper), Fill(d));
    float3 back = lerp(_ColorB, Posterize(tone, _Paper, _ColorA, _Ink), Fill(d));
    float3 color = lerp(back, front, Fill(-side));
    color = lerp(color, _Paper, Stroke(side, 0.012));
    return float4(color, 1);
}

// Signed distance to the silhouette swept downward by the given length
float SweptDistance(float2 p, float reach)
{
    float t = 0;
    float nearest = 1e3;
    [loop]
    for (int i = 0; i < 32; i++)
    {
        float step = PersonDistance(p + float2(0, t));
        nearest = min(nearest, step);
        if (t >= reach || nearest < -Pixel()) break;
        t = min(t + max(step, 0.005), reach);
    }
    return nearest;
}

// Drips hanging from the silhouette, one per column: the silhouette swept down
// within a narrow band, to a round end.
float DripDistance(float2 p, float width, float reach, float seed)
{
    float column = floor(p.x / width);
    float2 h = Hash22(float2(column, seed));
    float radius = width * (0.22 + 0.2 * h.x);
    float x = p.x - (column + 0.5) * width;
    if (abs(x) >= radius + Pixel()) return 1;
    float stretch = 0.75 + 0.5 * Noise(float2(column * 0.71, _Clock * 1.3 + seed));
    float len = reach * h.y * h.y * stretch;
    float cap = sqrt(max(radius * radius - x * x, 0)) - radius;
    return max(SweptDistance(p, max(len + cap, 0)), abs(x) - radius);
}

// The silhouette melts into drips that pull back up over the beat.
float4 FragMelt(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float3 color = _ColorA;
    color = lerp(color, _ColorB, Fill(DripDistance(p, 0.055, 0.12 + 0.9 * _Env, _Seed.y * 40)));
    float2 q = p + float2(0.021, 0);
    color = lerp(color, _ColorC, Fill(DripDistance(q, 0.038, 0.07 + 0.6 * _Env, _Seed.x * 40)));

    float d = PersonDistance(p);
    color = lerp(color, Posterize(Tone(p), _Ink, _ColorC, _Paper), Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.006));
    return float4(color, 1);
}

// A die-cut sticker of the figure pops onto a turning sunburst.
float4 FragSticker(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 anchor = _Focus.zw;
    float2 r = p - anchor;
    float turns = atan2(r.y, r.x) / Tau + _Clock * 0.04;
    float ray = (abs(frac(turns * 16) - 0.5) - 0.25) / 16 * Tau * length(r);
    float3 color = lerp(_ColorA, _ColorB, Fill(ray));
    color = lerp(_ColorC, color, Fill(length(r) - (1 - _Env) * 2.2));

    float scale = 1 + 0.35 * _Env;
    float d = PersonDistance(anchor + r / scale) * scale;
    color = lerp(color, _Ink, Fill(d - 0.038));
    color = lerp(color, _Paper, Fill(d - 0.026));

    float cell = 0.011;
    float ink = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 spot = DotCenter(p, cell, Pi / 6, i);
        float tone = Tone(anchor + (spot - anchor) / scale);
        ink = max(ink, HalftoneDot(p, spot, cell, 1.05 - 1.1 * tone));
    }
    color = lerp(color, lerp(_Paper, _Dark, ink), Fill(d));
    return float4(color, 1);
}

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        Pass
        {
            Name "HalftoneSlide"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragHalftoneSlide
            ENDHLSL
        }

        Pass
        {
            Name "TripleInk"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTripleInk
            ENDHLSL
        }

        Pass
        {
            Name "ContourRipple"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragContourRipple
            ENDHLSL
        }

        Pass
        {
            Name "EchoScale"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragEchoScale
            ENDHLSL
        }

        Pass
        {
            Name "LongShadow"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragLongShadow
            ENDHLSL
        }

        Pass
        {
            Name "DuotoneSplit"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragDuotoneSplit
            ENDHLSL
        }

        Pass
        {
            Name "Melt"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragMelt
            ENDHLSL
        }

        Pass
        {
            Name "Sticker"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSticker
            ENDHLSL
        }
    }
}
