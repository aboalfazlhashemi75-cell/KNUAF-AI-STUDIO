# AVHA AI Studio

AVHA is a Persian-first Flutter video and AI content studio with separate Personal and Work spaces.

## Included in this snapshot

- Workspace-first startup: Personal or Work must be selected before the application tools are shown.
- Separate clip, audio and export folders for each workspace, with legacy folder compatibility.
- Persian speech transcription with word timing when returned by the speech provider.
- Editable transcript, optional AI correction and explicit approval before AI content generation.
- Persian content ideas, captions and hashtags with workspace context and selectable writing tone.
- Persian text-to-speech (Farid/Dilara), audio library playback, save and delete.
- Project sidecar autosave for saved projects and restoration of subtitle/audio/edit settings.
- Separate final MP4 export folders for Personal and Work, a combined export library, and Android share-sheet support for sending exported videos to other apps.
- Editor foundation with preview, playback, seekable timeline ruler, trim, split, range deletion/undo, music/narration mixing, subtitle and text layers.
- Server-side MP4 export with hard subtitles, cut-range handling, audio mixing, 9:16 / 16:9 / 1:1 / 4:5 aspect ratios and 720p / 1080p / 2K / 4K presets.

## Build and verification

The GitHub Actions workflow runs Python checks and render integration tests, then installs Flutter, runs `flutter analyze` and `flutter test`, and builds a release Android APK. The application package name stays `knuaf_ai_studio`; the Android organization stays `com.knuafhashemi` to minimize risk to existing installs.

The Flutter SDK was not available in the editing runtime, so `flutter pub get`, the Dart analyzer, Flutter widget tests and Android build could not be executed here. The GitHub Actions workflow must complete successfully before the APK is treated as build-verified. A physical Android test is also required before release.

## Backend deployment

Deploy `main.py`, `requirements.txt` and `Dockerfile` to the AVHA FastAPI service before using MP4 export. The new `/render` endpoint is part of backend version 0.7.0. The mobile app still uses the configured default API host `https://knuaf-ai-studio.fastapicloud.dev`.

Set `DEEPGRAM_API_KEY` and `GROQ_API_KEY` as secret environment variables in the backend deployment. Never paste these keys into Flutter source, a public GitHub repository, or this ZIP.

## Scope limitations

This is a functional first editor foundation, not a complete professional NLE. The current timeline supports seeking, trim ranges, split markers, segment removal/undo, one music track, one narration track, subtitles and an overlay. Frame thumbnails, waveform rendering, drag-to-reorder clips/tracks, transitions, filters, keyframes and multiple independent music/narration layers remain future work. Instagram publishing, scheduling and analytics require official Meta API authorization and are not included here.

See `CODE_REVIEW_NOTES.md` for the detailed test record and remaining release checks.
