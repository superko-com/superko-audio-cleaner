# Changelog

## v5.5.0 - 2026-12-28

- Extend paragraph pauses in quiet background noise and check alternate timing for very short gaps.
- Protect voiced regions during attenuation. Show the adjusted and requested pause counts.
- Add three tests for quiet noise, pitched sound and stereo audio.

## v5.4.0 - 2026-12-15

- Add optional in-sentence breath reduction for Czech and English recordings, including batches.
- Check both word alignments, the sound envelope, periodicity and high-frequency energy before reducing a short gap.
- Preserve paragraph timing controls and the option to use the 5.3 processing rules.
- Keep V5 settings and back up existing application files.
- Expand the test suite to 18 tests.

## v5.3.0 - 2026-12-15

- Keep original timing or adjust paragraph pauses in single files and batches.
- Improve alignment on recordings with long digital silence using a temporary analysis copy and two alignment checks.
- Reduce isolated breath sounds while protecting uncertain word boundaries.
- Add persistent diagnostics, safer export handling, settings migration, backups and 15 automated tests.

## v5.2.0 - 2026-12-14

- Improved MFA alignment for long audio recordings.
- Increased alignment beam from 10 to 100.
- Increased retry beam from 40 to 400.
- Successfully tested with a 45-minute Czech voiceover.
- Preserved existing GUI and audio processing features.
- Long recordings may require additional processing time and memory.

## 5.1.0 RC
- Native GTK interface, custom icon, About & Credits links and release documentation.
