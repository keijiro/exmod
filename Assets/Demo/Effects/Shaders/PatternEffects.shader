Shader "Hidden/RVM/Effects/Pattern"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Common.hlsl"

// An LED wall. Dot size follows the tone, pulses run across the background, and
// the whole grid bursts outward on the beat.
float4 FragDotMatrix(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float cell = 0.021;
    float zoom = 1 + 0.4 * _Env;
    float2 anchor = _Focus.zw;
    float2 q = anchor + (p - anchor) / zoom;
    float2 node = (floor(q / cell) + 0.5) * cell;
    float2 spot = anchor + (node - anchor) * zoom; // the node on screen

    float reach = length(node - _Focus.xy);
    float radius;
    float3 ink;
    if (PersonDistance(node) < 0)
    {
        float tone = Tone(node);
        radius = cell * (0.16 + 0.34 * tone);
        ink = tone > 0.66 ? _Paper : tone > 0.33 ? _Light : _Mid;
    }
    else
    {
        radius = cell * (0.07 + 0.15 * (0.5 + 0.5 * sin(reach * 26 - _Clock * 8)));
        ink = _Mid * 0.45;
    }
    float shock = saturate(1 - abs(reach - (1 - _Env) * 1.4) / 0.07) * saturate(_Env * 8);
    radius = lerp(radius, cell * 0.48, shock);
    ink = lerp(ink, _Paper, shock);

    float3 color = lerp(_Ink, ink, Fill(length(p - spot) - radius * zoom));
    return float4(color, 1);
}

// An engraved portrait: wavy lines that swell with the shadows
float4 FragEngraving(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float angle = (_Seed.x - 0.5) * 1.4;
    float2 q = Rotate(p, angle);
    float period = 0.015;
    float wave = sin(q.x * 19 + _Clock * 3) * 0.004 + sin(q.x * 5 + _Seed.y * Tau) * 0.1 * _Env;
    float index = floor((q.y + wave) / period);
    float across = abs(q.y + wave - (index + 0.5) * period); // to the line center

    // The width comes from the tone on the line, so it varies only along it.
    float2 onLine = Rotate(float2(q.x, (index + 0.5) * period - wave), -angle);
    float width = period * lerp(0.08, 0.94, saturate(1.1 - 1.2 * Tone(onLine)));
    float3 portrait = lerp(_Paper, _Ink, Fill(across - width * 0.5));

    float swell = 0.5 + 0.5 * sin(q.x * 4 - _Clock * 3 + index * 0.35);
    float3 field = lerp(_ColorA, _ColorB, Fill(across - period * (0.08 + 0.3 * swell)));

    float d = PersonDistance(p);
    float3 color = lerp(field, portrait, Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.01));
    return float4(color, 1);
}

// How far the figure pushes up the line of a row at x
float RidgeRise(float x, float baseline, float index)
{
    float2 s = float2(x, baseline);
    float body = smoothstep(0.02, -0.07, PersonDistance(s));
    float noise = Noise(float2(x * 38 + index * 7.3, _Clock * 3));
    float bump = body * (0.3 + 0.7 * Tone(s));
    float rise = 0.12 * (1 - _Env) * bump * (0.8 + 0.4 * noise);
    return rise + (noise - 0.5) * (0.004 + 0.008 * body);
}

// Stacked lines pushed up by the figure, like a landscape made of its tones
float4 FragRidgeline(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    const float spacing = 0.024;
    const float maxRise = 0.16;
    const float weight = 0.0045;

    float3 color = _Ink;
    float first = floor((p.y - maxRise) / spacing);
    // From the front row to the back: each row hides those behind it.
    [loop]
    for (int i = 0; i < 9; i++)
    {
        float index = first + i;
        float baseline = index * spacing;
        float rise = RidgeRise(p.x, baseline, index);
        float slope = (RidgeRise(p.x + 0.002, baseline, index) - rise) / 0.002;
        float d = (p.y - baseline - rise) / sqrt(1 + slope * slope);
        if (d > weight) continue;
        float3 ink = lerp(_Mid, _Paper, saturate(rise / 0.09));
        color = lerp(_Ink, ink, Fill(abs(d) - weight * 0.5));
        break;
    }
    return float4(color, 1);
}

