# Talking normally to an AI agent anywhere in an 80–100 m² living room

Final research report, 21 December 2026. It covers hardware, acoustics, sensing, signal
processing and the AI side, and ends with options and a test plan.

**Labels:** **[S]** sourced and linked · **[M]** modelled here (scripts in Appendix C) ·
**[K]** general engineering knowledge, not looked up. Nothing has been tested in your room.

---

## 1. Conclusions

**The goal looks achievable in a quiet room. With the TV on it depends on one unproven
part: cancelling the TV's sound using a copy of its signal sent over Wi-Fi.** Test that
before building anything else.

**Recommended system**

| Unit | Contents | Job |
|---|---|---|
| Ceiling unit, middle of the room | Zynq-7020, 10 mics on a 24 cm pattern | Main microphone and all signal processing |
| 2 satellites near the seating | ESP32, 2 mics each | Raw audio over Wi-Fi, no processing |
| TV unit, hidden behind the TV | ESP32 on the optical output | Copy of the TV sound; also lowers the volume |
| Your Aqara FP2s | Already owned | Which seat is occupied |
| PC with a GPU, or cloud | Anywhere on the network | Speech recognition, AI agent, spoken reply |

**What decided it**

1. **Distance matters most.** Halving it gains 6 dB. No waveguide or better mic matches that.
2. **The TV is the main opponent.** It reaches the mics 10–22 dB louder than a relaxed voice.
3. **One ceiling unit is not enough.** Ten mics alone cover 62% of the floor; two satellites raise that to 82%, four to 100% [M].
4. **More mics help modestly.** Going from 10 to 16 gains 1.3 dB [M].
5. **Waveguides can't replace mics** at speech wavelengths in a slim unit.
6. **The Zynq-7020 is sufficient** for the audio work, but not for speech recognition or an LLM.
7. **Heavy noise removal can hurt recognition.** Give the recogniser lightly processed audio.
8. **Measuring your room pays off several times:** for beams, TV cancellation and training the recogniser.

---

## 2. Requirements

| Requirement | Consequence |
|---|---|
| 80–100 m² living room | Beyond the rated area of one commercial ceiling unit |
| Normal or relaxed voice | Mics within about 3–4 m, or strong directivity |
| Output for an AI voice agent | Optimise word accuracy, not pleasant sound |
| No cables between units | Wi-Fi satellites; each unit has local power only |
| Keep the Zynq-7020 unless there are concrete arguments | It does all signal processing |
| No processing or wake word on the ESP32 | It is a wireless microphone only |
| Extra mics and custom acoustics are fine | 10-mic ceiling plate |
| Several Aqara FP2s already owned | No extra radar needed |

**Mic count:** the recommended system uses 14 mics, so **nine more than your five**. With
8 in the ceiling it is seven more, and coverage drops from 82% to 78%.

---

## 3. The physics of the room

**Critical distance.** Beyond it, reverberation is louder than the direct voice. In the
modelled room (12.5 × 7.2 × 2.6 m, 90 m²) it is only 1.4 / 1.1 / 1.0 m for a
reverberation time of 0.4 / 0.6 / 0.8 s [M]. Almost every seat is beyond it.

**Level at a flush ceiling mic** [M] (0.6 s, 35 dBA room noise, INMP441):

| Voice, level at 1 m | Mic distance | Above room and mic noise | Relative to TV (65 dBA at 1 m) |
|---|---|---|---|
| Relaxed, 55 dBA | 1.5 m | +18 dB | −10 dB |
| Relaxed, 55 dBA | 2.5 m | +14 dB | −14 dB |
| Relaxed, 55 dBA | 4 m | +10 dB | −18 dB |
| Relaxed, 55 dBA | 6 m | +6 dB | −22 dB |
| Normal, 60 dBA | 4 m | +15 dB | −13 dB |
| Raised, 66 dBA | 4 m | +21 dB | −7 dB |

**What it takes with the TV on** (relaxed voice, 4 m from the ceiling unit):

| Step | Voice relative to TV |
|---|---|
| At the microphone | −18 dB |
| Echo cancellation, **target** of 20 dB (not yet measured) | +2 dB |
| Beamforming, about 8–9 dB at best | ~+10 dB |
| Lowering the TV by 10 dB when you start talking | ~+20 dB |

No single step is enough on its own.

