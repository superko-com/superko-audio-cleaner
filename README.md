# Superko Audio Cleaner

[English](#english) · [Česky](#česky)

## Česky

Superko Audio Cleaner 5.5.0 lokálně zeslabuje nádechy mezi slovy i odstavci. Podporuje českou a anglickou řeč, WAV a MP3, přetažení souborů, dávky, porovnání přehrávek a export. Přepis pomáhá chránit řeč. Nepřesné zarovnání může poškodit koncovky a některé nádechy mohou zůstat.

### Nový notebook a aktualizace

Doporučujeme Ubuntu Desktop 22.04 x86-64, pro delší nahrávky 16 GB RAM, několik GB volného místa a prostor pro pracovní WAV. Samostatná grafická karta není potřeba. Ubuntu 24.04 zatím není ověřené. Instalace vyžaduje internet a oprávnění sudo.

1. Zavři Cleaner. Z [GitHubu](https://github.com/superko-com/superko-audio-cleaner/raw/2efcd43ca5652c0e8509f47ea8797c0c183def06/Superko-Audio-Cleaner-5.5.0-Install.sh) stáhni Superko-Audio-Cleaner-5.5.0-Install.sh.
2. Ve složce se souborem otevři terminál a jako běžný uživatel spusť následující příkaz.

       bash Superko-Audio-Cleaner-5.5.0-Install.sh

3. Po dokončení spusť Superko Audio Cleaner z nabídky aplikací.

Alternativně rozbal ZIP a v rozbalené složce spusť bash install.sh nebo pro aktualizaci bash update.sh. Předchozí verzi nepotřebuješ. Skript přes apt doinstaluje GTK a FFmpeg. Při čisté instalaci získá Micromambu 2.10.0, prostředí s MFA 3.4.5 a Kalpy 0.10.6, český slovník a model 3.3.0 a anglický slovník a model 3.1.0. Stávající kompatibilní prostředí superko-v4 znovu použije. Nastavení V5 zůstává zachováno.

### Zpracování a kontrola

Verze 5.5.0 umožňuje prodloužení pauzy i při slabém šumu. Zkontroluj počet upravených pauz a poslechem ověř jejich umístění.

Vyber soubor, vlož nebo načti přesný přepis a zvol jazyk. Odstavce odděl prázdným řádkem. Bez prázdných řádků se každý neprázdný řádek počítá jako odstavec. V dávce použij pro každé audio stejně pojmenovaný TXT v UTF-8.

Zvol Gentle, Standard, Aggressive nebo Custom. Word protection chrání okraje slov, Minimum pause určuje minimální pauzu, Reduction útlum a Fade přechod. In-sentence breath reduction zapíná doplňkové čištění uvnitř vět. Keep original pauses zachová časování. Po vypnutí nastav délku pauzy od 1 do 10 sekund po 0,1 s. Výchozí délka je 3 s. Nejisté úpravy může aplikace vynechat.

Spusť Process audio, porovnej výsledek s originálem a exportuj pod novým názvem. Pro další úpravy zvol WAV. MP3 je ztrátový formát.

### Potíže a návrat k záloze

- Při chybě stahování zkontroluj disk a připojení ke GitHubu, Ubuntu, micro.mamba.pm a conda.anaconda.org. Při neshodě kontrolních součtů ponech existující modely a prověř jejich verzi.
- Pokud chybí ikona, spusť ~/.local/share/superko-audio-cleaner-v5/start a zkontroluj ~/Superko-Audio-Cleaner/logs/gui.log. Při potížích s přehráváním ověř ffplay.
- Pokud selže zarovnání, zkontroluj jazyk, přepis a pořadí vět. Pokud chybí koncovky, zvyš ochranu slov nebo vypni doplňkové čištění a začni z originálu. Logy mohou obsahovat soukromý text a cesty.
- Instalátor spouští 18 testů. Pro návrat zavři aplikaci, odlož aktuální instalaci stranou a obnov složku previous-installation z příslušné zálohy ~/Superko-backup-* do ~/.local/share/superko-audio-cleaner-v5, pokud záloha tuto složku obsahuje. Systémové balíčky a modely se obnovují zvlášť.

## English

Free, open-source, offline breath reduction software for AI voiceovers, podcasts, audiobooks, meditation recordings and professional narration.

Superko Audio Cleaner uses transcript-guided forced alignment to reduce unwanted breathing sounds and background noise between spoken words while helping preserve the original voice, pronunciation and timing.

Designed for content creators working with ElevenLabs and other text-to-speech platforms.

## Version 5.5.0

Paragraph extensions can use low-level background noise. Check the adjusted pause count and listen for misplaced pauses.

**In-sentence breath reduction** is enabled by default for new settings. It checks short gaps inside paragraphs for breath-like sounds. Switch it off to disable this extra processing inside sentences. The setting also applies to batch jobs.

For gaps up to 1.15 seconds, the new mode limits attenuation to 22 dB and uses a separate protection margin of 25 ms or Word protection minus 55 ms, whichever is greater. It skips uncertain boundaries. Listen to word endings before exporting. Some breaths may remain.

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

Use Ubuntu Desktop 22.04 x86-64 with sudo access, internet for setup and several GB free plus space for temporary WAV files. 16 GB RAM is recommended for long recordings. No dedicated GPU is needed. Ubuntu 24.04 has not been validated.

Download Superko-Audio-Cleaner-5.5.0-Install.sh from [GitHub](https://github.com/superko-com/superko-audio-cleaner/raw/2efcd43ca5652c0e8509f47ea8797c0c183def06/Superko-Audio-Cleaner-5.5.0-Install.sh). Open a terminal in the download folder. For both new installations and updates close the app, then run as a normal user.

    bash Superko-Audio-Cleaner-5.5.0-Install.sh

Alternatively extract the project ZIP and run bash install.sh or bash update.sh in the extracted folder. All three commands run the same installer. No earlier version is needed. Open Superko Audio Cleaner from Applications.

The script installs GTK, FFmpeg and system dependencies through apt. New installations use Micromamba 2.10.0, the pinned linux-64.lock environment including MFA 3.4.5 and Kalpy 0.10.6, and the Czech 3.3.0 and English 3.1.0 MFA dictionaries and acoustic models. Existing Micromamba and compatible superko-v4 environments are reused. The installer stops on conflicting model hashes. Keep existing models until you have checked which other programs use them.

### Troubleshooting

If downloads fail, check disk space and access to Ubuntu mirrors, micro.mamba.pm, conda.anaconda.org and GitHub. Retry after restoring connectivity. For a failed launch, run ~/.local/share/superko-audio-cleaner-v5/start and check ~/Superko-Audio-Cleaner/logs/gui.log. For alignment errors verify the language, exact transcript and audio order. For clipped endings disable in-sentence reduction or increase Word protection and compare again from the original. Check ffplay availability for playback problems.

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

Run `~/.local/bin/micromamba run -n superko-v4 python test_audio.py` from the source directory. The installer runs the same 18 tests. It prints a backup directory under ~/Superko-backup-*. To roll back, close the app, retain the current directory separately and copy previous-installation back to ~/.local/share/superko-audio-cleaner-v5 if present. V5 settings are left in place. System packages and models are managed separately.

Developed by Superko.
