using UnityEngine;
using UnityEngine.Experimental.Rendering;

namespace Exmod {

// Turns a video frame and its matte into the textures that the effects draw from.
public sealed class SubjectFrame : MonoBehaviour
{
    // The radii of the tone filters are in pixels at this height.
    const int ToneHeight = 1080;
    const float BilateralRadius = 6;
    const int BilateralIterations = 2;

    // The history weight stays under 0.5, so the 50% contour always follows the
    // current matte. It only damps the noise around the threshold.
    const float MatteHistoryWeight = 0.35f;

    static class Passes
    {
        public const int Normalize = 0;
        public const int Stabilize = 1;
        public const int Blur = 2;
        public const int Coverage = 3;
        public const int Luma = 4;
        public const int Bilateral = 5;
        public const int Statistics = 6;
        public const int Tone = 7;
    }

    static readonly int SourceSizeID = Shader.PropertyToID("_SourceSize");
    static readonly int TargetAspectID = Shader.PropertyToID("_TargetAspect");
    static readonly int HistoryTexID = Shader.PropertyToID("_HistoryTex");
    static readonly int HistoryWeightID = Shader.PropertyToID("_HistoryWeight");
    static readonly int DirectionID = Shader.PropertyToID("_Direction");
    static readonly int SigmaID = Shader.PropertyToID("_Sigma");
    static readonly int MaskTexID = Shader.PropertyToID("_MaskTex");
    static readonly int LumaTexID = Shader.PropertyToID("_LumaTex");
    static readonly int StatisticsTexID = Shader.PropertyToID("_StatisticsTex");

    [SerializeField, HideInInspector] Shader _shader = null;

    Material _material;
    RenderTexture _color;
    RenderTexture _matte;
    RenderTexture _mask;
    RenderTexture _tone;
    RenderTexture _statistics;
    bool _hasHistory;

    // R: Signed distance from the silhouette, negative inside, in frame heights
    internal RenderTexture Mask => _mask;

    // R: Flattened luminance normalized for the subject, G: Ink line response
    internal RenderTexture Tone => _tone;

    internal bool IsValid { get; private set; }

    internal void Initialize() => _material = new Material(_shader);

    internal void Release()
    {
        ReleaseTextures();
        Destroy(_material);
        _material = null;
    }

    // Stops the matte from blending into the one of an unrelated frame.
    internal void ResetHistory() => _hasHistory = false;

    internal void Process(Texture source, Texture matte, DistanceField distanceField)
    {
        EnsureTextures(matte.width, matte.height);

        _material.SetVector(SourceSizeID, new Vector2(source.width, source.height));
        _material.SetFloat(TargetAspectID, (float)matte.width / matte.height);
        Graphics.Blit(source, _color, _material, Passes.Normalize);

        UpdateMask(matte, distanceField);
        UpdateTone();

        IsValid = true;
    }

    void UpdateMask(Texture matte, DistanceField distanceField)
    {
        var (width, height) = (matte.width, matte.height);

        var stable = GetTemporary(width, height, GraphicsFormat.R16_UNorm);
        _material.SetTexture(HistoryTexID, _matte);
        _material.SetFloat(HistoryWeightID, _hasHistory ? MatteHistoryWeight : 0);
        Graphics.Blit(matte, stable, _material, Passes.Stabilize);
        Graphics.CopyTexture(stable, _matte);
        _hasHistory = true;

        // The narrow blur (R) smooths the contour and the wide one (G) tells solid
        // regions from specks and pinholes.
        var blur = Blur(stable, 2, 5);
        var coverage = GetTemporary(width, height, GraphicsFormat.R16_UNorm);
        Graphics.Blit(blur, coverage, _material, Passes.Coverage);
        distanceField.Build(coverage, _mask);

        RenderTexture.ReleaseTemporary(stable);
        RenderTexture.ReleaseTemporary(blur);
        RenderTexture.ReleaseTemporary(coverage);
    }

