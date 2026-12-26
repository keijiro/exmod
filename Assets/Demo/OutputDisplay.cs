using System;
using MoveNet.CoreML;
using UnityEngine;
using UnityEngine.Rendering;

namespace Rvm.Demo {

public sealed class OutputDisplay : MonoBehaviour
{
    internal const int MinBpm = 40, MaxBpm = 240;

    [field:SerializeField, Range(MinBpm, MaxBpm)]
    public int BPM { get; set; } = 120;

    [field:SerializeField, Range(0, 1)]
    public float DrumVolume { get; set; } = 0.6f;

    [field:SerializeField, Range(0, 1)]
    public float OffbeatChance { get; set; } = 0.35f;

    [field:SerializeField, Range(0, 1)]
    public float PaletteChance { get; set; } = 0.32f;

    [SerializeField, HideInInspector] Shader _compositeShader = null;
    [SerializeField, HideInInspector] Shader _contourShader = null;

    Material _material;
    ContourField _contours;
    bool[] _needsContours;
    readonly PictureHistory _history = new();
    bool _newPicture;
    RenderTexture _picture;
    RenderTexture _compositeTexture;
    PortraitFraming _framing;
    BeatSequence _sequence;
    DrumMachine _drums;

    internal int SelectedEffect { get; set; } = -1;
    internal int EffectCount => _material.passCount;
    internal string EffectName(int index) => _material.GetPassName(index);

    internal Texture CompositeTexture => _sequence.Pass < 0 ? null : _compositeTexture;

    internal void Initialize()
    {
        _material = new Material(_compositeShader);
        _sequence = new BeatSequence(_material.passCount);
        _contours = new ContourField(_contourShader);
        _needsContours = new bool[_material.passCount];
        var tag = new ShaderTagId("Contours");
        for (var i = 0; i < _needsContours.Length; i++)
            _needsContours[i] = _compositeShader.FindPassTagValue(i, tag).name == "On";
    }

    internal void Observe(ReadOnlySpan<Keypoint> pose, Vector2 scale) =>
        _framing.Observe(pose, scale, Time.unscaledTimeAsDouble);

    internal void Present(RenderTexture picture)
    {
        _drums ??= new DrumMachine(gameObject);
        _picture = picture;
        _contours.Invalidate();
        _newPicture = true;
        if (_compositeTexture != null && _compositeTexture.width == picture.width &&
            _compositeTexture.height == picture.height) return;

        ReleaseTexture();
        _compositeTexture = new RenderTexture(
            picture.width, picture.height, 0,
            RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB
        )
        {
            name = "Exmod",
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
        };
        _compositeTexture.Create();
    }

    // Repaint between inferences so the motion clock runs at display rate.
    internal void Render()
    {
        // Start on the first picture and keep scheduling through source
        // changes and decoder seeks, even while the screen is blank.
        if (_drums == null) return;
        var bpm = Mathf.Clamp(BPM, MinBpm, MaxBpm);
        var (time, position, offbeat) = _drums.Advance(bpm, OffbeatChance, DrumVolume);
        if (_picture == null || time < 0) return;
        if (_newPicture)
        {
            _history.Record(_picture, _material, position);
            _newPicture = false;
        }
        var now = Time.unscaledTimeAsDouble;
        _sequence.Advance(position, offbeat, PaletteChance);
        var (ink, accent, paper) = _sequence.Colors;
        _material.SetColor("_Ink", ink);
        _material.SetColor("_Accent", accent);
        _material.SetColor("_Paper", paper);
        _material.SetVector("_Crop", _framing.Crop(_sequence, now));
        _material.SetVector("_Focus", _framing.Focus(now));
        _material.SetVector("_Hands", _framing.Hands(now));
        _material.SetVector("_Variation", _sequence.Variation);
        _material.SetFloat("_Decay", _sequence.Decay);
        _material.SetFloat("_Clock", (float)time);
        var pass = SelectedEffect < 0 ? _sequence.Pass : SelectedEffect;
        if (_needsContours[pass])
            _material.SetTexture("_Distance", _contours.Get(_picture));
        Graphics.Blit(_picture, _compositeTexture, _material, pass);
    }

    internal void Clear(bool loop)
    {
        // Preserve the last picture across the decoder seek. A black
        // frame at the loop point reads as an extra, off-tempo cut.
        _history.Clear();
        if (loop) return;
        _picture = null;
        _framing = new PortraitFraming();
        if (_compositeTexture == null) return;
        var previous = RenderTexture.active;
        RenderTexture.active = _compositeTexture;
        GL.Clear(false, true, Color.black);
        RenderTexture.active = previous;
    }

    internal void Release()
    {
        _drums?.Release();
        _drums = null;
        _picture = null;
        ReleaseTexture();
        _history.Release();
        _contours.Release();
        Destroy(_material);
        _material = null;
    }

    void ReleaseTexture()
    {
        if (_compositeTexture == null) return;
        if (RenderTexture.active == _compositeTexture) RenderTexture.active = null;
        _compositeTexture.Release();
        Destroy(_compositeTexture);
        _compositeTexture = null;
    }
}

} // namespace Rvm.Demo
