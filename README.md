# Superko Audio Cleaner

Free, open-source, offline breath reduction software for AI voiceovers, podcasts, audiobooks, meditation recordings and professional narration.

Superko Audio Cleaner uses transcript-guided forced alignment to reduce unwanted breathing sounds and background noise between spoken words while helping preserve the original voice, pronunciation and timing.

Designed for content creators working with ElevenLabs and other text-to-speech platforms.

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

Existing V5 users can update using:

    bash update.sh

Launch Superko Audio Cleaner from your application menu.

Internet access and sudo permissions are required during installation. Review the installation scripts before running them.

## Usage

1. Select an MP3 or WAV audio file.
2. Paste the exact spoken transcript.
3. Select Czech or English.
4. Choose a processing profile.
5. Click Process audio.
6. Compare the original and cleaned recordings.
7. Export the processed audio.

Batch mode supports matching audio and TXT filenames.

## Privacy

Audio processing takes place locally on your computer. Your recordings and transcripts are not uploaded to a cloud processing service by the application.

Internet access is required to download dependencies and language models during installation.

## Limitations

The application attenuates aligned pauses rather than individually classifying breathing sounds.

Incorrect transcripts or inaccurate alignment may affect speech. Breaths immediately adjacent to spoken words may remain. Playback comparison is approximate.

English processing and Ubuntu 24.04 require further validation.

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

## Project Status

Version 5.2.0.

### Improved long audio support

Version 5.2.0 improves MFA alignment by increasing the alignment beam to 100 and retry beam to 400.

Successfully tested with a 45-minute Czech voiceover recording. Longer recordings may require additional processing time and memory. Recordings exceeding 45 minutes have not yet been validated with this update.

Bug reports, suggestions and contributions are welcome.

---

Developed by Superko.
