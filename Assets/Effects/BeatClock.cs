using UnityEngine;

namespace Exmod {

// Runs a musical clock and decides when the picture changes. Every quarter note
// fires; the eighth notes between them fire at random.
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

    // Position in quarter notes
    public float Position => (float)_position;

    // Quarter notes elapsed since the last trigger
    public float Age => (float)_age;

    // Private members

    double _position;
    double _age;

    // Puts a downbeat on the current frame, without firing a trigger for it.
    public void Restart() => (_position, _age) = (0, 0);

    // Advances the clock. Returns true on a frame that fires a trigger.
    internal bool Tick(float deltaTime)
    {
        var delta = deltaTime * Bpm / 60.0;
        var previous = System.Math.Floor(_position * 2);
        _position += delta;
        _age += delta;

        var current = System.Math.Floor(_position * 2);
        if (current == previous) return false;

        // A long frame can skip over a quarter note, which must not get lost.
        var quarter = System.Math.Floor(current / 2) * 2;
        var hit = quarter > previous ? quarter : current;
        var isQuarter = hit == quarter;
        if (!isQuarter && Random.value >= EighthNoteProbability) return false;

        // The age starts from the exact note position, not from the frame.
        _age = _position - hit / 2;
        if (_position >= WrapLength) _position -= WrapLength;
        return true;
    }
}

} // namespace Exmod
