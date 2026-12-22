# Far-Field Voice Assistant — Exploration Notes

> Research findings and options surveyed for building a far-field voice
> assistant with a 5x INMP441 microphone array on a Zynq-7020.
> This document captures options and tradeoffs — not a decision record.

---

## 1. Microphone Interface Topology

The INMP441 outputs 24-bit I2S (not PDM). Three wiring options for 5 mics:

| Topology | Data Pins | Clk Pins | Total | Notes |
|----------|-----------|----------|-------|-------|
| Individual I2S | 5 | 2 | 7 | Simplest, independent channels |
| TDM (2 mics/line) | 3 | 2 | 5 | INMP441 tri-states SD after LSB; 2 mics share a line via L/R slots |
| TDM (4 mics/line) | 2 | 2 | 4 | 64-bit TDM frames; need 2 lines for 5 mics |

**Key datasheet fact:** INMP441 SD pin tri-states immediately after LSB
is output, enabling multiple mics to share one data line in TDM mode.
A pull-down resistor (~100k) on shared data lines is recommended.

**PCB port hole:** 0.5–1.0 mm diameter, aligned with the mic sound port
(0.25 mm minimum). Response is unaffected as long as the hole meets or
exceeds the port size.

---

## 2. PS/PL Partitioning (Zynq-7020)

The Zynq-7020 provides ~220 DSP slices (~929 GMACs), 85K logic cells
in the PL, and dual Cortex-A9 @ 667MHz in the PS.

| Task | PL (FPGA) | PS (ARM) |
|------|-----------|----------|
| I2S/TDM capture | Yes | |
| Delay-and-Sum beamforming | Yes (parallel, low latency) | |
| MVDR / adaptive beamforming | Yes (complex math) | Possible but slower |
| GSC / null steering | Yes | |
| Acoustic echo cancellation | Yes | Yes (software AEC) |
| DoA estimation (SRP-PHAT) | Possible (DSP-heavy) | Yes (10–20 Hz software) |
| Wake word detection | | Yes (Porcupine ~3.5% CPU) |
| Speech recognition | | Yes (Vosk, Whisper.cpp) |
| Network / MQTT / HTTP | | Yes |

**DSP budget concern:** Full parallel DoA (10x GCC-PHAT with 256-point
FFTs) plus GSC (4x 64-tap NLMS) exceeds 220 DSP slices. Viable approaches:
- Time-multiplexed DoA in PL (~110 DSP) + reduced-tap GSC (~96 DSP)
- DoA in PS software (10–20 Hz update rate) + GSC only in PL (~128 DSP)

---

## 3. Beamforming Algorithms Surveyed

| Algorithm | Complexity | PL DSP Est. | Performance | Notes |
|-----------|-----------|-------------|-------------|-------|
| Delay-and-Sum | Low | 5–10 | Basic directionality | Fixed geometry, known look direction |
| Filter-and-Sum | Medium | 20–40 | Better frequency response | Static beams |
| MVDR (Capon) | High | 50–100 | Excellent noise suppression | Dynamic environments |
| GSC (Generalized Sidelobe Canceller) | High | 80–150 | Best-in-class adaptive | Null steering + interference cancellation |
| Neural beamforming | Very High | Not practical on Z-7020 | SOTA | Needs NPU/GPU |

---

## 4. Direction of Arrival (DoA) Estimation

Two main algorithms surveyed:

| Algorithm | Description | FPGA Status | Notes |
|-----------|-------------|-------------|-------|
| **SRP-PHAT** | Steered Response Power with Phase Transform; grid search over candidate angles using GCC-PHAT cross-correlation | Yes (accelerated) | Robust to reverberation; computationally intensive |
| **MUSIC** | Eigendecomposition of covariance matrix; high-resolution | Yes (full impl.) | Resolves closely spaced sources; sensitive to sensor noise |

**SRP-PHAT flow:** For each candidate angle, compute GCC-PHAT for all
mic pairs (10 pairs for 5 mics), find delays corresponding to that angle,
sum responses, pick the peak. 128-point FFT is sufficient for 16kHz voice.

---

## 5. Adaptive Null Steering (Interference Rejection)

Goal: suppress TV/speaker audio and its reflections while preserving voice.

### GSC Structure
- **Upper path:** Fixed beamformer pointing at desired speaker (from DoA)
- **Lower path:** Blocking matrix (creates reference signals containing
  interference but not desired signal) + NLMS adaptive filters
