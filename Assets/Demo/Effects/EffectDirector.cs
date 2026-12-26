using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering;

namespace Rvm.Demo {

// Cuts between effects on the beat. Each pass of the effect shaders is one
// effect. A shot is one effect with its own palette, framing of the person and
// random values, redrawn on every display frame until the next shot starts.
public sealed class EffectDirector : MonoBehaviour
{
    // The beat envelope is exp(-EnvelopeRate * progress through the shot), which
    // leaves 0.25% of the initial offset when the next shot starts.
    const float EnvelopeRate = 6;

    // On every shot the framing starts this much tighter and eases out, and keeps
    // drifting slowly, in frame widths per second.
    const float Punch = 0.06f;
    const float Drift = 0.012f;

    static readonly string[] Words =
    {
        "KICK", "BEAT", "BASS", "DROP", "BOOM", "SNAP", "CLAP", "JUMP",
        "MOVE", "FLOW", "SYNC", "LOUD", "FUNK", "WAVE", "GLOW"
    };

    // Assignments of the three key colors to the roles A, B and C
    static readonly Vector3Int[] Roles =
    {
        new(0, 1, 2), new(0, 2, 1), new(1, 0, 2),
        new(1, 2, 0), new(2, 0, 1), new(2, 1, 0)
    };

    static readonly Color Ink = new Color32(18, 14, 24, 255);
    static readonly Color Paper = new Color32(246, 241, 231, 255);

    [field:SerializeField]
    public BeatSequencer Sequencer { get; set; } = new();

    [field:SerializeField]
    public Palette[] Palettes { get; set; } = Palette.CreateDefaults();

    [field:SerializeField, Range(0, 1)]
    public float PaletteSwitchChance { get; set; } = 0.25f;

    // For reviewing effects: the comma and period keys step through them and
    // hold one, and the slash key resumes cycling.
    [field:SerializeField, Tooltip("Effect to hold, or -1 to cycle through all of them")]
    public int HeldEffect { get; set; } = -1;

    [SerializeField] Shader[] _effectShaders = null;

    readonly struct Effect
    {
        public Material Material { get; }
        public int Pass { get; }
        public string Name { get; }
        public string Word { get; } // Empty for a random word
        public bool Tight { get; } // Never framed wider than the whole person

        public Effect(Material material, int pass, string name, string word, bool tight)
          => (Material, Pass, Name, Word, Tight) = (material, pass, name, word, tight);
    }

    struct Shot
    {
        public int Effect;
        public double Start;
        public float Duration;
        public Framing Framing;
        public Framing Body;
        public Framing Face;
        public Vector4 Seed;
        public Vector2 Axis;
        public Vector3Int Roles;
        public float WordWidth;
        public int LetterCount;
    }

    readonly List<Material> _materials = new();
    readonly List<Effect> _effects = new();
    readonly List<int> _deck = new();
    readonly Vector4[] _strokes = new Vector4[BlockFont.MaxStrokes];
    readonly Vector4[] _letters = new Vector4[BlockFont.MaxLetters];
    readonly Color[] _colors = new Color[3];
    FrameProcessor _frame;
    PoseTracker _pose;
    RenderTexture _output;
    Shot _shot;
    int _palette;

    internal Texture Output => _output;
    internal int EffectCount => _effects.Count;
    internal string ShotDescription =>
        $"{_shot.Effect}: {_effects[_shot.Effect].Name} ({CurrentPalette.Name})";

    // Wrapped, so that the palettes can be edited while playing
    Palette CurrentPalette => Palettes[_palette % Palettes.Length];

    internal void Initialize(FrameProcessor frame, PoseTracker pose)
    {
        (_frame, _pose) = (frame, pose);
        // A pass with this tag gets that word instead of a random one.
        var wordTag = new ShaderTagId("Word");
        // Effects drawn too coarsely to show a small figure ask for "Tight".
        var framingTag = new ShaderTagId("Framing");
        foreach (var shader in _effectShaders)
        {
            var material = new Material(shader);
            _materials.Add(material);
            for (var pass = 0; pass < material.passCount; pass++)
            {
                var word = shader.FindPassTagValue(pass, wordTag).name;
                var tight = shader.FindPassTagValue(pass, framingTag).name == "Tight";
                var name = material.GetPassName(pass);
                _effects.Add(new Effect(material, pass, name, word, tight));
            }
        }
        _palette = Random.Range(0, Palettes.Length);
        _shot = default;
        Sequencer.Start(gameObject);
    }