**Furnishing.** Reducing reverberation from 0.8 to 0.4 s raises coverage of the
recommended system from 70% to 93% [M]. Rugs, curtains and soft furniture improve
everything at once.

---

## 4. Final options

Share of floor where the direct voice beats reverberation [M]:

| Option | RT60 0.4 s | 0.6 s | 0.8 s | Assessment |
|---|---|---|---|---|
| **A. 10 ceiling mics + 2 satellites** | 93% | **82%** | 70% | **Recommended** |
| A+. Same, 4 satellites | 100% | 100% | 94% | Upgrade if weak spots remain |
| A−. 8 ceiling mics + 2 satellites | 91% | 78% | 65% | Fewer mics, small loss |
| B. 16 ceiling mics, no satellites | 96% | 76% | 62% | Best single unit |
| 10 ceiling mics alone | 81% | 62% | 49% | First build stage of A |
| C. Zynq at the TV + 4 satellites | 73% | 59% | 52% | TV signal without Wi-Fi, but weak coverage |
| D. 4 satellites only | 66% | 56% | 49% | Too weak alone |
| E. Two or three reSpeaker XVF3800 units | – | – | – | Cheap baseline; not modelled |

- Satellites are assumed on open furniture, spread through the room. Covered ones do worse.
  Placed next to your actual seats, they do better than the floor average suggests.
- **C is the fallback** if Wi-Fi TV cancellation fails, or if there is no ceiling power.
  An earlier answer in this project said this would cover the room; the model does not
  support that.
- **Wired ceiling clusters are ruled out** by the no-cables requirement. Two wired 4-mic
  clusters modelled at 69%, below option A.

**Outside support for more than one pickup point**

- Sennheiser's [planning guide](https://www.sennheiser.com/globalassets/digizuite/40482-en-2023_01_teamconnect_ceiling_2_planning_guide_v2__en.pdf)
  recommends two of its 28-capsule ceiling units for 50–100 m² [S], though it also shows a
  100 m² example with one.
