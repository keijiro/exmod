Shader "Hidden/RVM/Effects/Slice"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Text.hlsl"

// Strips of p along the axis, shifted alternately by the given amount
float2 Slice(float2 p, float2 axis, float width, float amount, float seed)
{
    float2 normal = float2(-axis.y, axis.x);
    float index = floor(dot(p, normal) / width);
    float direction = frac(index * 0.5) < 0.25 ? 1 : -1;
    float shift = (0.4 + 0.6 * Hash11(index + seed)) * amount;
    return p - axis * direction * shift;
}

// Sliced along different axes: the word, and the solid figure in front of it.
// The word's outline runs on over the figure, which would otherwise hide most
// of it in close framings.
float3 SliceKickColor(float2 p)
{
    float2 wordAxis = Rotate(_Axis, 0.9 + 1.3 * _Seed.z);
    float2 q = Slice(p, wordAxis, 0.07, 0.45 * _Env, _Seed.x * 40);
    q.x -= 0.03 * sin(_Clock);
    float word = SdCenteredWord(q, 0.52);
    float3 color = lerp(_ColorA, _ColorB, Fill(word));

    float d = PersonDistance(Slice(p, _Axis, 0.045, 0.6 * _Env, _Seed.y * 40));
    color = lerp(color, _Ink, Fill(d - 0.014));
    color = lerp(color, _ColorC, Fill(d));
    return lerp(color, _Paper, Stroke(word, 0.008) * Fill(d));
}

float4 FragSliceKick(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    // Supersampled, as the seams between strips cut through the shapes
    float3 color = 0;
    for (int i = 0; i < 4; i++)
        color += SliceKickColor(p + (float2((uint)i % 2, (uint)i / 2) - 0.5) * 0.5 * Pixel());
    return float4(color / 4, 1);
}

// Torn horizontal bars pull three color separations of the figure apart.
float4 FragGlitchBars(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float tick = floor(_Clock * 12);
    float jitter = Hash21(float2(floor(p.y * 22), tick)) - 0.5;
    float tear = Hash21(float2(floor(p.y * 6 + _Seed.y * 6), _Seed.x * 100)) - 0.5;
    float2 q = p + float2(tear * 0.9 * _Env + jitter * (0.006 + 0.12 * _Env), 0);

    float split = 0.014 + 0.15 * _Env;
    float a = Person(q + float2(split, 0));
    float b = Person(q);
    float c = Person(q - float2(split, 0));

    float scan = Fill((abs(frac(p.y * 30 - _Clock * 2) - 0.5) - 0.15) / 30);
    float3 color = lerp(_Ink, _Dark * 0.4, scan);
    float flash = step(0.7, Hash21(float2(floor(p.y * 9), tick))) * _Env;
    color = lerp(color, _Dark, flash);

    // Screen blend of the three separations
    float3 light = 1 - (1 - _ColorA * a) * (1 - _ColorB * b) * (1 - _ColorC * c);
    color = 1 - (1 - color) * (1 - light);

    float shade = (1 - Above(Tone(q), 0.35)) * b;
    return float4(lerp(color, _Ink, 0.8 * shade), 1);
}

static const float ShardSize = 0.22;

float2 ShardSite(float2 cell)
{
    return (cell + 0.2 + 0.6 * Hash22(cell + _Seed.xy * 37)) * ShardSize;
}

// Distance from q to the border of the Voronoi shard of a cell, negative outside
float ShardDepth(float2 q, float2 cell, float2 site)
{
    float depth = 1e3;
    for (int y = -1; y <= 1; y++)
    {
        for (int x = -1; x <= 1; x++)
        {
            if (x == 0 && y == 0) continue;
            float2 other = ShardSite(cell + float2(x, y));
            depth = min(depth, dot((site + other) * 0.5 - q, normalize(other - site)));
        }
    }
    return depth;
}

// The picture breaks into shards that fly back together over the beat.
float4 FragShatter(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 home = floor(p / ShardSize);
    float2 source = p;
    float2 found = 0;
    float depth = -1;

    // Each nearby shard covers p if p, moved back by the shard's motion, lies
    // inside the shard.
    [loop]
    for (int i = 0; i < 9 && depth < 0; i++)
    {
        float2 cell = home + float2((uint)i % 3, (uint)i / 3) - 1;
        float2 site = ShardSite(cell);
        float2 h = Hash22(cell + _Seed.zw * 19);
        float2 drift = (h - 0.5) * (0.5 * _Env) + 0.004 * sin(_Clock * 2 + h * Tau);
        float angle = (Hash21(cell + 3.7) - 0.5) * 2.4 * _Env;
        float2 q = site + Rotate(p - site - drift, -angle);
        float inside = ShardDepth(q, cell, site);
        if (inside < 0) continue;
        depth = inside;
        source = q;
        found = cell;
    }

    float d = PersonDistance(source);
    float3 ground = frac((found.x + found.y) * 0.5) < 0.25 ? _ColorA : _ColorB;
    float3 shard = lerp(ground, Posterize(Tone(source), _Ink, _ColorC, _Paper), Fill(d));
    shard = lerp(shard, _Paper, Stroke(d, 0.006));
    // Cracks along the borders
    float3 color = lerp(_Ink, shard, Fill(0.004 - depth));
    return float4(color, 1);
}

// The silhouette ripples like liquid over wavy stripes, then calms down.
float4 FragWaveLiquid(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float wave = sin(p.x * 7 + _Clock * 2 + _Seed.x * Tau) * (0.025 + 0.14 * _Env);
    float stripe = (abs(frac((p.y + wave) * 8 - _Clock * 0.6) - 0.5) - 0.25) / 8;
    float3 color = lerp(_ColorA, _ColorB, Fill(stripe));

    float amount = 0.005 + 0.09 * _Env;
    float2 q = p + amount * float2(sin(p.y * 23 + _Clock * 5), sin(p.x * 19 + _Clock * 4));
    float d = PersonDistance(q);
    color = lerp(color, _Paper, Fill(d - 0.038));
    color = lerp(color, _Ink, Fill(d - 0.022));
    float tone = Tone(q);
    float3 fill = lerp(_ColorC, _ColorA, saturate(q.y * 1.4 + 0.5));
    fill = lerp(_Ink, fill, Above(tone, 0.3));
    fill = lerp(fill, _Paper, Above(tone, 0.75));
    color = lerp(color, fill, Fill(d));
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
            Name "SliceKick"
            Tags { "Word" = "KICK" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSliceKick
            ENDHLSL
        }

        Pass
        {
            Name "GlitchBars"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragGlitchBars
            ENDHLSL
        }

        Pass
        {
            Name "Shatter"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragShatter
            ENDHLSL
        }

        Pass
        {
            Name "WaveLiquid"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWaveLiquid
            ENDHLSL
        }
    }
}
