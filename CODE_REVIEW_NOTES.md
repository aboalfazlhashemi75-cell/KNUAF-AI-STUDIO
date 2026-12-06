# AVHA – build preparation review

## Implemented in this project snapshot

### Flutter application
- Persian UI strings restored to valid UTF-8; app is RTL.
- First launch shows only the Personal / Work workspace selector. App tools and navigation appear only after a workspace is selected.
- Personal and Work clips, audio and exports use separate `AVHA/.../شخصی` and `AVHA/.../کاری` folders. Legacy encoded folders are still read for compatibility.
- Project sidecar files persist transcript approval, word timings, subtitle appearance and position, trim points, split/deletion ranges, overlay text, audio tracks and volume levels.
- Transcript correction remains an explicit review step; AI content generation requires the transcript approval flag.
- AI captions, ideas and hashtags include workspace context and a selected tone.
- Persian TTS supports Farid and Dilara voices; generated audio has library preview, save and delete controls.
- Editor includes video preview, play/pause, scrubber, draggable ruler seek/playhead, trim in/out, split points, segment deletion/undo, music and narration tracks, volume controls, overlay text, subtitle layers, output ratios and resolution presets.
- Export posts the video, selected audio layers, cut ranges, subtitle cues and style settings to the backend `/render` endpoint and stores the resulting MP4 in the selected workspace's export folder.
- Export library now lists final MP4 files, keeps Personal/Work filtering, and can share or delete an export. Sharing uses the Android system share sheet and avoids loading the entire video into RAM.
- Subtitle preview and final burn-in support word-by-word, letter-by-letter, single-block and active-word highlighting.

### FastAPI backend
- Version 0.7.0.
- Speech transcription returns word-level start/end timestamps when Deepgram provides them; video upload and WAV transfer are streamed with size guards to limit RAM use.
- Content generation accepts tone and business/personal brand context.
- Render endpoint trims and joins selected ranges, scales/crops to 9:16, 16:9, 1:1 or 4:5, burns Persian subtitles and mixes the original audio, music and narration.
- Uploads are written to disk in bounded chunks with size limits; temporary render/TTS/transcription files are cleaned up.
- TTS rejects empty or excessively long text. API keys remain environment variables and are not embedded in source.

## Tests executed in this environment
- `python -m py_compile main.py` — passed.
- `python -m unittest discover -s tests -p 'test_*.py' -v` — 12 tests passed, including repeated protected business terms in transcript correction.
- Render integration test creates a short sample MP4, attaches two audio tracks, burns Persian subtitles, trims and removes a segment, then checks the final MP4 codec, duration and 720x1280 dimensions.
- Additional tests cover `/health`, mocked `/content`, mocked `/correct` with protected brand terms, `/transcribe` word timestamps, active-word ASS markup, timeline subtitle remapping, ASS sanitizing and output presets.
- `pubspec.yaml` and GitHub Actions workflow parse as YAML. The workflow manifest-permission script was executed against a fixture and verified to insert INTERNET permission inside the `<manifest>` root exactly once. Dart source UTF-8, Persian mojibake markers and lexical delimiter balance were checked.

## Checks still required before release
- Flutter/Dart SDK is not installed in this runtime. Therefore `flutter pub get`, `flutter analyze`, `flutter test` and Android APK compilation were **not** executed here. The GitHub Actions workflow now performs these checks and builds an APK after the project is committed/pushed.
- No physical Android device test was performed.
- No live Deepgram, Groq or Edge TTS request was made by the offline automated test suite.
- The backend update must be deployed to the configured AVHA API host before app export can call `/render`; the currently deployed server may still be on an older version.

## Intentionally not claimed as complete
- This is a functional first editor foundation, not a full InShot/Premiere replacement. It does not yet include frame-thumbnail generation, arbitrary track reordering, multiple music/narration layers, transitions, filters, keyframe animation or detailed per-clip effect controls.
- Instagram publishing/scheduling and account analytics require a separate official Meta API authorization and backend integration; they are not included in this snapshot.
- Commercial release requires the GitHub workflow, backend deployment, API security/rate controls and physical-device regression tests to pass.
