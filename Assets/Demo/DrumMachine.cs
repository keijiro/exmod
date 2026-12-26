using System;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Rvm.Demo {

sealed class DrumMachine
{
    const double LeadTime = 0.1;

    struct Beat
    {
        public AudioSource voice;
        public double start, duration;
        public bool offbeat;
        public double End => start + duration;
    }

    // Keep the playing beat and two future beats. Inference and shader
    // warmup can hold the main thread across a beat boundary.
    readonly Beat[] _beats = new Beat[3];
    readonly System.Random _random = new();
    readonly DrumKit _kit = new();
    readonly double _bufferTime;
    double _epoch = double.NaN;
    double _time;
    int _beat;

    ref Beat At(int index) => ref _beats[index % _beats.Length];

    public DrumMachine(GameObject output)
    {
        AudioSettings.GetDSPBufferSize(out var size, out _);
        _bufferTime = (double)size / AudioSettings.outputSampleRate;
        for (var i = 0; i < _beats.Length; i++)
        {
            var voice = output.AddComponent<AudioSource>();
            voice.playOnAwake = false;
            _beats[i].voice = voice;
        }
    }

    public (double time, double position, bool offbeat) Advance(int bpm, float chance, float volume)
    {
        var now = AudioSettings.dspTime;
        var quarter = 60.0 / bpm;
        if (double.IsNaN(_epoch))
        {
            _epoch = now + LeadTime;
            _time = now - _epoch;
            Schedule(0, 0, quarter, chance);
        }
        else
        {
            // At 48 kHz a 1024-sample DSP clock ticks only 47 times a second.
            // Animate at display rate within the latest buffer. Staying behind
            // its end also keeps us from recycling a voice that's still playing.
            var end = now - _epoch;
            _time = Math.Clamp(_time + Time.unscaledDeltaTime, end - _bufferTime, end);
        }

        foreach (var slot in _beats) slot.voice.volume = volume;

        while (_time >= At(_beat).End)
        {
            var start = At(_beat).End;
            _beat++;
            if (At(_beat).start == start) continue;

            // The stall outlasted the queue. Skip the missed kicks and
            // resume scheduling on the original grid.
            var skipped = (int)((_time - start) / quarter);
            _beat += skipped;
            ref var missed = ref At(_beat);
            missed.start = start + skipped * quarter;
            missed.duration = quarter;
            missed.offbeat = false;
            break;
        }

        // Keep the current beat intact. A queued beat can change tempo
        // until it enters the audio device's scheduling window.
        for (var i = _beat + 1; i < _beat + _beats.Length; i++)
        {
            var start = At(i - 1).End;
            ref var slot = ref At(i);
            if (slot.start != start ||
                (slot.duration != quarter && _epoch + start >= now + LeadTime))
                Schedule(i, start, quarter, chance);
        }

        ref var current = ref At(_beat);
        var position = _beat + (_time - current.start) / current.duration;
        return (_time, position, current.offbeat);
    }

    void Schedule(int index, double start, double duration, float chance)
    {
        ref var slot = ref At(index);
        var fill = _random.NextDouble() < chance ? _random.Next(1, 3) : 0;
        slot.start = start;
        slot.duration = duration;
        slot.offbeat = fill != 0;
        slot.voice.Stop();
        _kit.Render(slot.voice, duration, index % 2, fill);
        slot.voice.PlayScheduled(_epoch + start);
    }

    public void Release()
    {
        foreach (var slot in _beats)
        {
            slot.voice.Stop();
            Object.Destroy(slot.voice.clip);
            Object.Destroy(slot.voice);
        }
    }
}

} // namespace Rvm.Demo
