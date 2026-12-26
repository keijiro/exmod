using System;
using UnityEngine;
using UnityEngine.Experimental.Rendering;
using UnityEngine.Rendering;

namespace Rvm.Demo {

// Turns a source frame and its matte into the textures that the effects draw
// from: the frame color, a smoothed tone image and a signed distance field of
// the person. They change only when a new matte arrives, while the effects
// redraw from them on every display frame.
public sealed class FrameProcessor : MonoBehaviour
{
    const int ColorWidth = 1280;
    const int ColorHeight = 720;

    // The field and tone images run at half the matte resolution. The matte comes
    // from a 480 x 270 model, so finer texels add nothing, and the cost of the
    // flood fill grows with the pixel count.
    const int FieldWidth = 640;
    const int FieldHeight = 360;

    // Enough samples for stable percentiles of the person's tones.
    const int StatisticsWidth = 64;
    const int StatisticsHeight = 36;

    // A person in flat lighting has a narrow tonal range; stretching it fully
    // would turn sensor noise into posterized blotches.
    const float MinToneRange = 0.35f;

    // Fraction of the way the tone levels move toward a new measurement, per
    // presented frame.
    const float LevelFollow = 0.2f;

    enum Pass { Coverage, Blur, Seed, Flood, Resolve, Tone, Statistics }

    [SerializeField, HideInInspector] Shader _preprocessShader = null;
    [SerializeField, HideInInspector] Shader _processingShader = null;

    Material _preprocessMaterial;
    Material _processingMaterial;
    RenderTexture _flippedColor;
    RenderTexture _color;
    RenderTexture _history;
    RenderTexture _scratch;
    RenderTexture _coverage;
    RenderTexture _seeds;
    RenderTexture _flood;
    RenderTexture _field;
    RenderTexture _tone;
    RenderTexture _statistics;
    Vector2 _levels;
    bool _hasHistory;
    bool _readbackPending;

    internal Texture ColorTexture => _color;
    internal Texture FieldTexture => _field;
    internal Texture ToneTexture => _tone;
    // Black and white points of the person's tones.
    internal Vector2 Levels => _levels;
    // Advances with every processed frame.
    internal int Version { get; private set; }

    internal void Initialize()
    {
        _preprocessMaterial = new Material(_preprocessShader);
        _processingMaterial = new Material(_processingShader);

        const GraphicsFormat color = GraphicsFormat.R8G8B8A8_SRGB;
        const GraphicsFormat scalar = GraphicsFormat.R16_SFloat;
        const GraphicsFormat point = GraphicsFormat.R32G32_SFloat;
        _flippedColor = CreateTexture(ColorWidth, ColorHeight, color, "Flipped Color");
        _color = CreateTexture(ColorWidth, ColorHeight, color, "Frame Color");
        _history = CreateTexture(FieldWidth, FieldHeight, scalar, "Coverage History");
        _scratch = CreateTexture(FieldWidth, FieldHeight, scalar, "Coverage Scratch");
        _coverage = CreateTexture(FieldWidth, FieldHeight, scalar, "Coverage");
        _seeds = CreateTexture(FieldWidth, FieldHeight, point, "Seeds", FilterMode.Point);
        _flood = CreateTexture(FieldWidth, FieldHeight, point, "Flood", FilterMode.Point);
        _field = CreateTexture(FieldWidth, FieldHeight, scalar, "Distance Field");
        _tone = CreateTexture(FieldWidth, FieldHeight, scalar, "Tone");
        _statistics = CreateTexture(
            StatisticsWidth,
            StatisticsHeight,
            GraphicsFormat.R8G8B8A8_UNorm,
            "Tone Statistics"
        );

        // Effects draw before the first frame arrives: a black frame, and no
        // person anywhere, which the flood fill makes of an empty coverage.
        Clear(_color);
        Clear(_tone);
        Clear(_coverage);
        BuildField();

        _levels = new Vector2(0, 1);
        _hasHistory = false;
        _readbackPending = false;
    }

    // Processes a source frame with the matte inferred from that same frame.
    internal void Process(Texture source, Texture matte)
    {
        // Same center crop as the matte's input. The package's preprocess pass
        // yields its model-space image, which is upside down relative to the
        // matte.
        _preprocessMaterial.SetVector(
            "_SourceSize",
            new Vector4(source.width, source.height, 0, 0)
        );
        _preprocessMaterial.SetFloat("_TargetAspect", (float)ColorWidth / ColorHeight);
        Graphics.Blit(source, _flippedColor, _preprocessMaterial, 0);
        Graphics.Blit(_flippedColor, _color, new Vector2(1, -1), new Vector2(0, 1));

        BuildCoverage(matte);
        BuildField();
        Graphics.Blit(_color, _tone, _processingMaterial, (int)Pass.Tone);
        RequestStatistics();
        Version++;
    }