- **Output:** Upper minus lower = desired signal with interference cancelled

### Blocking Matrix (5 mics → 4 references)
Each row steers a null at the desired direction so adaptive filters only
see interference. NLMS update: `w(n+1) = w(n) + μ·e(n)·x_ref(n)/(||x_ref(n)||² + ε)`

### Reflection Handling Strategies

| Approach | How | PL Cost |
|----------|-----|---------|
| Wide null | Broad null (±15–20°) at interference angle | Minimal |
| Multiple nulls | Detect reflection angles, null each | +32 DSP per null |
| AEC with reference | Cancel source signal using TV audio reference | ~100 DSP (PL) or software (PS) |
| Spectral post-filter | Spectral subtraction after beamforming | PS software (free for PL) |

**Key insight:** Reflections arrive from different angles than direct
sound. A wide null catches near reflections; AEC with a reference signal
cancels regardless of path; adaptive null tracking handles moving reflectors.

---

## 6. Mechanical / Acoustic Enhancement Options

### 6.1 3D-Printed Acoustic Waveguides
Research (IEEE 2024, arXiv:2406.07663) shows 3D-printed waveguides allow
mic elements to be packed tighter than physically possible on a PCB while
maintaining wide physical aperture. This pushes grating lobes to higher
frequencies — best of both worlds for spatial aliasing.

- Print: MSLA/resin at 0.05mm layers
- Waveguide diameter: 0.5–1.0 mm (matches INMP441 port)
- Benefit: Wide aperture (low-freq directionality) + tight spacing (no HF aliasing)

### 6.2 Parabolic Reflector / Dish
Mechanical beamforming via parabolic dish focusing sound onto mic(s) at
focal point.

| Dish Diameter | Gain @ 1kHz | Beamwidth | Low-Freq Cutoff |
|--------------|-------------|-----------|-----------------|
| 15cm | ~8dB | ~60° | ~500Hz |
| 30cm | ~15dB | ~30° | ~250Hz |
| 45cm | ~20dB | ~20° | ~150Hz |

Tradeoff: Narrow beam requires pointing at speaker. Good for fixed
listening position, bad for 360° room coverage.

### 6.3 Exponential Horns (per-mic)
Each mic gets its own exponential horn for impedance matching.
- Profile: `radius(x) = r_throat · e^(m·x)`
- Mouth diameter: 3–5cm, length: 2–6cm
- Gain: ~3–6dB sensitivity improvement, widest at low frequencies
- 3D printable as one piece with mic mounting plate

### 6.4 Acoustic Baffle / Boundary Layer
Mounting mic array on a flat reflective surface (acrylic sheet or printed
baffle ~15–25cm diameter) creates a boundary layer effect:
- Doubles effective aperture
- ~6dB improvement at low frequencies
- Cost: ~$0–5, effort: minimal

### 6.5 Acoustic Metamaterial Lens
3D-printed metasurfaces that focus sound like optical lenses (Penn State
research). Research-grade; requires simulation (COMSOL/openCFS) before
printing. Not practical for initial build.

### 6.6 Hybrid Mechanical + Electronic Beamforming
Research (HyBeam, arXiv:2510.22637) shows combining mechanical and
electronic beamforming outperforms either alone:

| Frequency | Best Approach | Why |
|-----------|---------------|-----|
| < 500Hz | Raw mic signals + baffle | Wavelength too long for small arrays |
| 500Hz–4kHz | Electronic beamforming (PL) | Sweet spot for 5-mic DSP |
| > 4kHz | Mechanical + electronic | Horns/waveguides reduce aliasing |

Key: calibrate PL beamformer delays based on mechanical geometry
(horns add acoustic path length).

---

## 7. Ceiling-Mounted Array Considerations

Surveyed commercial and academic designs for overhead mounting:

### Commercial Reference Points
- Shure MXA920/MXA901: 400–900 sq ft coverage, adaptive beamforming
- Poly/Polycom Ceiling Array: 360° coverage, ~400 sq ft per array
- Audio-Technica ATND1061: 32 customizable pickup zones
- ClearOne Ceiling Array: 3 elements, 360° coverage, HVAC noise rejection

### Key Design Principles for Ceiling Mount
- **Downward-firing horns** (15–30° from vertical): direct path dominates,
  floor reflections arrive off-axis
