Shader "Hidden/RVM/Effects/Type"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Text.hlsl"

// Rows of a word slide past in both directions behind a two-tone portrait.
float4 FragWordWall(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float rowHeight = 0.2;
    float row = floor((p.y + 0.5) / rowHeight);
    float y = p.y + 0.5 - (row + 0.5) * rowHeight;
    bool odd = frac(row * 0.5) > 0.25;

    float travel = _Clock * 0.22 + (1 - _Env) * 0.6 + row * 0.37 + _Seed.x * 3;
    float x = p.x + (odd ? travel : -travel);
    // The letters grow tall out of a flat line.
    float squash = max(1 - _Env, 0.03);
    float word = SdWordRow(float2(x, y / squash), rowHeight * 0.74, 0.45) * squash;

    float3 color = lerp(odd ? _ColorA : _ColorB, odd ? _ColorB : _ColorA, Fill(word));
    float d = PersonDistance(p);
    color = lerp(color, _ColorC, Fill(d - 0.022));
    color = lerp(color, lerp(_Ink, _Paper, Above(Tone(p), 0.45)), Fill(d));
    return float4(color, 1);
}

// The figure is typeset: rows of words run through its silhouette.
float4 FragTextFill(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float rowHeight = 0.052;
    float row = floor(p.y / rowHeight);
    float y = p.y - (row + 0.5) * rowHeight;
    bool odd = frac(row * 0.5) > 0.25;

    float push = (1 - _Env) * (0.4 + 0.5 * Hash11(row + _Seed.x * 50));
    float travel = _Clock * 0.15 + push;
    float word = SdWordRow(float2(p.x + (odd ? travel : -travel), y), rowHeight * 0.8, 0.35);

    float d = PersonDistance(p) - 0.07 * _Env; // swells on the beat
    float bright = Above(Tone(p), 0.5);
    float3 figure = lerp(_Dark, _Paper, bright);
    figure = lerp(figure, lerp(_Light, _Ink, bright), Fill(word));

    float3 color = _ColorA;
    color = lerp(color, _Ink, Fill(d - 0.016));
    color = lerp(color, figure, Fill(d));
    return float4(color, 1);
}

// A huge word zooms into place behind a halftone figure, with outlined echoes
// bobbing above and below it.
float4 FragBigWord(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 grid = (p + float2(_Clock * 0.03, 0)) / 0.045;
    float speck = Fill((length(frac(grid) - 0.5) - 0.13) * 0.045);
    float3 color = lerp(_ColorC, _Ink, 0.4 * speck);

    float height = min(0.42, 1.65 / _WordWidth);
    float scale = 1 + 2.2 * _Env;
    float2 q = Rotate(p, 0.3 * _Env * (_Seed.x < 0.5 ? 1 : -1)) / scale;

    float spread = height * (1.15 + 0.6 * _Env) + 0.012 * sin(_Clock * 3);
    for (int k = 2; k > 0; k--)
    {
        float above = SdCenteredWord(q - float2(0, spread * k), height) * scale;
        float below = SdCenteredWord(q + float2(0, spread * k), height) * scale;
        color = lerp(color, _ColorA, Stroke(min(above, below), 0.009));
    }
    float word = SdCenteredWord(q, height) * scale;
    float3 gradient = lerp(_ColorA, _ColorB, saturate(q.y / height + 0.5));
    color = lerp(color, _Ink, Fill(word - 0.012));
    color = lerp(color, gradient, Fill(word));

    float d = PersonDistance(p);
    float cell = 0.01;
    float ink = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 spot = DotCenter(p, cell, Pi / 4, i);
        ink = max(ink, HalftoneDot(p, spot, cell, 1.05 - 1.1 * Tone(spot)));
    }
    color = lerp(color, _Ink, Fill(d - 0.016));
    color = lerp(color, lerp(_Paper, _Ink, ink), Fill(d));
    return float4(color, 1);
}

// A spinning badge: the word runs on a ring that wraps around the figure.
float4 FragBadge(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 center = clamp(_Focus.zw, float2(-0.4, -0.12), float2(0.4, 0.12));
    float2 r = p - center;
    float len = length(r);
    float rings = Fill((abs(frac(len * 8 - _Clock * 0.8) - 0.5) - 0.25) / 8);
    float3 color = lerp(_ColorA, _ColorB, rings);

    float radius = 0.3 * (1 - _Env);
    float outer = radius + 0.11;
    color = lerp(color, _Paper, Fill(len - radius));

    // The word around the ring, repeated a whole number of times
    float cap = 0.064;
    float lettering = radius + 0.055;
    float around = Tau * lettering;
    float copies = max(1, floor(around / ((_WordWidth + 0.8) * cap)));
    float period = around / copies;
    float s = (atan2(r.x, r.y) / Tau + _Clock * 0.07) * around; // clockwise
    float x = (frac(s / period) - 0.5) * period;
    float word = SdCenteredWord(float2(x, len - lettering), cap);
    float3 ring = lerp(_ColorC, _Ink, Fill(word));
    ring = lerp(ring, _Ink, Fill(min(len - radius - 0.004, outer - len - 0.004)));
    float band = Fill(max(radius - 0.004 - len, len - outer - 0.008));

    float d = PersonDistance(p);
    float3 figure = Posterize(Tone(p), _Ink, _ColorA, _Paper);
    // The ring passes behind the figure above its center and in front below,
    // where it cannot cover the face.
    bool front = r.y < 0;
    if (!front) color = lerp(color, ring, band);
    color = lerp(color, _Ink, Fill(d - 0.022));
    color = lerp(color, _Paper, Fill(d - 0.012));
    color = lerp(color, figure, Fill(d));
    if (front) color = lerp(color, ring, band);
    return float4(color, 1);
}

// Rows of little clones march past behind the figure, hopping on the beat.
float4 FragMarquee(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    const float height = 1.0 / 3;
    float row = floor((p.y + 0.5) / height);
    bool odd = frac(row * 0.5) > 0.25;
    float width = height * 0.85;
    float travel = _Clock * 0.16 + _Seed.x;
    float x = p.x + (odd ? travel : -travel);
    float column = floor(x / width);

    float2 local = float2(x - (column + 0.5) * width, p.y + 0.5 - (row + 0.5) * height);
    local.y -= 0.09 * _Env * (frac((column + row) * 0.5) < 0.25 ? 1 : 0.35);
    // The whole-person framing shrunk into a tile
    float clone = PersonDistance(local / height, _BodyCrop) * height;

    float3 color = odd ? _ColorA : _ColorB;
    color = lerp(color, odd ? _ColorB : _ColorA, Fill(clone));
    color = lerp(color, _Ink, Stroke(clone, 0.004));

    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.03));
    color = lerp(color, _Paper, Fill(d - 0.018));
    color = lerp(color, Posterize(Tone(p), _Ink, _ColorC, _Paper), Fill(d));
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
            Name "WordWall"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWordWall
            ENDHLSL
        }

        Pass
        {
            Name "TextFill"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTextFill
            ENDHLSL
        }

        Pass
        {
            Name "BigWord"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragBigWord
            ENDHLSL
        }

        Pass
        {
            Name "Badge"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragBadge
            ENDHLSL
        }

        Pass
        {
            Name "Marquee"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragMarquee
            ENDHLSL
        }
    }
}