// Tiles that start as coarse blocks and refine, popping into place on the beat
float4 FragMosaic(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float cell = 0.026 + 0.11 * _Env;
    float2 index = floor(p / cell);
    float2 node = (index + 0.5) * cell;
    float size = cell * (0.94 - 0.5 * _Env * Hash21(index + _Seed.xy * 100));
    float corner = size * 0.2;
    float tile = SdBox(p - node, size * 0.5 - corner) - corner;

    float3 ink;
    if (PersonDistance(node) < 0)
    {
        float tone = Tone(node);
        ink = tone > 0.66 ? _Paper : tone > 0.33 ? _ColorC : _Ink * 3;
    }
    else
    {
        float band = frac((index.x + index.y) * cell * 2.2 - _Clock * 0.8);
        ink = band < 0.5 ? _ColorA : _ColorB;
    }
    return float4(lerp(_Ink, ink, Fill(tile)), 1);
}

// The picture remade of triangles, which shrink away and grow back on the beat
float4 FragTriangles(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float side = 0.042;
    float height = side * 0.866;

    // Triangles of the skewed grid
    float2 skew = float2(p.x / side - p.y / height * 0.5, p.y / height);
    float2 index = floor(skew);
    float2 f = skew - index;
    float upper = step(1, f.x + f.y);
    float2 middle = index + (1 + upper) / 3;
    float2 node = float2((middle.x + middle.y * 0.5) * side, middle.y * height);
    float2 r = upper > 0 ? node - p : p - node;
    float edge = max(max(-r.y, dot(r, float2(0.866, 0.5))), dot(r, float2(-0.866, 0.5)));

    float h = Hash21(index * 2 + upper + _Seed.xy * 71);
    float grow = saturate(1 - _Env * (0.3 + 1.4 * h));
    float tile = edge - height / 3 * grow + 0.0012;

    // A light figure against a dimmed backdrop, as the tiles alone would lose
    // its outline
    float tone = Tone(node);
    float3 ink;
    if (PersonDistance(node) < 0)
    {
        ink = tone < 0.5 ? lerp(_Ink, _Light, tone * 2) : lerp(_Light, _Paper, tone * 2 - 1);
    }
    else
    {
        float shimmer = Noise(node * 5 + _Clock * 0.8);
        ink = lerp(_ColorA, _ColorB, saturate(node.y + 0.1 + shimmer * 0.8));
        ink *= 0.2 + 0.3 * h;
    }
    float3 color = lerp(_Ink, ink, Fill(tile) * step(0.001, grow));
    color = lerp(color, _Paper, Stroke(PersonDistance(p), 0.007));
    return float4(color, 1);
}

// A three-ink risograph print: dot screens at different angles, knocked out of
// register on the beat
float4 FragRiso(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float cell = 0.0105;
    float shift = 0.004 + 0.11 * _Env;

    float2 a = p + float2(shift, shift * 0.3);       // shadows of the figure
    float2 b = p - float2(shift * 0.6, shift);       // tint of the silhouette
    float2 c = p + float2(-shift * 0.2, shift * 0.8); // radial tint behind

    float inkA = 0;
    float inkB = 0;
    float inkC = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 da = DotCenter(a, cell, Pi / 12, i);
        inkA = max(inkA, HalftoneDot(a, da, cell, Person(da) * (1.15 - 1.3 * Tone(da))));
        float2 db = DotCenter(b, cell, 5 * Pi / 12, i);
        inkB = max(inkB, HalftoneDot(b, db, cell, Person(db) * 0.55));
        float2 dc = DotCenter(c, cell, Pi / 4, i);
        float reach = length(dc - _Focus.zw);
        float wave = 0.5 + 0.5 * cos(reach * 14 - _Clock * 5);
        float fade = saturate(reach * 1.4 - 0.15);
        inkC = max(inkC, HalftoneDot(c, dc, cell, fade * (0.25 + 0.45 * wave)));
    }

    float3 color = _Paper;
    color *= lerp((float3)1, _Light, inkC);
    color *= lerp((float3)1, _Mid, inkB);
    color *= lerp((float3)1, _Dark, inkA);
    color *= lerp((float3)1, _Dark, Stroke(PersonDistance(a), 0.006));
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
            Name "DotMatrix"
            Tags { "Framing" = "Tight" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragDotMatrix
            ENDHLSL
        }

        Pass
        {
            Name "Engraving"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragEngraving
            ENDHLSL
        }

        Pass
        {
            Name "Ridgeline"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragRidgeline
            ENDHLSL
        }

        Pass
        {
            Name "Mosaic"
            Tags { "Framing" = "Tight" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragMosaic
            ENDHLSL
        }

        Pass
        {
            Name "Triangles"
            Tags { "Framing" = "Tight" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTriangles
            ENDHLSL
        }

        Pass
        {
            Name "Riso"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragRiso
            ENDHLSL
        }
    }
}
