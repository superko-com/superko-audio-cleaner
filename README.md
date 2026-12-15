# Superko Audio Cleaner

Free, open-source, offline breath reduction software for AI voiceovers, podcasts, audiobooks, meditation recordings and professional narration.

Superko Audio Cleaner uses transcript-guided forced alignment to reduce unwanted breathing sounds and background noise between spoken words while helping preserve the original voice, pronunciation and timing.

Designed for content creators working with ElevenLabs and other text-to-speech platforms.

## Version 5.3.0

Keep the original pacing or set paragraph pauses from 1 to 10 seconds in 0.1-second steps. The cleaner compares two alignments and skips uncertain edits. [Release notes](CHANGELOG.md)

## Key Features

- Free and open-source software
- Automatic transcript-guided breath reduction
- Fully local audio processing
- Czech and English language models
- Native GTK desktop interface for Linux
- MP3 and WAV support
- Batch audio processing
- Original and cleaned audio comparison
- Adjustable pause attenuation settings
- Gentle, Standard and Aggressive profiles
- No subscription or API key required

## Who Is It For?

- YouTube content creators
- ElevenLabs users
- AI voiceover producers
- Podcast creators
- Audiobook producers
- Meditation and affirmation creators
- Professional narrators
- Audio editors

## How It Works

Unlike conventional frequency-based noise reduction tools, Superko Audio Cleaner uses Montreal Forced Aligner (MFA) to align spoken words with the original transcript.

The application identifies gaps between words and reduces unwanted sounds within those intervals, with configurable speech protection and smooth audio transitions.

## Installation

Target platforms: Ubuntu 22.04 and 24.04, x86-64.

Ubuntu 22.04 has been tested. Ubuntu 24.04 requires further validation.

Download and extract the release archive, open a terminal inside the extracted directory and run:

    bash install.sh

Existing V5 users with MFA 3.4.x in the default superko-v4 environment can close the application and update using:

    bash update.sh

Launch Superko Audio Cleaner from your application menu.

Internet access and sudo permissions are required during installation. Review the installation scripts before running them.

## Usage

1. Select an MP3 or WAV audio file.
2. Paste the exact spoken transcript.
3. Select Czech or English.
4. Choose a processing profile.
5. Keep original pauses or uncheck that option and choose a duration (default 3 seconds). Click Process audio.
6. Compare the original and cleaned recordings.
7. Export the processed audio.

Separate paragraphs with blank lines. If the transcript contains no blank lines, each nonempty line counts as a paragraph. Use matching audio and UTF-8 TXT filenames for batch mode. Choose a new output filename. WAV preserves the decoded samples outside edited regions. MP3 encoding is lossy.

Open **Logs** to review skipped boundaries. Local diagnostics may contain transcripts and file paths. Read [PRIVACY.md](PRIVACY.md) before sharing logs.

## Privacy

Audio processing takes place locally on your computer. Your recordings and transcripts are not uploaded to a cloud processing service by the application.

Internet access is required to download dependencies and language models during installation.

## Limitations

The cleaner shortens near-digital silence in a temporary analysis copy and maps alignment times back to the source. It uses acoustic checks to detect isolated breath-like sounds. Some breaths may remain. If two usable alignments cannot be obtained, processing stops without exporting.

Incorrect transcripts or inaccurate alignment may affect speech. Breaths immediately adjacent to spoken words may remain. Playback comparison is approximate.

Multi-hour alignment can require significant memory and disk space. Full multi-hour alignment and Ubuntu 24.04 need further testing.

## About Superko and Juperko

Superko Audio Cleaner was developed for the audio production workflow behind Superko and Juperko, independent digital platforms dedicated to meditation, affirmations, personal development and spiritual exploration.

### Official Websites

- [Superko - Czech astrology, tarot, numerology and spiritual guidance](https://www.superko.com)
- [Juperko - English astrology, tarot, numerology and spiritual guidance](https://www.juperko.com)

### Official YouTube Channels

- [Superko - Czech affirmations, guided meditations and relaxation](https://www.youtube.com/@Superko-com)
- [Juperko - English affirmations, subliminals and meditation](https://www.youtube.com/@juperko)

## Dependencies and Credits

Superko Audio Cleaner uses:

- Montreal Forced Aligner
- GTK 3 and PyGObject
- FFmpeg
- Micromamba
- NumPy
- SoundFile
- Praatio

Dependencies and language models are downloaded separately and are subject to their respective licenses.

See THIRD_PARTY_NOTICES.md for additional information.

## License

The original application code is released under the MIT License.

Third-party dependencies and language models retain their respective licenses. The complete version-specific dependency license audit is pending.

## Tests and rollback

Run `~/.local/bin/micromamba run -n superko-v4 python test_audio.py` from the source directory. The installer runs the same 15 tests. It prints a backup directory and a restore command for application files and settings. System packages and models are managed separately.

Developed by Superko.
