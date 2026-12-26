using System;
using System.Collections.Generic;
using MoveNet.CoreML;
using UnityEngine;
using UnityEngine.Experimental.Rendering;
using UnityEngine.Rendering;
using Random = UnityEngine.Random;

namespace Exmod {

// Cuts between effects on the beat and renders the current one. The passes of
// Effects.shader define the effects and what each of them needs, so nothing here
// refers to a particular effect.
[RequireComponent(typeof(BeatClock), typeof(SubjectFrame), typeof(SubjectTracker))]
[RequireComponent(typeof(SolidRenderer), typeof(WordAtlas))]
public sealed class EffectDirector : MonoBehaviour
{
    // Analytic antialiasing handles one edge at a time and leaves fringes where
    // stacked shapes share an edge. Drawing at up to twice the output size hides
    // them. The limit bounds the fill cost: at 3840 x 2160, the effects take 8.5 ms
    // of GPU time on average and 14.3 ms at worst (Shards), measured in the Editor
    // on an M4 Max.
    const int MaximumCanvasHeight = 2160;

    // Public properties

    [field:SerializeField]
    public PaletteSet PaletteSet { get; set; }

    [field:SerializeField, Range(0, 1)]
    public float PaletteChangeProbability { get; set; } = 0.3f;

    [field:SerializeField, Tooltip("Output size in pixels. Zero matches the screen.")]
    public Vector2Int Resolution { get; set; }

    [field:SerializeField, Tooltip("Pass name of an effect to stay on. Empty plays all of them.")]
    public string SoloEffect { get; set; }

    public Texture Output => _output;

    // Null until the first beat
    public string CurrentEffect => _current < 0 ? null : _effects[_current].name;

    // Private members

    [SerializeField, HideInInspector] Shader _effectShader = null;
    [SerializeField, HideInInspector] Shader _distanceFieldShader = null;

    readonly struct Effect
    {
        public readonly string name;
        public readonly int pass;
        public readonly Shot shot;
        public readonly SolidShape solid;

        public Effect(Shader shader, string name, int pass)
        {
            this.name = name;
            this.pass = pass;
            Enum.TryParse(shader.FindPassTagValue(pass, new ShaderTagId("Shot")).name, out shot);
            Enum.TryParse(shader.FindPassTagValue(pass, new ShaderTagId("Solid")).name, out solid);
        }
    }

    BeatClock _clock;
    SubjectFrame _frame;
    SubjectTracker _tracker;
    SolidRenderer _solid;
    WordAtlas _words;
    DistanceField _distanceField;
    Material _material;
    RenderTexture _canvas;
    RenderTexture _output;

    Effect[] _effects;
    readonly List<int> _bag = new();
    int _current = -1;
    int _palette = -1;
    int _word;
    float _punch;
    Vector4 _seed;
    readonly Vector4[] _keyColors = new Vector4[3];
    readonly Vector4[] _joints = new Vector4[17];

    // Lifecycle, driven by the owner

    public void Initialize()
    {
        _clock = GetComponent<BeatClock>();
        _frame = GetComponent<SubjectFrame>();
        _tracker = GetComponent<SubjectTracker>();
        _solid = GetComponent<SolidRenderer>();
        _words = GetComponent<WordAtlas>();

        _distanceField = new DistanceField(_distanceFieldShader);
        _material = new Material(_effectShader);
        _frame.Initialize();
        _tracker.Initialize();
        _solid.Initialize();
        _words.Initialize(_distanceField);

        _effects = new Effect[_material.passCount];
        for (var i = 0; i < _effects.Length; i++)
            _effects[i] = new Effect(_effectShader, _material.GetPassName(i), i);

        WarmUp();
        _current = -1;
    }

    public void Release()
    {
        ReleaseTexture(ref _canvas);
        ReleaseTexture(ref _output);
        if (_material == null) return;
        _clock.Release();
        _words.Release();
        _solid.Release();
        _frame.Release();
        _distanceField.Dispose();
        Destroy(_material);
        _material = null;
    }

    // Announces a video frame that is on its way through the matte generator. The
    // pose estimation runs alongside it. Submitting the frame in Present instead
    // left the joints trailing the silhouette by another inference.
    public void Prepare(Texture frame) => _tracker.Submit(frame);

    // Takes a video frame with the matte inferred from that same frame.
    public void Present(Texture frame, Texture matte) =>
        _frame.Process(frame, matte, _distanceField);

