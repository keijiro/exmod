using System;
using UnityEngine;
using UnityEngine.Experimental.Rendering;

namespace Exmod {

// Converts a coverage image into a signed distance field with jump flooding.
// Distances are negative inside and use the image height as the unit.
sealed class DistanceField : IDisposable
{
    const int SeedPass = 0;
    const int FloodPass = 1;
    const int ResolvePass = 2;

    static readonly int StepID = Shader.PropertyToID("_Step");
    static readonly int CoverageTexID = Shader.PropertyToID("_CoverageTex");

    Material _material;

    public DistanceField(Shader shader) => _material = new Material(shader);

    public void Dispose()
    {
        UnityEngine.Object.Destroy(_material);
        _material = null;
    }

    public void Build(Texture coverage, RenderTexture target)
    {
        var (width, height) = (coverage.width, coverage.height);
        var front = GetSeedBuffer(width, height);
        var back = GetSeedBuffer(width, height);

        Graphics.Blit(coverage, front, _material, SeedPass);

        var step = Mathf.NextPowerOfTwo(Mathf.Max(width, height)) / 2;
        for (; step > 0; step /= 2) Flood(ref front, ref back, step);

        // Another pass at the finest step removes most of the wrong matches that
        // plain jump flooding leaves behind.
        Flood(ref front, ref back, 1);

        _material.SetTexture(CoverageTexID, coverage);
        Graphics.Blit(front, target, _material, ResolvePass);

        RenderTexture.ReleaseTemporary(front);
        RenderTexture.ReleaseTemporary(back);
    }

    void Flood(ref RenderTexture front, ref RenderTexture back, int step)
    {
        _material.SetFloat(StepID, step);
        Graphics.Blit(front, back, _material, FloodPass);
        (front, back) = (back, front);
    }

    // Seed positions carry a fraction of a pixel, which half floats can't hold.
    static RenderTexture GetSeedBuffer(int width, int height)
    {
        var buffer = RenderTexture.GetTemporary(
            width, height, 0, GraphicsFormat.R32G32_SFloat
        );
        buffer.filterMode = FilterMode.Point;
        buffer.wrapMode = TextureWrapMode.Clamp;
        return buffer;
    }
}

} // namespace Exmod