    internal void Release()
    {
        Sequencer.Stop();
        foreach (var material in _materials) Destroy(material);
        _materials.Clear();
        _effects.Clear();
        _deck.Clear();
        ReleaseOutput();
    }

    internal void Tick()
    {
        if (Sequencer.TryAdvance(out var time, out var start, out var duration))
            BeginShot(start, duration);
        HandleKeys(time);
        // There is nothing to draw until the first beat.
        if (_shot.Duration > 0) Render(time);
    }

    internal void BeginShot(double start, double duration)
    {
        var index = HeldEffect >= 0 ? HeldEffect % _effects.Count : Draw();
        if (Palettes.Length > 1 && Random.value < PaletteSwitchChance)
            _palette = (_palette + Random.Range(1, Palettes.Length)) % Palettes.Length;

        var word = _effects[index].Word;
        if (string.IsNullOrEmpty(word)) word = Words[Random.Range(0, Words.Length)];
        var wordWidth = BlockFont.Layout(word, _strokes, _letters, out var letterCount);

        var joints = _pose.Joints;
        var framing = CropPlanner.Plan(joints);
        var body = CropPlanner.Body(joints);
        if (_effects[index].Tight && body.Size < framing.Size) framing = body;

        var angle = Random.value * 2 * Mathf.PI;
        _shot = new Shot
        {
            Effect = index,
            Start = start,
            Duration = (float)duration,
            Framing = framing,
            Body = body,
            Face = CropPlanner.Face(joints),
            Seed = new Vector4(Random.value, Random.value, Random.value, Random.value),
            Axis = new Vector2(Mathf.Cos(angle), Mathf.Sin(angle)),
            Roles = Roles[Random.Range(0, Roles.Length)],
            WordWidth = wordWidth,
            LetterCount = letterCount
        };
    }

    internal void Render(double time)
    {
        EnsureOutput();
        var effect = _effects[_shot.Effect];
        var material = effect.Material;
        var elapsed = (float)(time - _shot.Start);
        var envelope =
            Mathf.Exp(-EnvelopeRate * Mathf.Clamp01(elapsed / _shot.Duration));

        SetFrame(material, envelope, elapsed);
        SetTiming(material, time, envelope, elapsed);
        SetColors(material);
        SetWord(material);
        Graphics.Blit(_frame.ColorTexture, _output, material, effect.Pass);
    }

    // Draws effects like cards from a shuffled deck, so that all of them come up
    // before any repeats.
    int Draw()
    {
        if (_deck.Count == 0)
        {
            for (var i = 0; i < _effects.Count; i++) _deck.Add(i);
            for (var i = _deck.Count - 1; i > 0; i--)
            {
                var j = Random.Range(0, i + 1);
                (_deck[i], _deck[j]) = (_deck[j], _deck[i]);
            }
            // The next card comes from the end, and must differ from the current
            // one.
            if (_deck.Count > 1 && _deck[^1] == _shot.Effect)
                (_deck[0], _deck[^1]) = (_deck[^1], _deck[0]);
        }
        var card = _deck[^1];
        _deck.RemoveAt(_deck.Count - 1);
        return card;
    }

    void HandleKeys(double time)
    {
        var keyboard = Keyboard.current;
        if (keyboard == null) return;
        if (keyboard.slashKey.wasPressedThisFrame) HeldEffect = -1;

        var step = keyboard.periodKey.wasPressedThisFrame ? 1 :
                   keyboard.commaKey.wasPressedThisFrame ? -1 : 0;
        if (step == 0) return;
        var current = HeldEffect >= 0 ? HeldEffect : _shot.Effect;
        HeldEffect = (current + step + _effects.Count) % _effects.Count;
        BeginShot(time, 60 / Sequencer.Tempo);
        Debug.Log($"Holding effect {ShotDescription}");
    }