    // Call this on a jump in the video stream. The effects keep running on the last
    // frame until the next one arrives, so a looping video doesn't black out.
    public void ResetSubject()
    {
        _frame.ResetHistory();
        _tracker.ResetTracking();
    }

    public void Tick()
    {
        _tracker.Tick(Time.deltaTime);

        // The drums start with the first picture. From there on, they keep playing
        // through source changes and video loops.
        if (_frame.IsValid && _clock.Tick()) Trigger();

        EnsureTextures();
        if (_current >= 0)
            Render();
        else
            Clear();
    }

    // Cuts to another effect. Only the clock may call for it, because the motion of the
    // effects follows BeatClock.Age. A cut between the hits would appear already settled.
    void Trigger()
    {
        _current = ChooseEffect();
        _tracker.Cut(_effects[_current].shot);
        _word = Random.Range(0, _words.Count);

        // The camera punches in or out on the cut. The range leans inward, because a
        // crop can't grow beyond the frame.
        _punch = Random.Range(-0.12f, 0.25f);

        // The shaders hash integers only, and floats hold these exactly.
        int NextSeed() => Random.Range(0, 1 << 20);
        _seed = new Vector4(NextSeed(), NextSeed(), NextSeed(), NextSeed());

        if (_palette < 0 || Random.value < PaletteChangeProbability) ChangePalette();
        AssignColors();
    }

    // Selection

    int ChooseEffect()
    {
        if (!string.IsNullOrEmpty(SoloEffect))
        {
            var solo = Array.FindIndex(_effects, effect => effect.name == SoloEffect);
            if (solo >= 0) return solo;
        }

        // Independent draws would repeat some effects and starve others, so they come
        // out of a bag. The current one sits out the refill to not play twice in a row.
        if (_bag.Count == 0)
            for (var i = 0; i < _effects.Length; i++)
                if (i != _current) _bag.Add(i);
        var pick = Random.Range(0, _bag.Count);
        var choice = _bag[pick];
        _bag.RemoveAt(pick);
        return choice;
    }

    void ChangePalette()
    {
        var count = PaletteSet.Palettes.Length;
        _palette = _palette < 0 || count < 2 ? Random.Range(0, count) :
                   (_palette + Random.Range(1, count)) % count;
    }

    // Shuffles the roles of the key colors. The first two are the main contrast of
    // every effect, so a pair with similar brightness is avoided. Contrast counts
    // only up to the minimum, which leaves the choice among good pairs to chance.
    void AssignColors()
    {
        const float minimumContrast = 0.18f;
        var palette = PaletteSet.Palettes[_palette];
        Span<Color> colors = stackalloc[] { palette.Color1, palette.Color2, palette.Color3 };

        // Six orders: i % 3 is the first color, and i / 3 the direction from there.
        var (best, bestScore) = (0, -1.0f);
        for (var i = 0; i < 6; i++)
        {
            var contrast = Mathf.Abs(
                GetLightness(colors[i % 3]) - GetLightness(colors[(i + 1 + i / 3) % 3])
            );
            var score = Mathf.Min(contrast, minimumContrast) + Random.value * 0.01f;
            if (score > bestScore) (best, bestScore) = (i, score);
        }
        _keyColors[0] = colors[best % 3].linear;
        _keyColors[1] = colors[(best + 1 + best / 3) % 3].linear;
        _keyColors[2] = colors[(best + 2 - best / 3) % 3].linear;
    }

    static float GetLightness(Color color)
    {
        var luminance = Vector3.Dot((Vector4)color.linear, new Vector3(0.2126f, 0.7152f, 0.0722f));
        return Mathf.Pow(luminance, 1 / 2.4f);
    }

    // Rendering

    void Render()
    {
        var effect = _effects[_current];
        SetUniforms(_material);
        if (effect.solid != SolidShape.None)
        {
            SetUniforms(_solid.Material);
            var solid = _solid.Render(effect.solid, _canvas.width, _canvas.height);
            _material.SetTexture(ShaderIDs.SolidTex, solid);
        }
        Graphics.Blit(null, _canvas, _material, effect.pass);
        Graphics.Blit(_canvas, _output);
    }

