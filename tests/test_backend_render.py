import io
import json
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import AsyncMock, patch

from fastapi.testclient import TestClient
from starlette.datastructures import UploadFile

import main


class BackendRenderTests(unittest.TestCase):
    def test_quality_aspect_presets(self):
        self.assertEqual(main.ASPECT_SIZES["1080p"]["9:16"], (1080, 1920))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["16:9"], (1920, 1080))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["4:5"], (1080, 1350))

    def test_ass_timestamp_and_text_sanitizing(self):
        self.assertEqual(main._ass_time(61.239), "0:01:01.24")
        cleaned = main._ass_text("سلام {AVHA}\\test")
        self.assertNotIn("{", cleaned)
        self.assertNotIn("}", cleaned)
        self.assertIn("سلام", cleaned)

    def test_active_word_ass_keeps_phrase_and_highlights_current_word(self):
        with tempfile.TemporaryDirectory(prefix="avha-ass-test-") as temp_dir:
            ass_path = Path(temp_dir) / "active.ass"
            main._build_ass_file(
                ass_path, 720, 1280, 2.0, 0.0,
                [
                    {"text": "سلام", "start": 0.0, "end": 0.5},
                    {"text": "دوستان", "start": 0.5, "end": 1.0},
                    {"text": "عزیز", "start": 1.0, "end": 1.5},
                ],
                24, "سفید", "نیمه‌شفاف", 0.8, 0.0, "پیش‌فرض",
                "برجسته‌سازی کلمه فعال", "",
            )
            content = ass_path.read_text(encoding="utf-8")
            self.assertIn(r"{\c&H0055ADD6&}سلام{\c}", content)
            self.assertIn(r"{\c&H0055ADD6&}دوستان{\c}", content)
            self.assertIn("عزیز", content)

    def test_upload_helper_enforces_size_limit_and_removes_partial_file(self):
        async def run_case():
            with tempfile.TemporaryDirectory(prefix="avha-upload-test-") as temp_dir:
                destination = Path(temp_dir) / "too-large.mp4"
                upload = UploadFile(file=io.BytesIO(b"12345"), filename="video.mp4")
                with self.assertRaises(Exception) as caught:
                    await main._save_upload(upload, destination, max_bytes=4)
                self.assertEqual(getattr(caught.exception, "status_code", None), 413)
                self.assertFalse(destination.exists())
                await upload.close()
        import asyncio
        asyncio.run(run_case())

    def test_upload_helper_rejects_empty_file_and_removes_destination(self):
        async def run_case():
            with tempfile.TemporaryDirectory(prefix="avha-empty-upload-test-") as temp_dir:
                destination = Path(temp_dir) / "empty.mp4"
                upload = UploadFile(file=io.BytesIO(b""), filename="empty.mp4")
                with self.assertRaises(Exception) as caught:
                    await main._save_upload(upload, destination, max_bytes=1024)
                self.assertEqual(getattr(caught.exception, "status_code", None), 400)
                self.assertFalse(destination.exists())
                await upload.close()
        import asyncio
        asyncio.run(run_case())

    def test_tts_rejects_empty_or_oversized_text_and_unknown_voice(self):
        client = TestClient(main.app)
        self.assertEqual(client.post("/tts", json={"text": "   "}).status_code, 400)
        self.assertEqual(client.post("/tts", json={"text": "سلام" * 10001}).status_code, 413)
        self.assertEqual(client.post("/tts", json={"text": "سلام", "voice": "unknown"}).status_code, 400)

    def test_correct_api_preserves_protected_brand_terms(self):
        client = TestClient(main.app)
        transcript = "کناف هاشمی اجرای سقف کاذب را انجام می‌دهد."
        protected_text, _ = main.protect_terms(transcript)
        ai_result = json.dumps({
            "corrected_text": protected_text,
            "uncertain_words": [],
        }, ensure_ascii=False)
        with patch.object(main, "groq_chat", new=AsyncMock(return_value=ai_result)):
            response = client.post("/correct", json={"transcript": transcript})
        self.assertEqual(response.status_code, 200, response.text)
        self.assertEqual(response.json()["corrected_text"], transcript)

    def test_correct_api_allows_repeated_protected_terms(self):
        client = TestClient(main.app)
        transcript = "کناف، کناف، سقف کاذب در اصفهان."
        protected_text, protected = main.protect_terms(transcript)
        # Simulate the model making a punctuation correction while preserving
        # every protected token occurrence.
        ai_result = json.dumps({
            "corrected_text": protected_text.replace("،", "؛"),
            "uncertain_words": [],
        }, ensure_ascii=False)
        with patch.object(main, "protect_terms", return_value=(protected_text, protected)), \
             patch.object(main, "groq_chat", new=AsyncMock(return_value=ai_result)):
            response = client.post("/correct", json={"transcript": transcript})
        self.assertEqual(response.status_code, 200, response.text)
        self.assertEqual(response.json()["corrected_text"], "کناف؛ کناف؛ سقف کاذب در اصفهان.")
        self.assertTrue(main.validate_protected_terms(protected_text, protected))

    def test_transcribe_api_returns_word_timestamps(self):
        client = TestClient(main.app)
        with tempfile.TemporaryDirectory(prefix="avha-transcribe-test-") as temp_dir:
            previous_base = main.BASE
            main.BASE = Path(temp_dir)
            try:
                result = {
                    "text": "سلام AVHA",
                    "words": [
                        {"text": "سلام", "start": 0.0, "end": 0.45},
                        {"text": "AVHA", "start": 0.5, "end": 0.9},
                    ],
                    "confidence": 0.99,
                    "language": "fa",
                    "provider": "deepgram",
                    "model": "nova-3",
                }
                async def fake_extract_audio(_video_path, wav_path):
                    wav_path.write_bytes(b"mock-wav-data")

                with patch.object(main, "extract_audio", new=AsyncMock(side_effect=fake_extract_audio)), \
                     patch.object(main, "transcribe_deepgram", new=AsyncMock(return_value=result)):
                    response = client.post(
                        "/transcribe",
                        files={"video": ("sample.mp4", b"test-video-bytes", "video/mp4")},
                    )
                self.assertEqual(response.status_code, 200, response.text)
                self.assertEqual(response.json()["words"][1]["text"], "AVHA")
                self.assertAlmostEqual(response.json()["words"][0]["end"], 0.45)
                self.assertEqual(list(Path(temp_dir).iterdir()), [])
            finally:
                main.BASE = previous_base

    def test_subtitle_mapping_after_cut(self):
        mapped = main._map_subtitles_to_cuts(
            [
                {"text": "ابتدا", "start": 0.2, "end": 0.8},
                {"text": "حذف", "start": 1.1, "end": 1.4},
                {"text": "انتها", "start": 1.6, "end": 2.0},
            ],
            [(0.0, 1.0), (1.5, 2.2)],
        )
        self.assertEqual([item["text"] for item in mapped], ["ابتدا", "انتها"])
        self.assertAlmostEqual(mapped[1]["start"], 1.1, delta=0.001)

    def test_health_and_content_api_with_mocked_ai(self):
        client = TestClient(main.app)
        health = client.get("/health")
        self.assertEqual(health.status_code, 200)
        self.assertEqual(health.json()["version"], main.VERSION)

        ai_result = json.dumps({
            "topic": "آموزش کناف",
            "idea": "نمایش یک نکته اجرایی",
            "caption": "کیفیت در اجرا مهم است.",
            "hashtags": ["#کناف", "#اصفهان"],
        }, ensure_ascii=False)
        mocked = AsyncMock(return_value=ai_result)
        with patch.object(main, "groq_chat", mocked):
            response = client.post("/content", json={
                "transcript": "امروز درباره اجرای کناف صحبت می‌کنیم.",
                "business": "کناف هاشمی",
                "tone": "رسمی",
            })
        self.assertEqual(response.status_code, 200, response.text)
        self.assertEqual(response.json()["content"]["topic"], "آموزش کناف")
        self.assertIn("لحن موردنظر: رسمی", mocked.await_args.args[0])

    def test_render_endpoint_with_music_and_persian_subtitles(self):
        ffmpeg = main.imageio_ffmpeg.get_ffmpeg_exe()
        with tempfile.TemporaryDirectory(prefix="avha-render-test-") as temp_dir:
            temp = Path(temp_dir)
            video_path = temp / "source.mp4"
            music_path = temp / "music.wav"
            voice_path = temp / "voice.wav"
            subprocess.run(
                [ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                 "-f", "lavfi", "-i", "testsrc2=size=320x240:rate=24:duration=2.5",
                 "-f", "lavfi", "-i", "sine=frequency=440:duration=2.5",
                 "-shortest", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", str(video_path)],
                check=True,
            )
            subprocess.run(
                [ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                 "-f", "lavfi", "-i", "sine=frequency=220:duration=2",
                 "-c:a", "aac", str(music_path)],
                check=True,
            )
            subprocess.run(
                [ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                 "-f", "lavfi", "-i", "sine=frequency=660:duration=2",
                 "-c:a", "aac", str(voice_path)],
                check=True,
            )
            previous_base = main.BASE
            main.BASE = temp
            try:
                client = TestClient(main.app)
                with video_path.open("rb") as video, music_path.open("rb") as music, voice_path.open("rb") as voice:
                    response = client.post(
                        "/render",
                        files={
                            "video": ("source.mp4", video, "video/mp4"),
                            "music": ("music.wav", music, "audio/wav"),
                            "voice_track": ("voice.wav", voice, "audio/wav"),
                        },
                        data={
                            "start_seconds": "0.25",
                            "end_seconds": "2.25",
                            "cut_ranges_json": "[[1.0,1.3]]",
                            "aspect_ratio": "9:16",
                            "quality": "720p",
                            "music_volume": "0.3",
                            "voice_volume": "0.7",
                            "original_volume": "0.8",
                            "subtitles_json": json.dumps([
                                {"text": "سلام", "start": 0.3, "end": 0.9},
                                {"text": "AVHA", "start": 1.0, "end": 1.7},
                            ], ensure_ascii=False),
                            "subtitle_font_size": "24",
                            "subtitle_color": "طلایی",
                            "subtitle_background": "نیمه‌شفاف",
                            "subtitle_vertical_position": "0.75",
                            "subtitle_animation": "برجسته‌سازی کلمه فعال",
                            "text_overlay": "خروجی آزمایشی",
                        },
                    )
                self.assertEqual(response.status_code, 200, response.text[:1000])
                self.assertEqual(response.headers.get("content-type"), "video/mp4")
                self.assertGreater(len(response.content), 10_000)
                self.assertIn(b"ftyp", response.content[:32])
                output_path = temp / "rendered.mp4"
                output_path.write_bytes(response.content)
                probe = subprocess.run(
                    ["/usr/bin/ffprobe", "-v", "error", "-show_entries", "format=duration:stream=width,height,codec_name", "-of", "json", str(output_path)],
                    capture_output=True, text=True, check=True,
                )
                probe_data = json.loads(probe.stdout)
                self.assertAlmostEqual(float(probe_data["format"]["duration"]), 1.7, delta=0.15)
                video_stream = next(stream for stream in probe_data["streams"] if stream.get("codec_name") == "h264")
                self.assertEqual((video_stream["width"], video_stream["height"]), (720, 1280))
            finally:
                main.BASE = previous_base


if __name__ == "__main__":
    unittest.main()