    // The punch-in on the beat and the steady drift of a shot's framing
    Framing Animate(Framing framing, float envelope, float elapsed) =>
        new(framing.Center + _shot.Axis * (Drift * elapsed),
            framing.Size * (1 - Punch * envelope));

    void SetFrame(Material material, float envelope, float elapsed)
    {
        var framing = Animate(_shot.Framing, envelope, elapsed);
        var head = framing.ToScreen(_pose.Head);
        var torso = framing.ToScreen(_pose.Torso);
        var (width, height) = (_output.width, _output.height);

        material.SetTexture("_ToneTex", _frame.ToneTexture);
        material.SetTexture("_FieldTex", _frame.FieldTexture);
        material.SetVector("_Levels", _frame.Levels);
        material.SetVector(
            "_OutputSize",
            new Vector4(width, height, 1f / width, 1f / height)
        );
        material.SetVector("_Crop", framing.ToVector());
        material.SetVector("_BodyCrop", Animate(_shot.Body, envelope, elapsed).ToVector());
        material.SetVector("_FaceCrop", Animate(_shot.Face, envelope, elapsed).ToVector());
        material.SetVector("_Focus", new Vector4(head.x, head.y, torso.x, torso.y));
    }

    void SetTiming(Material material, double time, float envelope, float elapsed)
    {
        material.SetFloat("_Env", envelope);
        material.SetFloat("_ShotTime", elapsed);
        // Wrapped to keep float precision in long sessions
        material.SetFloat("_Clock", (float)(time % 3600));
        material.SetVector("_Seed", _shot.Seed);
        material.SetVector("_Axis", _shot.Axis);
    }

    // The colors go to the shaders in linear space, as the project renders in it.
    void SetColors(Material material)
    {
        var palette = CurrentPalette;
        (_colors[0], _colors[1], _colors[2]) = (palette.First, palette.Second, palette.Third);

        var roles = _shot.Roles;
        material.SetVector("_ColorA", _colors[roles.x].linear);
        material.SetVector("_ColorB", _colors[roles.y].linear);
        material.SetVector("_ColorC", _colors[roles.z].linear);

        System.Array.Sort(_colors, (a, b) => Luminance(a).CompareTo(Luminance(b)));
        material.SetVector("_Dark", _colors[0].linear);
        material.SetVector("_Mid", _colors[1].linear);
        material.SetVector("_Light", _colors[2].linear);

        material.SetVector("_Ink", Ink.linear);
        material.SetVector("_Paper", Paper.linear);
    }

    void SetWord(Material material)
    {
        material.SetVectorArray("_Strokes", _strokes);
        material.SetVectorArray("_Letters", _letters);
        material.SetFloat("_LetterCount", _shot.LetterCount);
        material.SetFloat("_WordWidth", _shot.WordWidth);
        material.SetFloat("_StrokeHalfWidth", BlockFont.StrokeHalfWidth);
    }

    static float Luminance(Color color)
    {
        var c = color.linear;
        return 0.2126f * c.r + 0.7152f * c.g + 0.0722f * c.b;
    }

    // Matches the display, so that the vector shapes stay sharp. Phones are capped
    // lower because the effects share their GPU with inference.
    void EnsureOutput()
    {
        var limit = Application.isMobilePlatform ? 1080 : 1440;
        var fit = Mathf.Min(Screen.height, Screen.width * 9 / 16);
        var height = Mathf.Clamp(fit, 360, limit);
        var width = height * 16 / 9;
        if (_output != null && _output.width == width && _output.height == height)
            return;

        ReleaseOutput();
        _output = new RenderTexture(
            width,
            height,
            0,
            RenderTextureFormat.ARGB32,
            RenderTextureReadWrite.sRGB
        )
        {
            name = "Effect Output",
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
        };
        _output.Create();
    }

    void ReleaseOutput()
    {
        if (_output == null) return;
        if (RenderTexture.active == _output) RenderTexture.active = null;
        _output.Release();
        Destroy(_output);
        _output = null;
    }
}

} // namespace Rvm.Demo
