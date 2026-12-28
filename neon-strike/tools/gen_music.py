#!/usr/bin/env python3
"""Generate AY register-event data for NEON STRIKE.

Note-event format (music + drums), 4 bytes per event:
  [period_lo, period_hi, duration_frames, ctrl]
  ctrl high nibble = amplitude 0..15
  ctrl bit0 = rest (silence), ctrl bit1 = noise (period is the noise period)
  duration 0 marks the end of the track (the player loops to the start).

SFX frame-stream format, 4 bytes per frame:
  [period_lo, period_hi, amp_ctrl, noise_period]
  amp_ctrl & 0x80 = effect finished; otherwise amplitude = amp_ctrl & 0x0F
  noise_period 0 = tone mode, otherwise noise mode with that noise period.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ASSETS = os.path.join(ROOT, "assets")
os.makedirs(ASSETS, exist_ok=True)

AY_CLOCK = 1773400
STEP_FRAMES = 6  # 16th note at ~125 BPM with a 50 Hz player


def period_of_note(n):
    freq = 440.0 * (2.0 ** ((n - 69) / 12.0))
    return max(1, min(4095, int(round(AY_CLOCK / (16.0 * freq)))))


def note_event(note, dur_frames, amp, noise=False, rest=False):
    if rest or note is None:
        return [0, 0, dur_frames, (0 << 4) | 1]
    p = period_of_note(note) if not noise else note
    ctrl = (amp << 4) | (2 if noise else 0)
    return [p & 0xFF, (p >> 8) & 0xFF, dur_frames, ctrl]


def render_track(total_steps, onsets):
    """onsets: {step: (note_or_noiseperiod, dur_steps, amp, noise)} -> bytes."""
    out = bytearray()
    step = 0
    while step < total_steps:
        if step in onsets:
            note, dur_steps, amp, noise = onsets[step]
            out += bytes(note_event(note, dur_steps * STEP_FRAMES, amp, noise=noise))
            step += dur_steps
        else:
            nxt = min([s for s in onsets if s > step] + [total_steps])
            rest_steps = nxt - step
            out += bytes(note_event(None, rest_steps * STEP_FRAMES, 0, rest=True))
            step = nxt
    out += bytes([0, 0, 0, 0])  # end marker -> loop
    return bytes(out)


# ---------------------------------------------------------------------------
# music: 4 bars of 16 sixteenth-notes, A minor: Am - F - C - G
# ---------------------------------------------------------------------------

TOTAL_STEPS = 64

# lead melody: (start step, midi note, duration in steps)
LEAD = [
    (0, 76, 2), (2, 81, 2), (4, 79, 2), (6, 76, 2), (8, 72, 4), (12, 74, 2), (14, 76, 2),
    (16, 77, 2), (18, 81, 2), (20, 84, 4), (24, 81, 2), (26, 79, 2), (28, 77, 4),
    (32, 76, 2), (34, 79, 2), (36, 84, 2), (38, 83, 2), (40, 79, 4), (44, 76, 2), (46, 79, 2),
    (48, 74, 2), (50, 79, 2), (52, 83, 2), (54, 86, 4), (58, 83, 2), (60, 79, 2),
]

# bass roots per bar and chord tones for the arpeggiator
BARS = [
    (33, [57, 60, 64, 60]),  # Am: A1 root, arp A3 C4 E4 C4
    (29, [53, 57, 60, 57]),  # F1
    (36, [60, 64, 67, 64]),  # C2
    (31, [55, 59, 62, 59]),  # G1
]


def build_music():
    lead_onsets = {s: (n, d, 13, False) for s, n, d in LEAD}
    bass_onsets = {}
    arp_onsets = {}
    for bar, (root, chord) in enumerate(BARS):
        base = bar * 16
        seq = [root, root, root + 12, root]
        for i in range(8):
            bass_onsets[base + i * 2] = (seq[i % 4], 2, 15, False)
        for i in range(16):
            arp_onsets[base + i] = (chord[i % 4] + 12, 1, 6, False)
    kick, snare, hat = {}, {}, {}
    for bar in range(4):
        base = bar * 16
        for s in (0, 4, 8, 12):
            kick[base + s] = (1800, 1, 15, False)  # low tone thump
        for s in (4, 12):
            snare[base + s] = (14, 1, 13, True)  # noise burst
        for s in range(0, 16, 2):
            hat[base + s] = (70, 1, 5, False)  # short high blip
    tracks = {
        "music_lead.bin": render_track(TOTAL_STEPS, lead_onsets),
        "music_bass.bin": render_track(TOTAL_STEPS, bass_onsets),
        "music_arp.bin": render_track(TOTAL_STEPS, arp_onsets),
        "drums_kick.bin": render_track(TOTAL_STEPS, kick),
        "drums_snare.bin": render_track(TOTAL_STEPS, snare),
        "drums_hat.bin": render_track(TOTAL_STEPS, hat),
    }
    for name, data in tracks.items():
        with open(os.path.join(ASSETS, name), "wb") as f:
            f.write(data)
        print(name, len(data), "bytes")


# ---------------------------------------------------------------------------
# sound effects (frame streams)
# ---------------------------------------------------------------------------


def sfx(frames):
    out = bytearray()
    for period, amp, noise in frames:
        out += bytes([period & 0xFF, (period >> 8) & 0xFF, amp, noise])
    out += bytes([0, 0, 0x80, 0])
    return bytes(out)


def build_sfx():
    effects = {
        # laser: falling square blip
        "sfx_shoot.bin": sfx([(p, 12, 0) for p in (900, 720, 560, 440, 340, 260)]),
        # explosion: noise burst with decay
        "sfx_boom.bin": sfx([(0, a, n) for a, n in zip(
            (15, 15, 13, 13, 11, 11, 9, 9, 7, 5, 3, 1),
            (8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30))]),
        # player hit
        "sfx_hit.bin": sfx([(380, a, 25) for a in (12, 10, 8, 5, 2)]),
        # game over: long falling tone
        "sfx_over.bin": sfx([(p, 13, 0) for p in
                             (800, 720, 640, 560, 480, 400, 340, 280, 240, 200, 170, 140)]),
    }
    for name, data in effects.items():
        with open(os.path.join(ASSETS, name), "wb") as f:
            f.write(data)
        print(name, len(data), "bytes")


if __name__ == "__main__":
    build_music()
    build_sfx()
