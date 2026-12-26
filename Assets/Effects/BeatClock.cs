using UnityEngine;

namespace Exmod {

// Runs the drums and decides when the picture changes. Every kick and snare fires:
// the ones on the quarter notes, and the random extra hits on the eighth notes between
// them. Hi-hats alone don't.
public sealed class BeatClock : MonoBehaviour
{
    // The shaders take the running position as a float, so it wraps before the loss
    // of precision shows. It does so on a quarter note, where the cut hides the jump.
    const double WrapLength = 1024;

    // Public properties

    [field:SerializeField, Range(40, 240)]
    public float Bpm { get; set; } = 120;

    [field:SerializeField, Range(0, 1)]
    public float EighthNoteProbability { get; set; } = 0.35f;

    [field:SerializeField, Range(0, 1)]
    public float DrumVolume { get; set; } = 0.6f;

    // Position in quarter notes. It holds at zero until the first beat plays.
    public float Position => (float)(System.Math.Max(_position, 0) % WrapLength);

    // Quarter notes elapsed since the last trigger
    public float Age => (float)(_position - _hit);

    // Private members

    DrumMachine _drums;
    double _position;
    double _hit;

    internal void Release()
    {
        _drums?.Release();
        _drums = null;
        (_position, _hit) = (0, 0);
    }

    // Advances the clock. The first call starts the drums. Returns true on a frame
    // that fires a trigger.
    internal bool Tick()
    {
        if (_drums == null || _drums.Bpm != Bpm) StartDrums();
        var hasExtraHit = _drums.Advance(EighthNoteProbability, DrumVolume);
        _position = _drums.Position;
        if (_position < 0) return false;

        // The age starts from the exact note position, not from the frame. A long
        // frame can skip over notes, and then only the latest one fires.
        var hit = System.Math.Floor(_position);
        if (hasExtraHit && _position >= hit + 0.5) hit += 0.5;
        if (hit == _hit) return false;
        _hit = hit;
        return true;
    }

    // The drum clips are as long as a beat, so a new tempo needs a new set. The effect
    // on screen keeps its age until the restarted drums come in.
    void StartDrums()
    {
        var age = _position - _hit;
        _drums?.Release();
        _drums = new DrumMachine(gameObject, Bpm);
        _hit = _drums.Position - age;
    }
}

} // namespace Exmod
