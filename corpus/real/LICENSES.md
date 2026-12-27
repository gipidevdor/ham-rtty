# Real recordings: sources and licences

## Recording credits and changes

The [acceptance inventory](../real.json) uses four complete message blocks
from the [distributed recordings](../free/LICENSES.md). The licence terms,
author credits, disclaimers and previous transformations linked there apply
to the excerpts here. No endorsement is implied.

* Weather 1, 2 and 3 derive respectively from the France daytime, France
  afternoon and UK morning captures of DWD Hamburg weather radio by
  **NIL HEARD / Reception Log**, under [CC BY 4.0](../free/CC-BY-4.0.txt).
  Each contains the station identification, frequencies and following test
  sequence, including the initial carriage returns and line feed.
* Amateur 1 derives from the contest reception by **Bryce835**, under
  [CC0 1.0](../free/CC0-1.0.txt). The author describes reception during
  “this weekend” in the [source description](https://freesound.org/people/Bryce835/sounds/608805/)
  published Tuesday, 2021-11-16. The likely capture window is November 13–14.
  The exact date and time are unknown. The source bytes used were the public
  HQ MP3 preview. Its hash identifies the download, not the uploaded WAV.
  The excerpt covers one complete exchange between changes of transmitter.

Each derivative is a contiguous slice of the corresponding 8 kHz, mono,
16-bit little-endian PCM file. No samples were filtered or replaced. Sample
indexes are zero-based, with the end excluded.

| File | Parent in corpus/free | Start | End | Mark / space (Hz) |
| --- | --- | --- | --- | --- |
| [weather-1.wav](weather-1.wav) | dwd-france-day.wav | 32714 | 224714 | 1275 / 1725 |
| [weather-2.wav](weather-2.wav) | dwd-france-afternoon.wav | 1500 | 193500 | 1333 / 1783 |
| [weather-3.wav](weather-3.wav) | dwd-uk-morning.wav | 22402 | 214402 | 1275 / 1725 |
| [amateur-1.wav](amateur-1.wav) | amateur-contest.wav | 63570 | 121650 | 1470 / 1640 |

To reproduce the files, use Python 3's wave module. Open the parent for reading,
call setpos(start_sample), then readframes(sample_count). Write these frames
to a new WAV with the parent's parameters via setparams and writeframes.
The [parent inventory](../free.json) records the source conversion commands.
The acceptance inventory includes hashes of the downloaded bytes, parent WAV
and final WAV, plus the published original WAV hashes for the weather captures.

## Independent transcript review

The four boundaries follow radio message framing. We reviewed the samples
before measuring Ham::RTTY against the references. The field references are
signal annotations, independent of both the library and the exploratory
decoder text. They are estimates of what was sent, without transmitter logs.

To reproduce the signal review, use 160 samples per bit for DWD and 176 for
amateur. Starting at sample zero in each derivative, advance by 7.5 bits per
frame. For each of the start, five data and first stop bits, project the
137 samples centred on the bit onto the two complex sinusoids in the table.
For a bit centred at sample c, use samples c−68 through c+68 inclusive.
Compare squared magnitudes. Mark is one, space is zero. Check the start
for zero and stop for one. Read the five data bits least significant first
using ITA2, retaining the letter/figure shifts as state and all spaces, CR
and LF in the text. Frame numbers below start at zero.

The three independent broadcasts repeat the same 160-frame station block.
The first capture gives all 160 frames with valid framing. A second
projection used Hann windows of 140 samples (c−70 through c+69). We compared the repeated
identification, frequency list and 32 RY pairs across captures. The following
decisions account for fading and interference.

* Weather 2 has framing errors at 141 and 144 and a shift at 143 with the
  rectangular window. The second projection resolves 141 and 144. Frame
  143 is inferred as R from the other two captures and the alternating
  pattern on both sides. The Hann reading also differs at frame 4, where
  the rectangular reading and the other two captures support C. At frame
  140 the same comparison supports R over the Hann reading J.
* Weather 3 gives U, NULL and LF at 73, 78 and 112 respectively. The other
  captures and the Hann reading support K, space and R. The Hann projection
  has weak framing at 73 and reads T at 74. The rectangular reading and
  both other recordings support H at 74.
* Amateur 1 contains 44 frames. A second measurement at 1464/1634 Hz with
  151-sample rectangular windows starting from frame origin 63560 in the
  parent gives the same data words. The initial letter shift precedes the
  space and CR LF. The exchange retains both spaces before the final CR LF.

These clips test particular messages and reception conditions. Other parts
of the parent recordings include partial frames and overlapping stations.
The reference text, including control characters, is in the inventory.
The [verification record](../../docs/verification.md) reports error counts.

The code's Artistic 2.0 licence grants no rights to third-party radio recordings.
Do not insert a downloaded or WebSDR capture whose licence is unclear.

## Source review, 2026-10-27

- [Commons RTTY.ogg](https://commons.wikimedia.org/wiki/File:RTTY.ogg) has a
  public-domain dedication, but its description identifies gMFSK-generated
  audio. It cannot satisfy the off-air requirement.
- [benj500's RTTY.wav](https://freesound.org/people/benj500/sounds/369476/)
  is described as a DX394 shortwave reception under CC0. It is a candidate,
  not an admitted fixture: signal parameters, independent transcript and an
  exact reviewed derivative/hash have not been established here.
- [W6IWI RTTY audio](https://w6iwi.org/rtty/audio/) includes an explicitly
  described WebSDR reception. No per-file redistribution licence was verified
  in this review, so no recording from that page is distributed.

A licence-qualified source alone does not supply a measured transcript or
prove the requested baud/shift. Do not replace the four required slots with
synthetic audio or claim CER before independently annotating and measuring it.