- On real dinner-party recordings, six arrays instead of one cut word error rate from
  58.1% to 46.5% ([Kanda et al.](https://ar5iv.labs.arxiv.org/html/1905.12230)) [S]. That
  merged 24 mics offline; choosing between sources will gain less.

---

## 5. Hardware

### 5.1 Ceiling unit

- **Shape:** a disc about 28 cm wide and 4 cm deep, like a flat lamp. Ideally at the
  existing light point, where power is already hidden.
- **Mic pattern:** 1 in the centre, 3 on a 9.6 cm circle, 6 on a 24 cm circle.
- **Flat plate with a bevelled edge, tight to the ceiling.** Flush mounting gains
  [3 dB for direct over diffuse sound](https://www.dpamicrophones.com/dict/boundary-layer-microphone/) [S].
  A 5–10 cm gap would instead cause a notch at 1.7–0.86 kHz [M].
- **Mic holes:** short (3–5 mm), identical, slightly flared, sealed with a gasket.
- **Wiring:** the INMP441 allows [two mics per data line](https://microcontroller-course.web.cern.ch/Project_Material/resources/INMP441.pdf) [S],
  so 10 mics need five data lines plus clock and word select.
- **Radio:** the Zynq has no Wi-Fi. Use a USB adapter under Linux, or an ESP32 over SPI [K].
- **Power:** use a certified enclosed supply, kept away from the mics, with ventilation.
  Mains work in the ceiling should follow local rules or be done by an electrician.

**How many mics?** With realistic mismatch (1 dB / 5°) [M]:

| Mics | Pattern | Directivity | Coverage alone | + 2 satellites |
|---|---|---|---|---|
| 5 | 24 cm | 6.8 dB | 42% | 72% |
| 8 | 24 cm | 7.9 dB | 54% | 78% |
| **10** | **24 cm** | **8.7 dB** | **62%** | **82%** |
| 10 | 32 cm | 8.9 dB | 64% | 82% |
| 16 | 10 cm | 8.5 dB | 59% | 80% |
| 16 | 24 cm | 10.0 dB | 76% | 87% |

Ten mics spread over 24 cm slightly beat 16 packed into 10 cm: **good layout does replace
mics.** A board with 16 positions and 10 fitted keeps the upgrade open, if those 10 form
a balanced pattern.

### 5.2 Satellites

At 1.5 m, a satellite hears relaxed speech about 8 dB better than a ceiling unit at 4 m [M].

| ESP32 does | Zynq does |
|---|---|
| Read 2 mics | Buffer 50–100 ms for Wi-Fi jitter [K] |
| Add sequence number and timestamp | Track clock drift and resample |
| Send raw 16 kHz / 24-bit, about 0.8 Mb/s | Cancel the TV, then beamform the pair |
| No gain control, noise reduction or wake word | Choose the best source per utterance |

- **They can't join the ceiling beamformer.** ESP-NOW sync jitter is
  [quoted at up to 100 µs](https://shuaiwen-cui.github.io/TinySHM/MEASUREMENT/WSN/notes/) [S],
  or 3.4 cm of sound travel: too coarse above about 1 kHz. An
  [ESP32-C6 array](https://arxiv.org/html/2506.19612v1) reached sub-microsecond sync, but
  with a second radio [S].
- **They need mains or USB power.** Constant streaming empties a 3,000 mAh battery in
  about a day [K]. A reading lamp or side table hides one well.
- **Alternatives:** a Raspberry Pi 5 with a mic array, if a unit must work on its own.

### 5.3 TV unit

**Optical is the best source:** a clean digital copy of every app and input [K].

- Chain: TV optical → S/PDIF receiver chip (such as WM8805 or DIR9001) → ESP32 → Wi-Fi.
  Stereo at 48 kHz / 16-bit is 1.5 Mb/s. The Zynq does the resampling.
- The ESP32 should run off the receiver's clock, so the audio follows the TV's timing.
- It can also send volume commands over infrared or HDMI-CEC.

| Check on your TV | Why |
|---|---|
| Output format set to PCM | Dolby or DTS can't be used directly |
| Optical stays active while the speakers play | Some TVs force a choice |
| Level fixed or following the volume | If fixed, the canceller must readjust after each change |
| Audio delay set to zero | The copy must arrive before the sound |
| Surround and "clear voice" modes off | They may alter the sound after the optical output |

**Exceptions:** with a soundbar or receiver on HDMI, use an eARC audio extractor instead.
Separate music speakers each need their own feed.

### 5.4 Aqara FP2 radar

Radar does not isolate a voice. It tells the Zynq **where people are**, so the beam is
ready before the first word, empty spots can be ignored, and the nearest unit is chosen.

| Route | Gives | Catch |
|---|---|---|
| **HomeKit zones** | Occupied zones, locally | No exact position. **Start here**, one zone per seat |
| [ESPHome firmware](https://github.com/hansihe/esphome_fp2/) | Live position, locally | Experimental; reflash needed |
| [Cloud add-on](https://github.com/pandatautau/ha-aqara-fp2-targets) | Live position | Sends positions through Aqara's cloud |

- Wall-mount them: ceiling mode [disables zone positioning](https://aqara.cn/us/product/presence-sensor-fp2/) [S].
  One covers up to 40 m², so plan two or three.
- The beam must be within about 10°, or 0.5 m at 3 m. At 20° off, 4 kHz drops by 15 dB [M].
  The zone picks the seat; the mics fine-tune.
- Use radar as a hint, never as a hard gate.

### 5.5 Microphones

| Part | SNR | Sensitivity tolerance | Status |
|---|---|---|---|
| INMP441 (yours) | 61 dBA | [±3 dB](https://microcontroller-course.web.cern.ch/Project_Material/resources/INMP441.pdf) | [Obsolete at Digi-Key](https://www.digikey.com/en/products/detail/tdk-invensense/INMP441ACEZ-R7/2606606) [S] |
| ICS-43434 | 65 dBA | Not checked | [End-of-life](https://invensense.tdk.com/en-us/products/ics-43434) [S] |
| TDK T5838 | 68 dBA | [±1 dB](https://invensense.tdk.com/products/T5838) | PDM, in production; [16-week standard lead time](https://www.digikey.ca/en/products/detail/tdk-invensense/MMICT5838-00-012/16903860) [S] |
| Infineon IM72D128V01 | 72 dBA | [1 dB](https://www.mouser.com/en/ProductDetail/Infineon-Technologies/IM72D128V01XTMA1?qs=Znm5pLBrcAIypkbBgAu9GQ%3D%3D) | [PDM, IP57](https://www.infineon.com/assets/row/public/documents/24/49/infineon-im72d128-datasheet-en.pdf); stock and price not found [S] |
| sensiBel SBM100B | 80 dBA | Not checked | [Optical MEMS](https://audioxpress.com/news/sensibel-nova-enables-high-resolution-acoustic-scanning-with-optical-mems-microphones); no public price found [S] |

**Gain over the INMP441, by room noise** [M] (microphone self-noise only):

| Room noise | 65 dBA mic | 68 dBA | 72 dBA | 80 dBA |
|---|---|---|---|---|
| 20 dBA | 3.4 dB | 5.6 dB | 7.9 dB | 9.9 dB |
| 25 dBA | 2.7 dB | 4.1 dB | 5.2 dB | 6.0 dB |
| 30 dBA | 1.6 dB | 2.2 dB | 2.7 dB | 3.0 dB |
| 35 dBA | 0.7 dB | 0.9 dB | 1.1 dB | 1.2 dB |
| 40 dBA | 0.2 dB | 0.3 dB | 0.4 dB | 0.4 dB |

- **Better mics help in a quiet room, not against the TV or echo.** Those arrive as
  sound, so every mic picks them up equally. Strong beamforming at low frequencies
  amplifies self-noise, so it benefits more than the table shows [K].
- **Tighter matching** gives the beamformer a better start. Still calibrate each mic after
  assembly, which also covers mounting differences.
- **For the prototype,** use INMP441s, all from one batch. **For the final ceiling board,**
  use the T5838 or IM72D128, all of one type. The Zynq does the PDM filtering.
- **For satellites,** PDM must be converted to PCM. Some ESP32 models do this in hardware;
  check the model, or stay with I2S mics [K].

### 5.6 Does the Zynq-7020 need replacing?

**No.** Estimated load at 16 kHz, stereo TV reference, before overheads [M]:

| Task | 10 + 2 satellites | 16 + 2 satellites |
|---|---|---|
| Echo cancellation | 230 | 329 |
| Localisation, 10 times a second | 185 | 493 |
| Beamforming, weights every 8 frames | 47 | 166 |
| FFT and resampling | 19 | 22 |
| **Total, million multiply-adds/s** | **~480** | **~1,010** |
| Share of capacity, 32-bit float | ~7% | ~15% |
| Dereverberation (WPE), optional extra | +1,340 | +3,420 |
| Share including WPE | ~28% | ~67% |

**Memory is the tighter limit.** Echo filters need about 1.8 MB and WPE about 6.6 MB, but
on-chip memory is only 0.6 MB, so both must stream from DDR. Leave WPE out at first.

**What does not fit:** Voxtral Realtime 4B needs about 2 GB at 4-bit, against the chip's
1 GB limit [K]. A 0.6B recogniser and any useful LLM are also out of reach. A small wake
word model in the FPGA is plausible, but not sized.

**Concrete reasons to upgrade later**

| Trigger | Then |
|---|---|
| Neural beamforming must run inside the ceiling unit | Kria K26: 1,248 DSPs, 4 GB memory, [KV260 kit listed at $249](https://www.amd.com/en/products/system-on-modules/kria/k26/kv260-vision-starter-kit.html) |
| WPE with 16 mics measurably exceeds memory bandwidth | Same |
| Everything, LLM included, must be in one box | GPU module, Zynq as audio input |

---

## 6. Waveguides and passive acoustics

Speech wavelengths run from 3.4 m to 4 cm. Palm-sized shapes act mainly above 2–4 kHz.

| Option | Finding | Verdict |
|---|---|---|
| Flush ceiling mounting | 3 dB net gain [S] | **Do** |
| Rugs, curtains, panels | 70% → 93% coverage [M] | **Do** |
| Horns, 8 cm mouth | About 2 dB, on one axis, under 0.5 dB up to 1 kHz [M]. A full circle needs about eight, 12+ cm deep | Skip |
| Small horns, 4 cm | About 0.5 dB [M] | Skip |
| Parabolic dish, 30 cm | At most ~9 dB at 1 kHz, one direction [M] | Skip |
| Tubes to pack mics tighter | Not needed; [the paper behind it](https://arxiv.org/html/2406.07663v1) concerns ultrasound and lost up to 15 dB [S] | Skip |
| Direction-coding printed part | [SonicSieve](https://arxiv.org/html/2504.10793v2): 2 mics matched a 5-mic array, using a neural network. No speech recognition results [S] | Later experiment, for satellites |
| Metamaterial lens | Research stage | Skip |

---

## 7. Signal processing

**Order:** capture → resample → echo cancellation → beamforming → source selection → two
outputs. Dereverberation can be added before beamforming later.

### 7.1 Cancelling the TV

The TV's signal is known, so its wall reflections can be subtracted too, within the
filter length of about 200–300 ms [K].

- **Clock drift is the main risk.** A 50 ppm difference slips one sample every 1.25 s [M].
  The correction must be slow and smooth.
- **Delay:** the ceiling mics must wait for the Wi-Fi copy, so the system runs 50–100 ms
  late [K]. That is acceptable here.
- **Starting point:** a partitioned adaptive filter in the FPGA, beginning from the
  measured TV response. Compare it with SpeexDSP, WebRTC AEC3 and
  [LocalVQE](https://github.com/localai-org/LocalVQE) (open source, runs on a PC).
- **The agent's own voice** needs the same treatment, or it will interrupt itself.
- **What remains:** speaker distortion, TV sound modes, other people, untapped devices.

**Extra protection against the TV**

| Measure | Note |
|---|---|
| Lower the TV when you address the assistant | Own idea; very effective, but the first word must still get through |
| Transcribe the TV too and remove its words | Own idea; costs a second recogniser stream |
| Play TV sound from a small speaker near the sofa | Lets the TV be quieter |
| Point a "deaf spot" at the TV | Only ~1 dB from 5 m [M]: most TV sound arrives via walls |

### 7.2 Beamforming

- **Superdirective or MVDR beams.** Simple delay-and-sum does almost nothing below 1 kHz
  at this size.
- **Beams per seat from measured responses** instead of angles, including early
  reflections ([rake receivers](https://arxiv.org/pdf/1407.5514)). **Best fit here.** A
  [2026 paper](https://arxiv.org/html/2605.21141v1) takes this further with a neural
  network that keeps the target and suppresses known interferers.
- **SRP-PHAT** to locate the talker. Stop adapting while someone speaks [K].
- **Position agreement** (own idea): accept speech only if the ceiling unit and a satellite
  point to the same seat. It needs no tight clock sync.
- **Looked at, not chosen:** [differential arrays](https://arxiv.org/html/2508.17607v1)
  (amplify mic noise; possible for satellites), vector sensors (no recent speech evidence
  found), neural beamformers (too heavy for the Zynq).

### 7.3 Measuring the room, "Trueplay for microphones"

[Trueplay](https://tech-blog.sonos.com/posts/trueplay-spectral-correction/) corrects a
speaker's tone; it does not cancel reflections. The same kind of measurement serves here for:

1. **Training the recogniser on your room.** Add your measured echo to clean speech and
   fine-tune. One study got [19% fewer word errors](https://eurasip.org/Proceedings/Eusipco/Eusipco2023/pdfs/0000071.pdf)
   than with random room echoes [S]. Modern recognisers may gain less.
2. **The beams per seat.**
3. **A head start for TV cancellation,** also as a hint for
   [a neural canceller](https://arxiv.org/pdf/2505.19480).

**Procedure:** play a sweep from a small speaker at mouth height at about 10 spots, then
one through the TV, recording every mic. Repeat after moving large furniture.

Your voice's own reflections can only be reduced, because the original sound is unknown.
[WPE](https://www.isca-archive.org/interspeech_2017/kinoshita17_interspeech.html) is the
established method; [room-aware neural versions](https://arxiv.org/pdf/2609.31041) are recent.

### 7.4 Cleaning audio for a machine

- Enhancement raised Whisper's error rate [from 8.8% to 25.8%](https://arxiv.org/pdf/2512.17562)
  at 10 dB SNR [S]. A [second study](https://arxiv.org/html/2603.04710v2) agrees.
- Isolation did help against **another voice**: 23.2% to 5.0% in
  [VoxLock's own test](https://arxiv.org/html/2610.40727v1) [S]. But it assumes you are the
  loudest, earliest talker, which fails with a TV on.
- Commercial tools (Krisp, ai-coustics) publish conflicting benchmarks. I found no
  far-field test of any of them.

**So create two outputs:** a lightly processed one for speech recognition, and a heavily
cleaned one for the wake word and for detecting when you start and stop talking.

---

## 8. The AI side

| Stage | Options | Starting choice |
|---|---|---|
| Wake word | openWakeWord, microWakeWord, Porcupine | openWakeWord on the PC, custom-trained; pretrained models are reported as non-commercial |
| Speech detection | Silero VAD | Silero |
| End of turn | Smart Turn v3, LiveKit detector | Test both; published results conflict |
| Recognition | [Voxtral Realtime 4B](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602), Nemotron 0.6B, Moonshine v2, or cloud | Voxtral Realtime: open, 13 languages including Dutch; a third-party page suggests a 16 GB GPU |
| Speech-to-speech | OpenAI Realtime, Gemini Live, PersonaPlex, Moshi | Later comparison |

- **Keep a wake word, plus a short follow-up window.** Without one,
  [a vendor's own test](https://arxiv.org/html/2604.08412) shows 7.8% false triggers with
  the TV on, or 3.4% at a stricter setting [S].
- **Avoid double cleaning.** OpenAI has a [`far_field` noise setting](https://developers.openai.com/api/reference/resources/realtime/client-events);
  compare it with it switched off.
- **Gemini Live** can [stay silent for speech not aimed at it](https://ai.google.dev/gemini-api/docs/live-guide) (preview).
- **Let one place decide who answers,** so units don't respond twice.

---

## 9. Unconventional ideas

| Idea | Evidence | Verdict |
|---|---|---|
| Measured beams per seat | Section 7.2 | **Include** |
| TV volume control | Own idea | **Include** |
| Position agreement | Own idea | **Include** |
| Subtracting the TV's words | Own idea | Second stage |
| Raw mics into a language model | [PhaseCoder](https://arxiv.org/pdf/2601.21124v1), 2026 | Watch |
| Sound bubble: keep voices by distance | [Headphones, 49 dB average](https://www.washington.edu/news/2024/11/14/ai-headphones-sound-bubble-noise-cancelling/) | Interesting for satellites |
| Self-placing mics, mute zones | [Acoustic swarms](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10514314/) | Copy the mute zone |
| Facing the assistant instead of a wake word | [User study](https://dl.ifip.org/IFIP-LNCS-11748/hal-02553897) | Later |
| **Radar that senses speech** | [Wavoice](https://cse.buffalo.edu/~wenyaoxu/papers/journal/xu-tosn2024.pdf): under 1% character errors at 7 m, but only for 40 fixed commands. [RadioSES](https://ar5iv.labs.arxiv.org/html/2204.07092): benefit halves by 1 m | Possible second project: a TV-proof wake word. Needs a raw-data radar, not an FP2 |
| Ultrasound sensing the mouth | [UltraSE](https://samsonsjarkal.github.io/KeSun/files/mobicom21_UltraSE.pdf): 20 cm. [MERL](https://www.merl.com/publications/docs/TR2007-106.pdf): 60 cm | Skip |
| Ultrasound "sound spotlight" for replies | [Weak bass, distortion](https://etheses.whiterose.ac.uk/id/eprint/37658/1/Mei_208004165_Thesis_Revised.pdf); cats, and possibly dogs, can hear 40 kHz | Optional extra |
| Laser or event camera | [Research](https://arxiv.org/pdf/2507.03273) | Not for a home |
| Whisper wearable | [NasoVoce](https://arxiv.org/html/2603.10324) | Only if hands-free is dropped |

---

## 10. Plan

Each step can stop the project before the next one costs money.

| Step | Do | Continue if |
|---|---|---|
| 1. Room | Sweeps at ~10 spots and from the TV; measure noise | RT60 under ~0.6 s; otherwise add furnishing first |
| 2. **TV cancellation** | One ESP32 on the optical output, a few mics on the Zynq, processing offline on a PC | At least 15–20 dB of TV sound removed, steady for an hour |
| 3. Recordings | 10-mic plate at the ceiling, two satellites, relaxed speech, TV off and on, one XVF3800 alongside | Option A clearly beats the XVF3800 in word errors |
| 4. Zynq | Move capture, resampling, cancellation and beams into the FPGA | Matches the PC result |
| 5. Agent | Wake word, recognition, follow-up window, TV volume, FP2 zones | Works in daily use |
| 6. Extras | More satellites, recogniser training, WPE, printed parts | Only if word errors improve |

**If step 2 fails:** move the Zynq next to the TV (option C), or mute the TV on the wake word.

**Suggested targets** (my proposals, not published standards): relaxed speech at every
seat, at most 10% word errors with the TV off and 20% with it on.

### Parts to get

| Part | Quantity | For |
|---|---|---|
| INMP441, same batch | 9 more (7 for the 8-mic version), plus spares | Ceiling and satellites |
| ESP32 boards | 3, plus 1 if used as the Zynq's radio | Satellites, TV unit |
| Optical receiver and S/PDIF chip or module | 1 | TV unit |
| USB Wi-Fi adapter | 1, unless an ESP32 is the radio | Zynq |
| reSpeaker XVF3800 | 1 | Comparison |

For step 2 you only need one ESP32, the optical parts and mics you already have.

---

## 11. Open questions

1. Is there mains power near the middle of the ceiling?
2. Which TV is it, and does sound come from the TV, a soundbar or a receiver?
3. Do you mostly talk from fixed seats or while walking? Walking favours four satellites
   and FP2 positions.
4. How many FP2s cover the living room?
5. Local recognition on a GPU, or cloud? The original plan said fully offline.
6. Which languages will you speak to it?

---

## 12. Limits of this report

- The coverage model is statistical. It ignores furniture, early reflections and head
  direction. Use it to compare options, not to predict accuracy.
- "Coverage" means direct voice louder than reverberation. It is not the same as
  understood speech; recognition can also work below that line.
- The Zynq figures count arithmetic. They are not a working FPGA design.
- Many sources are recent preprints or vendors testing their own products. Some were read
  as search summaries, not in full.
- I found no public test of this exact case. Steps 2 and 3 are there to fill that gap.

---

## Appendix A. Corrections to the earlier documents

These files have not been edited: `plan-voice-assistant.md`, `exploration-far-field-voice.md`.

| Existing text | Problem |
|---|---|
| Plan: one unit, 400–600 sq ft | That is 37–56 m², about half your room |
| Plan: exactly 5 mics, no multi-array | Replaced by 10 + 2 × 2 |
| Plan: playback and AEC loopback out of scope | Both are essential |
| Plan: recognition on the Zynq | Capable models don't fit |
| Exploration §1: four INMP441s per line | The datasheet allows two |
| §2: "~929 GMACs" | [276](https://ranger.uta.edu/~jlosh/Xilinx/Zynq-7000_SoC_Overview.pdf), for symmetric filters |
| §2, §11: DoA plus GSC exceeds the DSPs | Only if fully parallel; one DSP can do thousands of operations per audio sample |
| §6.1: waveguides for wide aperture and tight spacing | The paper covers ultrasound and shrinks the aperture |
| §6.2: dish gain 8 / 15 / 20 dB | Ideal limits are about 3 / 9 / 12 dB |
| §6.3: horns help most at low frequencies | The reverse |
| §6.4: small baffle gives 6 dB at low frequencies | A 25 cm baffle fades below ~900 Hz |
| §6.6: HyBeam proves mechanical plus electronic | [It](https://arxiv.org/html/2510.22637v1) mixes raw and beamformed signals; nothing mechanical |
| §7: 5–6 cm spacing is fine to 4 kHz | Half a wavelength at 4 kHz is 4.3 cm |

## Appendix B. Ready-made products

| Product | Note |
|---|---|
| [reSpeaker XVF3800](https://www.xmos.com/documentation/XM-014888-PC/html/modules/fwk_xvf/doc/datasheet/03_audio_pipeline.html) | 4 mics, echo cancellation, 0.3–5 m; about $60 per the earlier survey. Best cheap baseline |
| Home Assistant Voice PE, Satellite1 | Easier; [only anecdotal comparisons](https://community.home-assistant.io/t/voice-satellite-comparison-ha-voice-pe-vs-futureproofhomes-satellite1-vs-seeed-respeaker-xvf3800/1026509) found |
| [miniDSP UMA-16](https://www.soundimports.eu/en/minidsp-uma-16-usb-mic-array.html) | 16 raw USB channels, about €370; useful for development |
| Shure MXA920 | [Over 100 mics, 9 × 9 m default](https://www.shure.com/en-US/insights/understanding-the-mxa920-and-mxa925-ceiling-array-microphones-a-technical-deep-dive); price not found |
| Sennheiser TeamConnect Ceiling 2 | 28 capsules, exclusion zones; price not found |

## Appendix C. Calculations

- `scripts/final_options_model.py`: options in section 4, Zynq load in 5.6
- `scripts/array_size_model.py`: mic counts, pattern sizes, horns
- `scripts/room_acoustics_model.py`: critical distance, voice levels, earlier wired layouts

All need Python with numpy; `array_size_model.py` also needs scipy.
