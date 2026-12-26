Shader "Hidden/RVM/Effects/FrameProcessing"
{
    Properties
    {
        _MainTex("Source", 2D) = "black" {}
    }

HLSLINCLUDE

#include "UnityCG.cginc"

sampler2D _MainTex;
float4 _MainTex_TexelSize;
sampler2D _HistoryTex;
sampler2D _CoverageTex;
sampler2D _ToneTex;
float _HistoryWeight;
float2 _BlurStep;
float _Step;

// Seed texture value for texels with no known outline point
static const float2 NoSeed = -10000;

// Distance, in frame heights, of texels with no outline anywhere
static const float Unreachable = 10;

void VertBlit(float4 position : POSITION,
              float2 texCoord : TEXCOORD0,
              out float4 outPosition : SV_Position,
              out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
}

// The hard threshold downstream turns small alpha noise into crawling edges, so
// steady areas average over a few frames, while areas that change a lot follow
// the new frame at once to avoid ghosting.
float4 FragCoverage(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    // Bilinear sampling at the half resolution averages 2 x 2 matte texels.
    float current = tex2D(_MainTex, texCoord).a;
    float previous = tex2D(_HistoryTex, texCoord).r;
    float follow = lerp(0.4, 1, saturate(abs(current - previous) * 4));
    return lerp(current, previous, (1 - follow) * _HistoryWeight);
}

// One direction of a Gaussian blur with a sigma of 1.5 texels. The outline is
// drawn where the blurred coverage crosses 0.5, which removes stair steps and
// specks from it.
float4 FragBlur(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    static const float Weights[5] = { 0.2675, 0.2147, 0.1096, 0.0356, 0.0074 };
    float sum = tex2D(_MainTex, texCoord).r * Weights[0];
    for (int i = 1; i < 5; i++)
    {
        sum += tex2D(_MainTex, texCoord + _BlurStep * i).r * Weights[i];
        sum += tex2D(_MainTex, texCoord - _BlurStep * i).r * Weights[i];
    }
    return sum / (Weights[0] + 2 * (Weights[1] + Weights[2] + Weights[3] + Weights[4]));
}

// Jump flooding seeds: where the coverage crosses 0.5 toward any of the four
// neighbors, in texels. Sub-texel positions keep the field smooth.
float4 FragSeed(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    static const float2 Directions[4] =
        { float2(1, 0), float2(-1, 0), float2(0, 1), float2(0, -1) };

    float2 texel = texCoord * _MainTex_TexelSize.zw;
    float a = tex2D(_MainTex, texCoord).r - 0.5;
    float2 seed = NoSeed;
    float nearest = 2;
    for (int i = 0; i < 4; i++)
    {
        float2 uv = texCoord + Directions[i] * _MainTex_TexelSize.xy;
        float b = tex2Dlod(_MainTex, float4(uv, 0, 0)).r - 0.5;
        if (a * b > 0 || a == b) continue;
        float t = a / (a - b);
        if (t >= nearest) continue;
        nearest = t;
        seed = texel + Directions[i] * t;
    }
    return float4(seed, 0, 1);
}

float4 FragFlood(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 texel = texCoord * _MainTex_TexelSize.zw;
    float2 seed = NoSeed;
    float nearest = 1e20;
    for (int y = -1; y <= 1; y++)
    {
        for (int x = -1; x <= 1; x++)
        {
            float2 uv = texCoord + float2(x, y) * _Step * _MainTex_TexelSize.xy;
            float2 candidate = tex2Dlod(_MainTex, float4(uv, 0, 0)).xy;
            if (candidate.x < NoSeed.x * 0.5) continue;
            float2 offset = candidate - texel;
            float squared = dot(offset, offset);
            if (squared >= nearest) continue;
            nearest = squared;
            seed = candidate;
        }
    }
    return float4(seed, 0, 1);
}

// Signed distance to the outline in frame heights, negative inside. Near the
// outline the coverage gradient gives a more precise distance than the seeds,
// which lie on the texel grid.
float4 FragResolve(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 step = _MainTex_TexelSize.xy;
    float a = tex2D(_CoverageTex, texCoord).r;
    float2 gradient = float2(
        tex2D(_CoverageTex, texCoord + float2(step.x, 0)).r -
        tex2D(_CoverageTex, texCoord - float2(step.x, 0)).r,
        tex2D(_CoverageTex, texCoord + float2(0, step.y)).r -
        tex2D(_CoverageTex, texCoord - float2(0, step.y)).r) * 0.5;
    float estimate = (0.5 - a) / max(length(gradient), 1e-4);

    float2 seed = tex2D(_MainTex, texCoord).xy;
    float height = _MainTex_TexelSize.w;
    float reach = seed.x < NoSeed.x * 0.5 ?
                  Unreachable * height : distance(texCoord * _MainTex_TexelSize.zw, seed);
    float signedReach = abs(estimate) < 1.5 ? estimate : (a < 0.5 ? reach : -reach);
    return signedReach / height;
}

// Encoded luminance smoothed with a bilateral filter, which flattens texture and
// noise into areas of even tone while keeping their borders sharp.
float Luminance709(float3 color)
{
    float y = dot(color, float3(0.2126, 0.7152, 0.0722));
#ifndef UNITY_COLORSPACE_GAMMA
    y = LinearToGammaSpaceExact(y);
#endif
    return y;
}

float4 FragTone(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    float center = Luminance709(tex2D(_MainTex, texCoord).rgb);
    float sum = 0;
    float total = 0;
    for (int y = -3; y <= 3; y++)
    {
        for (int x = -3; x <= 3; x++)
        {
            // 3 source texels apart: 1.5 texels of the tone image
            float2 offset = float2(x, y) * 3 * _MainTex_TexelSize.xy;
            float l = Luminance709(tex2Dlod(_MainTex, float4(texCoord + offset, 0, 0)).rgb);
            float d = l - center;
            float w = exp(-(x * x + y * y) / 8.0 - d * d / 0.02);
            sum += l * w;
            total += w;
        }
    }
    return sum / total;
}

// Tone and person coverage of the samples used to find the tone levels
float4 FragStatistics(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    return float4(tex2D(_ToneTex, texCoord).r, tex2D(_MainTex, texCoord).r, 0, 1);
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
            Name "CoveragePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragCoverage
            ENDHLSL
        }

        Pass
        {
            Name "BlurPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragBlur
            ENDHLSL
        }

        Pass
        {
            Name "SeedPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragSeed
            ENDHLSL
        }

        Pass
        {
            Name "FloodPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragFlood
            ENDHLSL
        }

        Pass
        {
            Name "ResolvePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragResolve
            ENDHLSL
        }

        Pass
        {
            Name "TonePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragTone
            ENDHLSL
        }

        Pass
        {
            Name "StatisticsPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragStatistics
            ENDHLSL
        }
    }
}