    // Solid.shader takes the same uniforms as the effects, because it moves its shapes
    // with the functions in EffectCommon.hlsl.
    void SetUniforms(Material material)
    {
        var aspect = (float)_canvas.width / _canvas.height;
        var zoom = 1 + _punch * Mathf.Exp(-5 * _clock.Age) + 0.02f * _clock.Age;
        var crop = _tracker.GetCrop(aspect, zoom);

        Vector4 ToCanvas(Vector3 point) => new(
            ((point.x - crop.x) / crop.width - 0.5f) * aspect,
            (point.y - crop.y) / crop.height - 0.5f,
            point.z, 0
        );

        for (var i = 0; i < _joints.Length; i++)
            _joints[i] = ToCanvas(_tracker.GetJoint((BodyJoint)i));

        // Center of attention for radial effects, kept inside the canvas
        var hasHead = _tracker.TryGetHead(out var head, out var headSize);
        var focus = hasHead ? ToCanvas(head) : Vector4.zero;
        focus.x = Mathf.Clamp(focus.x, -0.35f * aspect, 0.35f * aspect);
        focus.y = Mathf.Clamp(focus.y, -0.35f, 0.35f);
        focus.z = hasHead ? headSize / crop.height : 0.3f;

        material.SetVector(ShaderIDs.Canvas, new Vector4(aspect, 1.0f / _canvas.height, 0, 0));
        material.SetVector(ShaderIDs.Beat, new Vector4(_clock.Age, _clock.Position, 0, 0));
        material.SetVector(ShaderIDs.Seed, _seed);
        material.SetVector(ShaderIDs.Crop, new Vector4(crop.x, crop.y, crop.width, crop.height));
        material.SetVector(ShaderIDs.Focus, focus);
        material.SetVector(ShaderIDs.Word, new Vector4(_word, _words.Count, 0, 0));
        material.SetVectorArray(ShaderIDs.Joints, _joints);
        material.SetVectorArray(ShaderIDs.KeyColors, _keyColors);
        material.SetTexture(ShaderIDs.MaskTex, _frame.Mask);
        material.SetTexture(ShaderIDs.ToneTex, _frame.Tone);
        material.SetTexture(ShaderIDs.WordTex, _words.Texture);
    }

    // Draws every pass once, so no cut hitches on the creation of a GPU pipeline. The
    // target has the format of the canvas, which is a part of the pipeline state.
    void WarmUp()
    {
        var target = RenderTexture.GetTemporary(16, 16, 0, GraphicsFormat.R8G8B8A8_SRGB);
        _material.SetTexture(ShaderIDs.WordTex, _words.Texture);
        foreach (var effect in _effects) Graphics.Blit(null, target, _material, effect.pass);

        // Blit leaves its target active, and Unity warns when an active one is freed.
        RenderTexture.active = null;
        RenderTexture.ReleaseTemporary(target);
    }

    void Clear()
    {
        var previous = RenderTexture.active;
        RenderTexture.active = _output;
        GL.Clear(false, true, Color.black);
        RenderTexture.active = previous;
    }

    // Texture management

    void EnsureTextures()
    {
        var size = Resolution.x > 0 && Resolution.y > 0 ?
            Resolution : new Vector2Int(Screen.width, Screen.height);
        if (_output != null && _output.width == size.x && _output.height == size.y) return;

        ReleaseTexture(ref _canvas);
        ReleaseTexture(ref _output);
        var scale = Mathf.Clamp((float)MaximumCanvasHeight / size.y, 1, 2);
        _canvas = CreateTexture("Effect Canvas", Vector2Int.RoundToInt((Vector2)size * scale));
        _output = CreateTexture("Effect Output", size);
    }

    static RenderTexture CreateTexture(string name, Vector2Int size)
    {
        var texture = new RenderTexture(size.x, size.y, 0, GraphicsFormat.R8G8B8A8_SRGB)
        {
            name = name,
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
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

    static class ShaderIDs
    {
        public static readonly int Canvas = Shader.PropertyToID("_Canvas");
        public static readonly int Beat = Shader.PropertyToID("_Beat");
        public static readonly int Seed = Shader.PropertyToID("_Seed");
        public static readonly int Crop = Shader.PropertyToID("_Crop");
        public static readonly int Focus = Shader.PropertyToID("_Focus");
        public static readonly int Word = Shader.PropertyToID("_Word");
        public static readonly int Joints = Shader.PropertyToID("_Joints");
        public static readonly int KeyColors = Shader.PropertyToID("_KeyColors");
        public static readonly int MaskTex = Shader.PropertyToID("_MaskTex");
        public static readonly int ToneTex = Shader.PropertyToID("_ToneTex");
        public static readonly int WordTex = Shader.PropertyToID("_WordTex");
        public static readonly int SolidTex = Shader.PropertyToID("_SolidTex");
    }
}

} // namespace Exmod