- **Plenum isolation**: seal housing above ceiling tile against HVAC noise
- **Baffle**: 20–25cm circular baffle as acoustic ground plane
- **Flush mount preferred** over hanging in HVAC-heavy environments
- **High-pass filter** at 80–100Hz removes HVAC rumble
- Single array at 2.7m ceiling covers ~400–600 sq ft with 5 downward horns

### Circular Array Geometry (5 mics)
- Diameter: 8–10cm (balances resolution vs spatial aliasing)
- Mic spacing: ~5–6cm chord (< λ/2 at 4kHz)
- 5 elements at 72° spacing gives overlapping ~60° coverage cones

---

## 8. Software Stack Options

### Wake Word Detection
| Engine | License | CPU (Cortex-A9) | Notes |
|--------|---------|-----------------|-------|
| Porcupine | Free tier / Paid | ~3.5% | Best-in-class, custom wake words |
| OpenWakeWord | Apache 2.0 | ~5–10% | Fully open source |
| Snowboy | Apache 2.0 | ~5% | Discontinued but functional |

### Speech Recognition
| Engine | License | Model Size | WER (clean) | Notes |
|--------|---------|-----------|-------------|-------|
| Vosk | Apache 2.0 | 50MB–1.8GB | ~10–15% | Offline, fast, lightweight |
| Whisper.cpp | MIT | 75MB–3GB | ~5–10% | Best accuracy, slower |
| Sherpa-ONNX | Apache 2.0 | Varies | ~10% | Optimized for edge |

### Open-Source Audio Front-End
- **Infineon AFE** (github.com/Infineon/audio-front-end): beamforming + noise suppression middleware
- **BeamformIt** (github.com/xanguera/BeamformIt): acoustic beamforming tool
- **pyroomacoustics** (github.com/LCAV/pyroomacoustics): DoA algorithms incl. SRP-PHAT, MUSIC

---

## 9. Reference Projects

| Project | Description | Link |
|---------|-------------|------|
| fpga-environment-sound-recognition | Zynq-7020 + 4x INMP441 @ 16kHz, PL feature extraction + PS DS-CNN | github.com/ZG-untitled/fpga-environment-sound-recognition |
| xilinx-zynq-i2s-example | INMP441 capture + MAX98357A playback on Zynq-7000 Linux | github.com/1nv4510n/xilinx-zynq-i2s-example |
| fpga-audio-eq | 64-tap FIR + 1024-pt FFT on PYNQ-Z2 (Z-7020), proves real-time DSP feasibility | github.com/phongtran3331-pixel/fpga-audio-eq |
| ESP32-S3 HA Voice Satellite | DIY voice satellite with INMP441 + ESPHome (single mic reference) | github.com/soso1999/esp32-s3-ha-voice-satellite |

---

## 10. Pricing Survey (DIY BOM)

| Component | Qty | Unit Price | Total |
|-----------|-----|-----------|-------|
| INMP441 breakout | 5 | $2–4 | $10–20 |
| Zynq-7020 board | 1 | $99–199 | (already owned) |
| 3D print resin/filament | ~100ml | $5–10 | $5–10 |
| Shielded ribbon cable | 2m | $5–10 | $5–10 |
| Passives (caps, resistors) | — | — | $5–10 |
| Enclosure / baffle material | 1 | $5–30 | $5–30 |
| Acoustic caulk / foam | — | — | $5–10 |
| **Incremental total** | | | **~$35–90** |

Commercial alternatives surveyed (for comparison):
- reSpeaker Lite 2-Mic (XIAO ESP32S3): $30–60
- reSpeaker XVF3800 4-Mic (XMOS): $60–65
- FutureProofHomes Satellite1 (XMOS XU316): premium DIY option

---

## 11. Key Challenges Identified

1. **Clock domain crossing**: I2S BCLK (~1MHz at 16kHz/64fs) needs clean
   CDC into system clock domain
2. **TDM slot alignment**: Receiver must correctly identify which mic
   occupies which slot
3. **Spatial aliasing**: Mic spacing > λ/2 causes grating lobes; at 8kHz,
   λ/2 ≈ 2.1cm — waveguides or careful geometry needed
4. **DSP resource contention**: Full DoA + GSC exceeds Z-7020's 220 DSP
   slices; requires time-multiplexing or PS/PL partitioning tradeoffs
5. **Reflection handling**: Reflections arrive from different angles than
   direct sound; wide nulls, AEC, and adaptive tracking each address
   different aspects
6. **HVAC noise**: Ceiling mount near plenum requires acoustic isolation,
   baffling, and high-pass filtering
