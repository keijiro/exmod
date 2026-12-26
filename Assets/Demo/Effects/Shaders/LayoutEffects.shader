Shader "Hidden/RVM/Effects/Layout"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Common.hlsl"

// Tilted panels, each with its own framing and colors, slide in from opposite
// directions.
float4 FragBlinds(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float count = 4 + floor(_Seed.x * 3);
    float tilt = (_Seed.y - 0.5) * 0.6;
    float u = ((p.x + p.y * tilt) / Aspect + 0.5) * count;
    float panel = floor(u);
    float direction = frac(panel * 0.5) < 0.25 ? 1 : -1;

    // Only framings that center the person, as a panel shows a narrow slice.
    float4 crop = Hash11(panel * 7.3 + _Seed.z * 91) < 0.55 ? _BodyCrop : _FaceCrop;
    float center = ((panel + 0.5) / count - 0.5) * Aspect;
    float slide = direction * (0.7 * _Env + 0.02 * sin(_Clock * 1.5 + panel * 2));
    float2 q = float2(p.x - center, p.y + slide);

    float3 inks[3] = { _ColorA, _ColorB, _ColorC };
    uint k = (uint)(panel + 9) % 3;
    float d = PersonDistance(q, crop);
    float3 figure = Posterize(Tone(q, crop), _Ink, inks[(k + 1) % 3], _Paper);
    float3 color = lerp(inks[k], figure, Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.008));

    // Gutters, which also cover the seams between panels
    float edge = (0.5 - abs(frac(u) - 0.5)) / count * Aspect;
    color = lerp(color, _Paper, Fill(edge - 0.007));
    return float4(color, 1);
}

// A grid of one close framing in different colors, sliding into place cell by
// cell
float4 FragWarholGrid(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float count = _Seed.x < 0.6 ? 2 : 3;
    float2 cell = floor(texCoord * count);
    float2 local = frac(texCoord * count);
    local.x += (frac((cell.x + cell.y) * 0.5) < 0.25 ? 1 : -1) * 0.65 * _Env;

    float id = cell.x + cell.y * count;
    float zoom = 1 + 0.04 * sin(_Clock * 2 + id * 1.7);
    float2 q = ScreenPoint(local) / zoom;
    // Cells are small, so they show a close framing.
    float4 crop = _Seed.z < 0.6 ? _FaceCrop : _BodyCrop;

    float3 inks[3] = { _ColorA, _ColorB, _ColorC };
    uint k = (uint)(id + floor(_Seed.y * 3)) % 3;
    // Distances within a cell are count times smaller on screen.
    float d = PersonDistance(q, crop) * zoom / count;
    float3 figure = Posterize(Tone(q, crop), inks[(k + 1) % 3], inks[(k + 2) % 3], _Paper);
    float3 color = lerp(inks[k], figure, Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.005));
    color = lerp(_Ink, color, step(0, local.x) * step(local.x, 1));

    float2 edge = (0.5 - abs(frac(texCoord * count) - 0.5)) / count * float2(Aspect, 1);
    color = lerp(color, _Paper, Fill(min(edge.x, edge.y) - 0.007));
    return float4(color, 1);
}

// Three columns: a halftone face, the full figure as a solid, and contour lines
float4 FragTriptych(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float column = floor(texCoord.x * 3);
    float center = (column - 1) / 3 * Aspect;
    float slide = (column == 1 ? -1 : 1) * 0.65 * _Env;
    float2 q = float2(p.x - center, p.y + slide);

    float3 color;
    if (column == 0)
    {
        float cell = 0.012;
        float ink = 0;
        for (int i = 0; i < 4; i++)
        {
            float2 spot = DotCenter(q, cell, Pi / 12, i);
            float value = 1.05 - 1.1 * Tone(spot, _FaceCrop);
            ink = max(ink, HalftoneDot(q, spot, cell, value));
        }
        float d = PersonDistance(q, _FaceCrop);
        color = lerp(_ColorA, lerp(_Paper, _Ink, ink), Fill(d));
        color = lerp(color, _Ink, Stroke(d, 0.008));
    }
    else if (column == 1)
    {
        float stripe = Fill((abs(frac(p.y * 12 + _Clock * 0.8) - 0.5) - 0.25) / 12);
        color = lerp(_ColorB, _Dark, stripe);
        float d = PersonDistance(q, _BodyCrop);
        color = lerp(color, _Paper, Fill(d - 0.016));
        color = lerp(color, _ColorC, Fill(d));
    }
    else
    {
        float d = PersonDistance(q);
        float spacing = 0.035;
        float ring = abs(frac(d / spacing - _Clock * 0.8) - 0.5) - 0.18;
        color = lerp(_ColorC, _Ink, Fill(ring * spacing));
        color = lerp(color, Posterize(Tone(q), _Ink, _ColorA, _Paper), Fill(d));
    }

    float edge = (0.5 - abs(frac(texCoord.x * 3) - 0.5)) / 3 * Aspect;
    color = lerp(color, _Paper, Fill(edge - 0.008));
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
            Name "Blinds"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragBlinds
            ENDHLSL
        }

        Pass
        {
            Name "WarholGrid"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWarholGrid
            ENDHLSL
        }

        Pass
        {
            Name "Triptych"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTriptych
            ENDHLSL
        }
    }
}
