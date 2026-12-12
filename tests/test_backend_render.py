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
        self.assertEqual(main.VERSION, "0.9.0")
        self.assertEqual(main.ASPECT_SIZES["1080p"]["9:16"], (1080, 1920))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["16:9"], (1920, 1080))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["4:5"], (1080, 1350))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["3:4"], (810, 1080))
        self.assertEqual(main.ASPECT_SIZES["1080p"]["21:9"], (1920, 824))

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

    def test_subtitle_visual_effect_tags(self):
        bottom = main._subtitle_effect_tags("ورود از پایین", 360, 900, 720, 1280)
        left = main._subtitle_effect_tags("ورود از چپ", 360, 900, 720, 1280)
        right = main._subtitle_effect_tags("ورود از راست", 360, 900, 720, 1280)
        fade = main._subtitle_effect_tags("محو تدریجی", 360, 900, 720, 1280)
        glow = main._subtitle_effect_tags("درخشش طلایی", 360, 900, 720, 1280)
        pop = main._subtitle_effect_tags("پرش نرم", 360, 900, 720, 1280)
        self.assertIn(r"\move(", bottom)
        self.assertIn(r"\move(", left)
        self.assertIn(r"\move(", right)
        self.assertIn(r"\fad(", fade)
        self.assertIn(r"\blur", glow)
        self.assertIn(r"\t(", pop)

    def test_ass_file_applies_selected_visual_effect(self):
        with tempfile.TemporaryDirectory(prefix="avha-ass-effect-test-") as temp_dir:
            ass_path = Path(temp_dir) / "effect.ass"
            main._build_ass_file(
                ass_path, 720, 1280, 2.0, 0.0,
                [{"text": "سلام", "start": 0.0, "end": 1.0}],
                24, "سفید", "نیمه‌شفاف", 0.8, 0.0, "پیش‌فرض",
                "کلمه‌به‌کلمه", "", subtitle_effect="ورود از پایین",
            )
            content = ass_path.read_text(encoding="utf-8")
            self.assertIn(r"\move(", content)
            self.assertIn("سلام", content)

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

    def test_tehrani_colloquial_normalization_is_conservative(self):
        source = "سلام، می‌خواهم برای شما متن را بخوانم. می‌توانید کمک کنید؟"
        result = main.to_tehrani_colloquial(source)
        self.assertIn("می‌خوام", result)
        self.assertIn("واسه شما", result)
        self.assertIn("متن رو", result)
        self.assertIn("می‌تونید", result)

    def test_tts_applies_voice_profile_style_and_tehrani_text_mode(self):
        client = TestClient(main.app)
        with tempfile.TemporaryDirectory(prefix="avha-tts-profile-test-") as temp_dir:
            previous_base = main.BASE
            main.BASE = Path(temp_dir)
            captured = {}

            class FakeCommunicate:
                def __init__(self, text, voice, **kwargs):
                    captured.update({"text": text, "voice": voice, **kwargs})

                async def save(self, destination):
                    Path(destination).write_bytes(b"mock-mp3-data")

            fake_edge_tts = type("FakeEdgeTTS", (), {"Communicate": FakeCommunicate})
            try:
                with patch.object(main, "edge_tts", fake_edge_tts):
                    response = client.post("/tts", json={
                        "text": "سلام، می‌خواهم برای شما متن را بخوانم.",
                        "voice": "fa-IR-FaridNeural",
                        "voice_tone": "deep",
                        "speech_style": "advertising",
                        "accent": "tehrani",
                        "rate_adjustment": 3,
                        "pitch_adjustment": 2,
                    })
                self.assertEqual(response.status_code, 200, response.text)
                self.assertEqual(response.content, b"mock-mp3-data")
                self.assertIn("می‌خوام", captured["text"])
                self.assertIn("واسه شما", captured["text"])
                self.assertEqual(captured["voice"], "fa-IR-FaridNeural")
                self.assertEqual(captured["rate"], "+11%")
                self.assertEqual(captured["pitch"], "-5Hz")
                self.assertEqual(captured["volume"], "+4%")
            finally:
                main.BASE = previous_base

    def test_tts_rejects_unknown_style_tone_and_accent(self):
        client = TestClient(main.app)
        base = {"text": "سلام"}
        self.assertEqual(client.post("/tts", json={**base, "speech_style": "dramatic_unknown"}).status_code, 400)
        self.assertEqual(client.post("/tts", json={**base, "voice_tone": "robotic_unknown"}).status_code, 400)
        self.assertEqual(client.post("/tts", json={**base, "accent": "unknown"}).status_code, 400)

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

    def test_text_overlay_layers_map_to_output_timeline_after_cuts(self):
        mapped = main._map_text_overlays_to_cuts(
            [
                {"text": "عنوان", "start": 1.0, "end": 8.0, "x": 0.1, "y": -0.5},
                {"text": "نام پروژه", "start": 9.0, "end": 12.0, "x": 0.0, "y": 0.3},
            ],
            [(0.0, 5.0), (7.0, 12.0)],
        )
        self.assertEqual(len(mapped), 3)
        self.assertEqual((mapped[0]["start"], mapped[0]["end"]), (1.0, 5.0))
        self.assertEqual((mapped[1]["start"], mapped[1]["end"]), (5.0, 6.0))
        self.assertEqual((mapped[2]["start"], mapped[2]["end"]), (7.0, 10.0))

    def test_ass_file_renders_multiple_independent_text_overlay_layers(self):
        with tempfile.TemporaryDirectory(prefix="avha-text-layer-test-") as temp_dir:
            ass_path = Path(temp_dir) / "layers.ass"
            main._build_ass_file(
                ass_path, 720, 1280, 5.0, 0.0, [],
                24, "سفید", "نیمه‌شفاف", 0.8, 0.0, "پیش‌فرض",
                "کلمه‌به‌کلمه", "", "بدون افکت",
                text_overlays=[
                    {"text": "عنوان اول", "start": 0.5, "end": 2.0, "x": -0.4, "y": -0.6,
                     "fontSize": 34, "color": "طلایی", "background": "پررنگ",
                     "effect": "ورود از بالا", "fontFamily": "پیش‌فرض", "bold": True},
                    {"text": "عنوان دوم", "start": 2.5, "end": 4.5, "x": 0.4, "y": 0.5,
                     "fontSize": 20, "color": "آبی", "background": "بدون پس‌زمینه",
                     "effect": "محو تدریجی", "fontFamily": "serif", "bold": False},
                ],
            )
            content = ass_path.read_text(encoding="utf-8")
            self.assertIn("عنوان اول", content)
            self.assertIn("عنوان دوم", content)
            self.assertIn(r"\fs34", content)
            self.assertIn(r"\fs20", content)
            self.assertIn(r"\move(", content)
            self.assertIn(r"\fad(", content)
            self.assertIn("0:00:00.50", content)
            self.assertIn("0:00:02.50", content)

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

    def test_render_rejects_manual_crop_outside_source_frame(self):
        client = TestClient(main.app)
        response = client.post(
            "/render",
            files={"video": ("source.mp4", b"not-a-video", "video/mp4")},
            data={
                "start_seconds": "0",
                "end_seconds": "1",
                "crop_x": "0.8",
                "crop_y": "0.0",
                "crop_width": "0.5",
                "crop_height": "1.0",
            },
        )
        self.assertEqual(response.status_code, 400)
        self.assertIn("crop", response.text.lower())

    def test_render_rejects_invalid_selective_hsl_values(self):
        client = TestClient(main.app)
        invalid_channel = client.post(
            "/render",
            files={"video": ("source.mp4", b"not-a-video", "video/mp4")},
            data={"hsl_adjustments_json": json.dumps({"قرمز": {"hue": 181, "saturation": 0, "lightness": 0}}, ensure_ascii=False)},
        )
        self.assertEqual(invalid_channel.status_code, 400)
        self.assertIn("HSL", invalid_channel.text)

        unknown_channel = client.post(
            "/render",
            files={"video": ("source.mp4", b"not-a-video", "video/mp4")},
            data={"hsl_adjustments_json": json.dumps({"زمردی": {"hue": 0, "saturation": 0, "lightness": 0}}, ensure_ascii=False)},
        )
        self.assertEqual(unknown_channel.status_code, 400)
        self.assertIn("HSL", unknown_channel.text)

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
                            "aspect_ratio": "3:4",
                            "quality": "720p",
                            "canvas_mode": "fit",
                            "canvas_background": "خاکستری",
                            "filter_preset": "معماری لوکس",
                            "filter_strength": "0.75",
                            "brightness": "0.08",
                            "exposure": "0.25",
                            "contrast": "1.1",
                            "highlights": "0.15",
                            "shadows": "-0.1",
                            "whites": "0.05",
                            "blacks": "-0.05",
                            "gamma": "1.05",
                            "saturation": "0.9",
                            "vibrance": "0.12",
                            "warmth": "0.15",
                            "tint": "0.08",
                            "hue": "5",
                            "sharpness": "0.25",
                            "clarity": "0.1",
                            "dehaze": "0.1",
                            "denoise": "0.15",
                            "grain": "0.03",
                            "fade": "0.02",
                            "shadow_wheel": "0.06",
                            "midtone_wheel": "0.02",
                            "highlight_wheel": "-0.03",
                            "curve_points_json": "[[0,0],[0.25,0.22],[0.5,0.55],[0.75,0.82],[1,1]]",
                            "red_curve_points_json": "[[0,0],[0.25,0.20],[0.5,0.52],[0.75,0.85],[1,1]]",
                            "green_curve_points_json": "[[0,0],[0.25,0.27],[0.5,0.50],[0.75,0.78],[1,1]]",
                            "blue_curve_points_json": "[[0,0],[0.25,0.30],[0.5,0.48],[0.75,0.80],[1,1]]",
                            "hsl_adjustments_json": json.dumps({
                                "قرمز": {"hue": 4, "saturation": 0.08, "lightness": 0.02},
                                "نارنجی": {"hue": -3, "saturation": 0.04, "lightness": 0.01},
                                "آبی": {"hue": -6, "saturation": 0.12, "lightness": -0.02},
                            }, ensure_ascii=False),
                            "crop_rotation": "90",
                            "crop_flip_horizontal": "true",
                            "vignette": "true",
                            "crop_x": "0.05",
                            "crop_y": "0.05",
                            "crop_width": "0.9",
                            "crop_height": "0.9",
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
                            "subtitle_effect": "ورود از پایین",
                            "text_overlay": "",
                            "text_overlays_json": json.dumps([
                                {"text": "عنوان آزمایشی", "start": 0.3, "end": 1.1,
                                 "x": -0.25, "y": -0.55, "fontSize": 30,
                                 "color": "طلایی", "background": "پررنگ",
                                 "effect": "ورود از پایین", "fontFamily": "پیش‌فرض", "bold": True},
                                {"text": "نام پروژه", "start": 1.2, "end": 2.0,
                                 "x": 0.2, "y": 0.35, "fontSize": 21,
                                 "color": "آبی", "background": "بدون پس‌زمینه",
                                 "effect": "محو تدریجی", "fontFamily": "serif", "bold": False},
                            ], ensure_ascii=False),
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
                self.assertEqual((video_stream["width"], video_stream["height"]), (720, 960))
            finally:
                main.BASE = previous_base


if __name__ == "__main__":
    unittest.main()