    // Keeps temporal filtering from blending frames across a cut.
    internal void ResetHistory() => _hasHistory = false;

    internal void Release()
    {
        if (_readbackPending) AsyncGPUReadback.WaitAllRequests();
        ReleaseTexture(ref _flippedColor);
        ReleaseTexture(ref _color);
        ReleaseTexture(ref _history);
        ReleaseTexture(ref _scratch);
        ReleaseTexture(ref _coverage);
        ReleaseTexture(ref _seeds);
        ReleaseTexture(ref _flood);
        ReleaseTexture(ref _field);
        ReleaseTexture(ref _tone);
        ReleaseTexture(ref _statistics);
        Destroy(_preprocessMaterial);
        Destroy(_processingMaterial);
        _preprocessMaterial = null;
        _processingMaterial = null;
    }

    void BuildCoverage(Texture matte)
    {
        _processingMaterial.SetTexture("_HistoryTex", _history);
        _processingMaterial.SetFloat("_HistoryWeight", _hasHistory ? 1 : 0);
        Graphics.Blit(matte, _scratch, _processingMaterial, (int)Pass.Coverage);
        (_history, _scratch) = (_scratch, _history);
        _hasHistory = true;

        // Separable Gaussian blur
        _processingMaterial.SetVector("_BlurStep", new Vector4(1f / FieldWidth, 0));
        Graphics.Blit(_history, _scratch, _processingMaterial, (int)Pass.Blur);
        _processingMaterial.SetVector("_BlurStep", new Vector4(0, 1f / FieldHeight));
        Graphics.Blit(_scratch, _coverage, _processingMaterial, (int)Pass.Blur);
    }

    // Jump flooding: each pass lets every texel adopt the nearest outline point
    // known by its neighbors at a halving distance.
    void BuildField()
    {
        Graphics.Blit(_coverage, _seeds, _processingMaterial, (int)Pass.Seed);
        for (var step = FieldWidth / 2; step > 0; step /= 2)
        {
            _processingMaterial.SetFloat("_Step", step);
            Graphics.Blit(_seeds, _flood, _processingMaterial, (int)Pass.Flood);
            (_seeds, _flood) = (_flood, _seeds);
        }
        _processingMaterial.SetTexture("_CoverageTex", _coverage);
        Graphics.Blit(_seeds, _field, _processingMaterial, (int)Pass.Resolve);
    }

    // The effects stretch the person's tones over the full range, so that they
    // read the same in dim and in bright footage.
    void RequestStatistics()
    {
        if (_readbackPending) return;
        _processingMaterial.SetTexture("_ToneTex", _tone);
        Graphics.Blit(_coverage, _statistics, _processingMaterial, (int)Pass.Statistics);
        _readbackPending = true;
        AsyncGPUReadback.Request(_statistics, 0, TextureFormat.RGBA32, OnStatistics);
    }

    void OnStatistics(AsyncGPUReadbackRequest request)
    {
        _readbackPending = false;
        if (request.hasError) return;

        Span<int> histogram = stackalloc int[256];
        var count = 0;
        foreach (var sample in request.GetData<Color32>())
        {
            if (sample.g < 128) continue;
            histogram[sample.r]++;
            count++;
        }

        var target = new Vector2(0, 1);
        if (count > StatisticsWidth * StatisticsHeight / 100)
        {
            var black = Percentile(histogram, count, 0.05f);
            var white = Percentile(histogram, count, 0.95f);
            var center = (black + white) / 2;
            var half = Mathf.Max(white - black, MinToneRange) / 2;
            target = new Vector2(center - half, center + half);
        }
        _levels = Vector2.Lerp(_levels, target, LevelFollow);
    }

    static float Percentile(ReadOnlySpan<int> histogram, int count, float fraction)
    {
        var remaining = count * fraction;
        for (var i = 0; i < histogram.Length; i++)
        {
            remaining -= histogram[i];
            if (remaining <= 0) return i / 255f;
        }
        return 1;
    }

    static RenderTexture CreateTexture(
        int width,
        int height,
        GraphicsFormat format,
        string name,
        FilterMode filterMode = FilterMode.Bilinear
    )
    {
        var texture = new RenderTexture(width, height, 0, format)
        {
            name = name,
            filterMode = filterMode,
            wrapMode = TextureWrapMode.Clamp
        };
        texture.Create();
        return texture;
    }

    static void Clear(RenderTexture texture)
    {
        var previous = RenderTexture.active;
        RenderTexture.active = texture;
        GL.Clear(false, true, Color.clear);
        RenderTexture.active = previous;
    }

    static void ReleaseTexture(ref RenderTexture texture)
    {
        if (texture == null) return;
        if (RenderTexture.active == texture) RenderTexture.active = null;
        texture.Release();
        Destroy(texture);
        texture = null;
    }
}

} // namespace Rvm.Demo
