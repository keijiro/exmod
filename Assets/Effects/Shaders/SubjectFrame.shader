Shader "Hidden/Exmod/SubjectFrame"
{
    Properties
    {
        _MainTex("Source", 2D) = "black" {}
        _HistoryTex("History", 2D) = "black" {}
        _MaskTex("Mask", 2D) = "black" {}
        _LumaTex("Luma", 2D) = "black" {}
        _StatisticsTex("Statistics", 2D) = "black" {}
    }

HLSLINCLUDE

#pragma editor_sync_compilation

#include "UnityCG.cginc"

sampler2D _MainTex;
float4 _MainTex_TexelSize;
sampler2D _HistoryTex;
sampler2D _MaskTex;
sampler2D _LumaTex;
sampler2D _StatisticsTex;

float2 _SourceSize;
float _TargetAspect;
float _HistoryWeight;
float3 _Direction; // xy: filter axis, z: 1 when the source holds both filters
float2 _Sigma;

void VertBlit(float4 position : POSITION,
              float2 texCoord : TEXCOORD0,
              out float4 outPosition : SV_Position,
              out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
}

// Center crop. It has to match the crop that the matte generator applies.
float4 FragNormalize(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float aspect = _SourceSize.x / _SourceSize.y;
    float2 scale = aspect > _TargetAspect ?
                   float2(_TargetAspect / aspect, 1) : float2(1, aspect / _TargetAspect);
    return float4(tex2D(_MainTex, (texCoord - 0.5) * scale + 0.5).rgb, 1);
}

float4 FragStabilize(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float current = tex2D(_MainTex, texCoord).a;
    return lerp(current, tex2D(_HistoryTex, texCoord).r, _HistoryWeight);
}

float4 FragBlur(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    // 2.4 sigma of the widest filter that SubjectFrame.cs asks for
    const int radius = 12;
    float2 sum = 0;
    float2 total = 0;
    for (int i = -radius; i <= radius; i++)
    {
        float2 uv = texCoord + _Direction.xy * i * _MainTex_TexelSize.xy;
        float2 s = tex2Dlod(_MainTex, float4(uv, 0, 0)).rg;
        if (_Direction.z < 0.5) s = s.rr;
        float2 w = exp(-0.5 * i * i / (_Sigma * _Sigma));
        sum += s * w;
        total += w;
    }
    return float4(sum / total, 0, 0);
}

float4 FragCoverage(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    // The wide blur suppresses specks and pinholes, and the bias keeps thin limbs and
    // motion-blurred parts, whose alpha is low. With 30% of the wide blur and no bias,
    // hands and feet came off at the wrists and ankles.
    float2 blur = tex2D(_MainTex, texCoord).rg;
    return saturate(lerp(blur.r, blur.g, 0.2) + 0.08);
}

float4 FragLuma(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    float3 rgb = tex2D(_MainTex, texCoord).rgb;
    return LinearToGammaSpaceExact(dot(rgb, float3(0.2126, 0.7152, 0.0722)));
}

// Flattens shading while it keeps edges, so posterized shapes come out large and
// clean instead of following the video noise.
float4 FragBilateral(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    const int radius = 10;
    float center = tex2D(_MainTex, texCoord).r;
    float sum = 0;
    float total = 0;
    for (int i = -radius; i <= radius; i++)
    {
        float2 uv = texCoord + _Direction.xy * i * _MainTex_TexelSize.xy;
        float s = tex2Dlod(_MainTex, float4(uv, 0, 0)).r;
        float range = (s - center) / 0.12;
        float w = exp(-0.5 * (i * i / (_Sigma.x * _Sigma.x) + range * range));
        sum += s * w;
        total += w;
    }
    return sum / total;
}

// Sums for the mean and the variance, with the pixel count in B
float4 FragStatistics(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float luma = tex2D(_MainTex, texCoord).r;
    float inside = tex2D(_MaskTex, texCoord).r < 0;
    return float4(luma, luma * luma, 1, 0) * inside;
}

float4 FragTone(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    // Automatic levels, so that the subject posterizes alike in any exposure. A LOD past
    // the end reads the last mip level. A subject too small to measure is taken as
    // mid-gray, and the lower limit of the deviation keeps a flat one from getting noisy.
    float3 stats = tex2Dlod(_StatisticsTex, float4(0.5, 0.5, 0, 16)).rgb;
    stats = stats.b > 0.002 ? stats / stats.b : float3(0.5, 0.29, 1);
    float deviation = max(sqrt(max(stats.g - stats.r * stats.r, 0)), 0.08);
    float tone = (tex2D(_LumaTex, texCoord).r - stats.r) / (deviation * 3.4) + 0.5;

    // The difference of Gaussians is positive on the dark side of an edge.
    float2 blur = tex2D(_MainTex, texCoord).rg;
    float ink = (blur.g - blur.r) / deviation * 2.5;

    return float4(saturate(tone), saturate(ink), 0, 0);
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
            Name "NormalizePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragNormalize
            ENDHLSL
        }

        Pass
        {
            Name "StabilizePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragStabilize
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
            Name "CoveragePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragCoverage
            ENDHLSL
        }

        Pass
        {
            Name "LumaPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragLuma
            ENDHLSL
        }

        Pass
        {
            Name "BilateralPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragBilateral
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

        Pass
        {
            Name "TonePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragTone
            ENDHLSL
        }
    }
}
