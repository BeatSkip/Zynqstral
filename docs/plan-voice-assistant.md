# Project Plan — Far-Field Voice Assistant

> Goal and constraints. Implementation details are deliberately excluded;
> see `exploration-far-field-voice.md` for surveyed options.

---

## Fixed Hardware

| Component | Detail |
|-----------|--------|
| SoC | Zynq-7020 (XC7Z020) — dual ARM Cortex-A9 PS + Artix-7 PL |
| Microphones | 5x INMP441 digital I2S MEMS microphones |
| Existing project | `zynqstral` — baremetal + Linux + Vivado TCL project scaffold |

These are fixed constraints. All design decisions must work within them.

---

## Goal

Build a **ceiling-mounted far-field voice assistant** that:

1. **Captures voice from anywhere in a large living room** without the
   speaker raising their voice — target 4–6m pickup radius, roughly
   400–600 sq ft coverage from a single ceiling-mounted unit.

2. **Rejects interference from household devices** — specifically TV and
   music speaker audio, including their reflections off walls, floor,
   and ceiling. The system should distinguish voice commands from
   background media audio and only respond to the former.

3. **Runs locally** — wake word detection and speech recognition on the
   Zynq-7020 itself, without cloud dependency.

---

## Constraints

- **5 microphones only** — array geometry and processing must work with
  exactly 5 INMP441 elements.
- **Zynq-7020 resource limits** — ~220 DSP slices, 85K logic cells in PL;
  dual Cortex-A9 @ 667MHz in PS. Compute-heavy algorithms must fit or
  be partitioned accordingly.
- **Ceiling-mounted form factor** — the array will be installed at
  ceiling height (2.4–3m), facing downward into the room.
- **INMP441 is I2S output** — not PDM; interface logic must match.

---

## Success Criteria

- Wake word detected reliably at 4–5m from the array under normal
  speaking volume.
- TV/music playing at moderate volume does not trigger false wake words.
- Voice commands recognized correctly while TV/music is playing.
- System operates fully offline (local wake word + local ASR).

---

## Out of Scope (for now)

- Multi-room / multi-array coordination
- Speaker identification or voice biometrics
- Music playback from the device itself (playback/AEC loopback)
- Cloud-based ASR fallback