    void UpdateTone()
    {
        var (width, height) = (_tone.width, _tone.height);

        var luma = GetTemporary(width, height, GraphicsFormat.R16_UNorm);
        var temp = GetTemporary(width, height, GraphicsFormat.R16_UNorm);
        Graphics.Blit(_color, luma, _material, Passes.Luma);

        // The bilateral filter only reads X, but setting a float would clash with the
        // vector that the Gaussian filter puts in the same property.
        _material.SetVector(SigmaID, Vector2.one * BilateralRadius);
        for (var i = 0; i < BilateralIterations; i++)
        {
            _material.SetVector(DirectionID, new Vector2(1, 0));
            Graphics.Blit(luma, temp, _material, Passes.Bilateral);
            _material.SetVector(DirectionID, new Vector2(0, 1));
            Graphics.Blit(temp, luma, _material, Passes.Bilateral);
        }

        // The mip chain averages the statistics of the subject down to one pixel.
        _material.SetTexture(MaskTexID, _mask);
        Graphics.Blit(luma, _statistics, _material, Passes.Statistics);

        var edge = Blur(luma, 1.5f, 3.2f);
        _material.SetTexture(LumaTexID, luma);
        _material.SetTexture(StatisticsTexID, _statistics);
        Graphics.Blit(edge, _tone, _material, Passes.Tone);

        RenderTexture.ReleaseTemporary(luma);
        RenderTexture.ReleaseTemporary(temp);
        RenderTexture.ReleaseTemporary(edge);
    }

    // Applies two Gaussian filters at once and returns them in R and G.
    RenderTexture Blur(RenderTexture source, float narrow, float wide)
    {
        var (width, height) = (source.width, source.height);
        var temp = GetTemporary(width, height, GraphicsFormat.R16G16_UNorm);
        var output = GetTemporary(width, height, GraphicsFormat.R16G16_UNorm);
        _material.SetVector(SigmaID, new Vector2(narrow, wide));
        _material.SetVector(DirectionID, new Vector3(1, 0, 0));
        Graphics.Blit(source, temp, _material, Passes.Blur);
        _material.SetVector(DirectionID, new Vector3(0, 1, 1));
        Graphics.Blit(temp, output, _material, Passes.Blur);
        RenderTexture.ReleaseTemporary(temp);
        return output;
    }

    // Texture management

    void EnsureTextures(int width, int height)
    {
        if (_mask != null && _mask.width == width && _mask.height == height) return;

        ReleaseTextures();

        var toneWidth = ToneHeight * width / height;
        _color = CreateTexture(
            "Subject Color", toneWidth, ToneHeight, GraphicsFormat.R8G8B8A8_SRGB
        );
        _matte = CreateTexture("Subject Matte", width, height, GraphicsFormat.R16_UNorm);
        _mask = CreateTexture("Subject Mask", width, height, GraphicsFormat.R16_SFloat);
        _tone = CreateTexture(
            "Subject Tone", toneWidth, ToneHeight, GraphicsFormat.R16G16_UNorm
        );
        _statistics = CreateTexture(
            "Subject Statistics", 256, 128, GraphicsFormat.R16G16B16A16_SFloat, true
        );
    }

    void ReleaseTextures()
    {
        (IsValid, _hasHistory) = (false, false);
        ReleaseTexture(ref _color);
        ReleaseTexture(ref _matte);
        ReleaseTexture(ref _mask);
        ReleaseTexture(ref _tone);
        ReleaseTexture(ref _statistics);
    }

    static RenderTexture CreateTexture(
        string name, int width, int height, GraphicsFormat format, bool mipmap = false
    )
    {
        var texture = new RenderTexture(width, height, 0, format)
        {
            name = name,
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp,
            useMipMap = mipmap,
            autoGenerateMips = mipmap
        };
        texture.Create();
        return texture;
    }

    static void ReleaseTexture(ref RenderTexture texture)
    {
        if (texture == null) return;
        texture.Release();
        Destroy(texture);
        texture = null;
    }

    static RenderTexture GetTemporary(int width, int height, GraphicsFormat format)
    {
        var texture = RenderTexture.GetTemporary(width, height, 0, format);
        texture.filterMode = FilterMode.Bilinear;
        texture.wrapMode = TextureWrapMode.Clamp;
        return texture;
    }
}

} // namespace Exmod
