import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const AvhaApp());

const gold = Color(0xFFD6AD55);
const bg = Color(0xFF101014);
const panel = Color(0xFF1B1B24);
const blue = Color(0xFF477BFF);
const purple = Color(0xFF8957E5);

class SubtitleCue {
  const SubtitleCue({required this.text, required this.start, required this.end});
  final String text;
  final double start;
  final double end;

  Map<String, dynamic> toJson() => {'text': text, 'start': start, 'end': end};

  factory SubtitleCue.fromJson(Map<String, dynamic> json) => SubtitleCue(
        text: (json['text'] ?? '').toString(),
        start: (json['start'] as num?)?.toDouble() ?? 0,
        end: (json['end'] as num?)?.toDouble() ?? 0,
      );
}

class EditRange {
  const EditRange({required this.start, required this.end});
  final double start;
  final double end;
  Map<String, double> toJson() => {'start': start, 'end': end};
  factory EditRange.fromJson(Map<String, dynamic> json) => EditRange(
        start: (json['start'] as num?)?.toDouble() ?? 0,
        end: (json['end'] as num?)?.toDouble() ?? 0,
      );
}

const String apiBaseUrl = String.fromEnvironment(
  'KNUAF_API_URL',
  defaultValue: 'https://knuaf-ai-studio.fastapicloud.dev',
);

class AvhaApp extends StatelessWidget {
  const AvhaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AVHA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
          surface: panel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bg,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
      ),
      home: const AvhaHome(),
    );
  }
}

class AvhaHome extends StatefulWidget {
  const AvhaHome({super.key});

  @override
  State<AvhaHome> createState() => _AvhaHomeState();
}

class _AvhaHomeState extends State<AvhaHome> with WidgetsBindingObserver {
  int tab = 0;
  String workspace = 'شخصی';
  bool workspaceSelected = false;

  File? videoFile;
  File? activeProjectClip;
  Timer? projectAutosaveTimer;
  bool projectSaving = false;
  VideoPlayerController? videoController;
  bool busy = false;
  String status = 'برای شروع، یک ویدئو انتخاب کنید.';

  String transcript = '';
  bool transcriptApproved = false;
  double subtitleFontSize = 22;
  double subtitleVerticalPosition = 0.82;
  double subtitleHorizontalPosition = 0.0;
  String subtitleColorChoice = 'سفید';
  String subtitleBackgroundChoice = 'نیمه‌شفاف';
  String subtitleAnimation = 'کلمه‌به‌کلمه';
  String subtitleFontFamily = 'پیش‌فرض';

  Color get subtitleColor {
    switch (subtitleColorChoice) {
      case 'طلایی': return gold;
      case 'زرد': return Colors.yellow;
      case 'آبی': return Colors.lightBlueAccent;
      case 'مشکی': return Colors.black;
      default: return Colors.white;
    }
  }

  String get subtitleSample {
    final clean = transcript.trim();
    if (clean.isEmpty) return '';
    if (subtitleAnimation == 'یک‌جا') {
      return clean.length > 72 ? '${clean.substring(0, 72)}…' : clean;
    }
    final c = videoController;
    final position = c?.value.position.inMilliseconds.toDouble() ?? currentPositionSeconds * 1000;
    final seconds = position / 1000.0;
    final current = subtitleCues.where((cue) => seconds >= cue.start && seconds <= cue.end).toList();
    if (current.isEmpty) {
      if (subtitleAnimation == 'یک‌جا' || subtitleCues.isEmpty) {
        final firstLine = clean.split(RegExp(r'[.!؟?\n]')).first.trim();
        return firstLine.length > 72 ? '${firstLine.substring(0, 72)}…' : firstLine;
      }
      return '';
    }
    final text = current.map((cue) => cue.text).join(' ').trim();
    if (subtitleAnimation == 'حرف‌به‌حرف' && current.length == 1) {
      final cue = current.first;
      final duration = (cue.end - cue.start).clamp(0.01, 100000.0).toDouble();
      final progress = ((seconds - cue.start) / duration).clamp(0.0, 1.0).toDouble();
      final chars = cue.text.characters.toList();
      final visible = (chars.length * progress).ceil().clamp(1, chars.length).toInt();
      return chars.take(visible).join();
    }
    return text.length > 72 ? '${text.substring(0, 72)}…' : text;
  }

  InlineSpan subtitlePreviewSpan() {
    if (subtitleAnimation == 'برجسته‌سازی کلمه فعال' && subtitleCues.isNotEmpty) {
      final seconds = (videoController?.value.position.inMilliseconds ??
              (currentPositionSeconds * 1000).round()) /
          1000.0;
      final activeIndex = subtitleCues.indexWhere(
        (cue) => seconds >= cue.start && seconds <= cue.end,
      );
      if (activeIndex >= 0) {
        var first = activeIndex;
        var last = activeIndex;
        var phraseLength = subtitleCues[activeIndex].text.length;
        while (first > 0 && activeIndex - first < 6) {
          final gap = subtitleCues[first].start - subtitleCues[first - 1].end;
          if (gap > 0.55) break;
          first--;
        }
        while (last + 1 < subtitleCues.length && last - first < 6) {
          final gap = subtitleCues[last + 1].start - subtitleCues[last].end;
          final nextLength = subtitleCues[last + 1].text.length;
          if (gap > 0.55 || phraseLength + nextLength > 72) break;
          phraseLength += nextLength;
          last++;
        }
        return TextSpan(
          children: [
            for (var index = first; index <= last; index++)
              TextSpan(
                text: '${subtitleCues[index].text}${index == last ? '' : ' '}',
                style: TextStyle(
                  color: index == activeIndex ? gold : subtitleColor,
                  fontWeight: index == activeIndex ? FontWeight.w900 : FontWeight.bold,
                ),
              ),
          ],
        );
      }
    }
    return TextSpan(
      text: subtitleSample,
      style: TextStyle(
        color: subtitleColor,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  String ideas = '';
  String caption = '';
  String topic = '';
  String hashtags = '';
  String voiceResult = '';
  String voiceFilePath = '';
  List<File> voiceLibrary = [];
  List<File> clipsLibrary = [];
  List<File> exportsLibrary = [];
  String clipsFilter = 'همه';
  bool showAllProjects = false;
  File? musicFile;
  File? voiceTrackFile;
  double musicVolume = 0.35;
  double voiceTrackVolume = 1.0;
  double originalVolume = 1.0;
  List<double> splitPoints = [];
  List<EditRange> removedRanges = [];
  double trimStartSeconds = 0;
  double trimEndSeconds = 0;
  double currentPositionSeconds = 0;
  double timelineZoom = 1.0;
  List<SubtitleCue> subtitleCues = [];
  final TextEditingController overlayTextController = TextEditingController();
  final AudioPlayer voiceAudioPlayer = AudioPlayer();
  StreamSubscription<void>? voiceCompleteSubscription;
  String currentlyPlayingVoice = '';
  String lastExportedPath = '';
  String lastExportedWorkspace = '';

  // New files use readable Persian folder names. Legacy names remain readable
  // so files created by older AVHA versions are not lost.
  String _workspaceFolder(String value) => value == 'کاری' ? 'کاری' : 'شخصی';

  String _legacyWorkspaceFolder(String value) => String.fromCharCodes(
        value == 'کاری'
            ? [218, 169, 216, 167, 216, 177, 219, 338]
            : [216, 180, 216, 174, 216, 181, 219, 338],
      );

  String _normalizeSavedSubtitleOption(String value, String kind) {
    final legacy = <String, Map<String, String>>{
      'color': {
        String.fromCharCodes([216, 179, 217, 129, 219, 338, 216, 175]): 'سفید',
        String.fromCharCodes([216, 183, 217, 8222, 216, 167, 219, 338, 219, 338]): 'طلایی',
        String.fromCharCodes([216, 178, 216, 177, 216, 175]): 'زرد',
        String.fromCharCodes([216, 162, 216, 168, 219, 338]): 'آبی',
        String.fromCharCodes([217, 8230, 216, 180, 218, 169, 219, 338]): 'مشکی',
      },
      'background': {
        String.fromCharCodes([217, 8224, 219, 338, 217, 8230, 217, 8225, 226, 8364, 338, 216, 180, 217, 129, 216, 167, 217, 129]): 'نیمه‌شفاف',
        String.fromCharCodes([217, 190, 216, 177, 216, 177, 217, 8224, 218, 175]): 'پررنگ',
        String.fromCharCodes([216, 168, 216, 175, 217, 710, 217, 8224, 32, 217, 190, 216, 179, 226, 8364, 338, 216, 178, 217, 8230, 219, 338, 217, 8224, 217, 8225]): 'بدون پس‌زمینه',
      },
      'animation': {
        String.fromCharCodes([218, 169, 217, 8222, 217, 8230, 217, 8225, 226, 8364, 338, 216, 168, 217, 8225, 226, 8364, 338, 218, 169, 217, 8222, 217, 8230, 217, 8225]): 'کلمه‌به‌کلمه',
      },
      'font': {
        String.fromCharCodes([217, 190, 219, 338, 216, 180, 226, 8364, 338, 217, 129, 216, 177, 216, 182]): 'پیش‌فرض',
      },
    };
    return legacy[kind]?[value] ?? value;
  }
  String selectedVoice = 'fa-IR-FaridNeural';

  final voiceController = TextEditingController();
  final transcriptController = TextEditingController();

  // Local preferences. Login and password are intentionally not included.
  bool autoSave = true;
  String outputQuality = '1080p';
  String aspectRatio = '9:16';
  String aiTone = 'دوستانه';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    voiceCompleteSubscription = voiceAudioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => currentlyPlayingVoice = '');
    });
    loadClipsLibrary();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_flushProjectAutosave());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    projectAutosaveTimer?.cancel();
    if (activeProjectClip != null) {
      unawaited(_flushProjectAutosave());
    }
    videoController?.dispose();
    voiceController.dispose();
    transcriptController.dispose();
    overlayTextController.dispose();
    unawaited(voiceCompleteSubscription?.cancel() ?? Future<void>.value());
    // Plugin teardown can be unavailable in widget tests; do not leak an
    // asynchronous MissingPluginException during disposal.
    unawaited(voiceAudioPlayer.dispose().catchError((_) {}));
    super.dispose();
  }

  String responseText(http.Response response) =>
      utf8.decode(response.bodyBytes, allowMalformed: true);

  Map<String, dynamic> decodeJson(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map) throw Exception('پاسخ سرور معتبر نیست.');
    return Map<String, dynamic>.from(decoded);
  }

  void _onVideoValueChanged() {
    final controller = videoController;
    if (!mounted || controller == null || !controller.value.isInitialized) return;
    final position = controller.value.position.inMilliseconds / 1000.0;
    if (controller.value.isPlaying && trimEndSeconds > trimStartSeconds &&
        position >= trimEndSeconds && trimEndSeconds > 0) {
      controller.pause();
      controller.seekTo(Duration(milliseconds: (trimStartSeconds * 1000).round()));
      setState(() => currentPositionSeconds = trimStartSeconds);
      return;
    }
    if ((position - currentPositionSeconds).abs() >= 0.18) {
      setState(() => currentPositionSeconds = position);
    }
  }

  void _attachVideoListener(VideoPlayerController controller) {
    controller.removeListener(_onVideoValueChanged);
    controller.addListener(_onVideoValueChanged);
  }

  Future<void> runTask(Future<void> Function() task, String label) async {
    if (busy) return;
    setState(() {
      busy = true;
      status = label;
    });
    try {
      await task();
    } catch (e) {
      if (mounted) setState(() => status = 'خطا: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickVideo() async {
    try {
      await _flushProjectAutosave();
      final result = await FilePicker.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: false,
      );
      if (result.isEmpty || result.single.path == null) return;
      final file = File(result.single.path!);
      videoController?.removeListener(_onVideoValueChanged);
      await videoController?.dispose();
      final controller = VideoPlayerController.file(file);
      setState(() {
        videoFile = file;
        activeProjectClip = null;
        videoController = controller;
        musicFile = null;
        voiceTrackFile = null;
        subtitleCues = [];
        splitPoints = [];
        removedRanges = [];
        trimStartSeconds = 0;
        trimEndSeconds = 0;
        currentPositionSeconds = 0;
        overlayTextController.clear();
        transcript = '';
        transcriptApproved = false;
        transcriptController.clear();
        ideas = '';
        caption = '';
        topic = '';
        hashtags = '';
        voiceResult = '';
        voiceFilePath = '';
        status = 'ویدئو انتخاب شد.';
        tab = 0;
      });
      await controller.initialize();
      await controller.setLooping(false);
      _attachVideoListener(controller);
      if (!mounted) return;
      setState(() {
        trimStartSeconds = 0;
        trimEndSeconds = controller.value.duration.inMilliseconds / 1000.0;
        currentPositionSeconds = 0;
      });
    } catch (e) {
      if (mounted) setState(() => status = 'خطا در انتخاب ویدئو: $e');
    }
  }

  Future<Map<String, dynamic>> uploadVideoForTranscription() async {
    if (videoFile == null) throw Exception('ابتدا یک ویدئو انتخاب کنید.');
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$apiBaseUrl/transcribe'),
    );
    request.headers['Accept'] = 'application/json';
    request.files.add(await http.MultipartFile.fromPath('video', videoFile!.path));
    final streamed = await request.send().timeout(const Duration(minutes: 10));
    final responseBytes = await streamed.stream
        .timeout(const Duration(minutes: 2))
        .fold<List<int>>(<int>[], (bytes, chunk) {
          bytes.addAll(chunk);
          return bytes;
        });
    final body = utf8.decode(responseBytes, allowMalformed: true);
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('خطای سرور (${streamed.statusCode}): $body');
    }
    return decodeJson(body);
  }

  Future<void> transcribe() => runTask(() async {
        final data = await uploadVideoForTranscription();
        final text = (data['text'] ?? '').toString();
        if (text.trim().isEmpty) throw Exception('متنی از ویدئو استخراج نشد.');
        final rawWords = data['words'];
        final detectedCues = <SubtitleCue>[];
        if (rawWords is List) {
          for (final item in rawWords) {
            if (item is! Map) continue;
            final word = (item['text'] ?? item['word'] ?? '').toString().trim();
            final start = (item['start'] as num?)?.toDouble();
            final end = (item['end'] as num?)?.toDouble();
            if (word.isNotEmpty && start != null && end != null && end > start) {
              detectedCues.add(SubtitleCue(text: word, start: start, end: end));
            }
          }
        }
        transcriptController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        setState(() {
          transcript = text;
          subtitleCues = detectedCues;
          transcriptApproved = false;
          status = detectedCues.isEmpty
              ? 'متن استخراج شد؛ زمان‌بندی کلمه‌ای موجود نبود و پس از تأیید به‌صورت تقریبی ساخته می‌شود.'
              : 'متن و زمان‌بندی کلمه‌ها استخراج شد.';
          scheduleProjectAutosave();
        });
      }, 'در حال استخراج گفتار ویدئو...');

  Future<void> correctTranscript() => runTask(() async {
        if (transcript.trim().isEmpty) throw Exception('ابتدا متن را استخراج یا وارد کن.');
        final response = await http.post(
          Uri.parse('$apiBaseUrl/correct'),
          headers: {'Content-Type': 'application/json; charset=utf-8', 'Accept': 'application/json'},
          body: utf8.encode(jsonEncode({'transcript': transcript.trim()})),
        ).timeout(const Duration(minutes: 3));
        final body = responseText(response);
        if (response.statusCode != 200) throw Exception('اصلاح متن ناموفق بود: $body');
        final data = decodeJson(body);
        final corrected = (data['corrected_text'] ?? '').toString();
        if (corrected.trim().isEmpty) throw Exception('متن اصلاح‌شده از سرور دریافت نشد.');
        transcriptController.value = TextEditingValue(
          text: corrected,
          selection: TextSelection.collapsed(offset: corrected.length),
        );
        setState(() {
          transcript = corrected;
          transcriptApproved = false;
          status = 'متن اصلاح شد؛ لطفاً آن را بررسی و دوباره تأیید کن.';
          scheduleProjectAutosave();
        });
        final uncertain = data['uncertain_words'];
        if (uncertain is List && uncertain.isNotEmpty && mounted) {
          final details = uncertain.map((item) {
            if (item is! Map) return item.toString();
            return '${item['original'] ?? ''} ← ${item['suggestion'] ?? 'بدون پیشنهاد'}\n${item['reason'] ?? ''}';
          }).join('\n\n');
          showInfo('کلمات نیازمند بررسی', details);
        }
      }, 'در حال اصلاح هوشمند متن فارسی...');

  void approveTranscript() {
    final tokens = transcript.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    if (tokens.isEmpty) return;
    final currentController = videoController;
    final duration = currentController != null && currentController.value.isInitialized
        ? currentController.value.duration.inMilliseconds / 1000.0
        : 0.0;
    final old = subtitleCues;
    final cues = <SubtitleCue>[];
    for (var i = 0; i < tokens.length; i++) {
      double start;
      double end;
      if (old.isNotEmpty && duration > 0) {
        final firstIndex = ((i * old.length) / tokens.length).floor().clamp(0, old.length - 1).toInt();
        final afterIndex = ((((i + 1) * old.length) / tokens.length).ceil() - 1).clamp(firstIndex, old.length - 1).toInt();
        start = old[firstIndex].start;
        end = old[afterIndex].end;
        if (end <= start) {
          start = duration * i / tokens.length;
          end = duration * (i + 1) / tokens.length;
        }
      } else {
        start = duration > 0 ? duration * i / tokens.length : i.toDouble() * 0.45;
        end = duration > 0 ? duration * (i + 1) / tokens.length : (i + 1).toDouble() * 0.45;
      }
      cues.add(SubtitleCue(text: tokens[i], start: start, end: end));
    }
    setState(() {
      subtitleCues = cues;
      transcriptApproved = true;
      status = old.isEmpty
          ? 'متن تأیید شد؛ زمان‌بندی زیرنویس به‌صورت تقریبی ساخته شد.'
          : 'متن و زمان‌بندی زیرنویس تأیید شد.';
      scheduleProjectAutosave();
    });
  }

  Future<void> addMusicTrack() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
        withData: false,
      );
      if (result.isEmpty || result.single.path == null) return;
      final source = File(result.single.path!);
      final appDir = await getApplicationDocumentsDirectory();
      final dir = Directory(
        '${appDir.path}${Platform.pathSeparator}AVHA'
        '${Platform.pathSeparator}Audio${Platform.pathSeparator}${_workspaceFolder(workspace)}'
        '${Platform.pathSeparator}Music',
      );
      await dir.create(recursive: true);
      final originalName = source.uri.pathSegments.isNotEmpty ? source.uri.pathSegments.last : 'music.mp3';
      final extension = originalName.contains('.') ? originalName.substring(originalName.lastIndexOf('.')) : '.mp3';
      final copied = await source.copy('${dir.path}${Platform.pathSeparator}Music_${DateTime.now().millisecondsSinceEpoch}$extension');
      if (!mounted) return;
      setState(() {
        musicFile = copied;
        status = 'موسیقی به لایه صوتی اضافه شد.';
        scheduleProjectAutosave();
      });
    } catch (e) {
      if (mounted) setState(() => status = 'افزودن موسیقی ناموفق بود: $e');
    }
  }

  void removeMusicTrack() {
    setState(() {
      musicFile = null;
      scheduleProjectAutosave();
      status = 'لایه موسیقی حذف شد.';
    });
  }

  Future<void> addVoiceTrack() async {
    if (voiceLibrary.isEmpty) await loadVoiceLibrary();
    if (!mounted) return;
    if (voiceLibrary.isEmpty) {
      showInfo('لایه نریشن', 'ابتدا در بخش تبدیل متن به صدا، یک فایل صوتی تولید کن.');
      return;
    }
    final selected = await showModalBottomSheet<File>(
      context: context,
      backgroundColor: panel,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('انتخاب فایل نریشن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            ),
            ...voiceLibrary.map((file) => ListTile(
              leading: const Icon(Icons.record_voice_over, color: gold),
              title: Text(file.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => Navigator.pop(sheetContext, file),
            )),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      voiceTrackFile = selected;
      status = 'فایل نریشن به تایم‌لاین اضافه شد.';
      scheduleProjectAutosave();
    });
  }

  void removeVoiceTrack() {
    setState(() {
      voiceTrackFile = null;
      scheduleProjectAutosave();
      status = 'لایه نریشن حذف شد.';
    });
  }

  void addSplitPoint() {
    final duration = videoController?.value.duration.inMilliseconds.toDouble() ?? 0;
    final point = currentPositionSeconds;
    if (duration <= 0 || point <= trimStartSeconds + 0.08 || point >= trimEndSeconds - 0.08) {
      showInfo('تقسیم کلیپ', 'نشانگر پخش را داخل محدوده تدوین قرار بده؛ نه روی ابتدا یا انتهای آن.');
      return;
    }
    if (splitPoints.any((item) => (item - point).abs() < 0.15)) return;
    setState(() {
      splitPoints = [...splitPoints, point]..sort();
      scheduleProjectAutosave();
      status = 'نقطه تقسیم در ${point.toStringAsFixed(2)} ثانیه ثبت شد.';
    });
  }

  void deleteSelectedSegment() {
    final boundaries = <double>[trimStartSeconds, ...splitPoints.where((p) => p > trimStartSeconds && p < trimEndSeconds), trimEndSeconds]..sort();
    double? previous;
    double? next;
    for (final boundary in boundaries) {
      if (boundary <= currentPositionSeconds + 0.001) {
        previous = boundary;
      } else {
        next = boundary;
        break;
      }
    }
    if (previous == null || next == null || next - previous < 0.1) {
      showInfo('حذف قطعه', 'ابتدا با دکمه تقسیم، دو مرز در اطراف قطعه موردنظر ایجاد کن و نشانگر پخش را داخل آن قرار بده.');
      return;
    }
    final overlaps = removedRanges.any((range) => previous! < range.end && next! > range.start);
    if (overlaps) {
      showInfo('حذف قطعه', 'این محدوده قبلاً حذف شده است.');
      return;
    }
    setState(() {
      removedRanges = [...removedRanges, EditRange(start: previous!, end: next!) ]
        ..sort((a, b) => a.start.compareTo(b.start));
      currentPositionSeconds = previous!;
      videoController?.seekTo(Duration(milliseconds: (previous * 1000).round()));
      scheduleProjectAutosave();
      status = 'قطعه ${previous.toStringAsFixed(1)} تا ${next.toStringAsFixed(1)} ثانیه برای حذف علامت‌گذاری شد.';
    });
  }

  void undoLastDeletedSegment() {
    if (removedRanges.isEmpty) return;
    setState(() {
      removedRanges = [...removedRanges]..removeLast();
      scheduleProjectAutosave();
      status = 'آخرین حذف برگردانده شد.';
    });
  }

  Future<void> playVoiceFile(File file) async {
    try {
      if (currentlyPlayingVoice == file.path) {
        await voiceAudioPlayer.stop();
        if (mounted) setState(() => currentlyPlayingVoice = '');
        return;
      }
      await voiceAudioPlayer.stop();
      await voiceAudioPlayer.play(DeviceFileSource(file.path));
      if (mounted) setState(() => currentlyPlayingVoice = file.path);
    } catch (e) {
      if (mounted) showInfo('پخش فایل صوتی', 'پخش فایل انجام نشد: $e');
    }
  }

  Future<void> exportFinalVideo() => runTask(() async {
        final source = videoFile;
        final controller = videoController;
        if (source == null || controller == null || !controller.value.isInitialized) {
          throw Exception('ابتدا یک ویدئو انتخاب کن.');
        }
        final duration = controller.value.duration.inMilliseconds / 1000.0;
        final start = trimStartSeconds.clamp(0.0, duration).toDouble();
        final end = trimEndSeconds <= start || trimEndSeconds > duration ? duration : trimEndSeconds;
        if (end - start < 0.25) throw Exception('بازه برش باید حداقل ۰٫۲۵ ثانیه باشد.');
        await _flushProjectAutosave();
        final request = http.MultipartRequest('POST', Uri.parse('$apiBaseUrl/render'));
        request.fields.addAll({
          'start_seconds': start.toStringAsFixed(3),
          'end_seconds': end.toStringAsFixed(3),
          'cut_ranges_json': jsonEncode(removedRanges.map((range) => [range.start, range.end]).toList()),
          'aspect_ratio': aspectRatio,
          'quality': outputQuality,
          'music_volume': musicVolume.toStringAsFixed(3),
          'voice_volume': voiceTrackVolume.toStringAsFixed(3),
          'original_volume': originalVolume.toStringAsFixed(3),
          'subtitles_json': jsonEncode(transcriptApproved ? subtitleCues.map((cue) => cue.toJson()).toList() : <Map<String, dynamic>>[]),
          'subtitle_font_size': subtitleFontSize.round().toString(),
          'subtitle_color': subtitleColorChoice,
          'subtitle_background': subtitleBackgroundChoice,
          'subtitle_vertical_position': subtitleVerticalPosition.toStringAsFixed(3),
          'subtitle_horizontal_position': subtitleHorizontalPosition.toStringAsFixed(3),
          'subtitle_font_family': subtitleFontFamily,
          'subtitle_animation': subtitleAnimation,
          'text_overlay': overlayTextController.text.trim(),
        });
        request.files.add(await http.MultipartFile.fromPath('video', source.path));
        if (musicFile != null && await musicFile!.exists()) {
          request.files.add(await http.MultipartFile.fromPath('music', musicFile!.path));
        }
        if (voiceTrackFile != null && await voiceTrackFile!.exists()) {
          request.files.add(await http.MultipartFile.fromPath('voice_track', voiceTrackFile!.path));
        }
        final streamed = await request.send().timeout(const Duration(minutes: 35));
        if (streamed.statusCode != 200) {
          final errorBytes = <int>[];
          await for (final chunk in streamed.stream.timeout(const Duration(minutes: 2))) {
            final remaining = 64 * 1024 - errorBytes.length;
            if (remaining <= 0) break;
            errorBytes.addAll(chunk.take(remaining));
            if (errorBytes.length >= 64 * 1024) break;
          }
          final error = utf8.decode(errorBytes, allowMalformed: true);
          throw Exception('خروجی‌گرفتن ناموفق بود (${streamed.statusCode}): $error');
        }
        final appDir = await getApplicationDocumentsDirectory();
        final exportDir = Directory('${appDir.path}${Platform.pathSeparator}AVHA${Platform.pathSeparator}Exports${Platform.pathSeparator}${_workspaceFolder(workspace)}');
        await exportDir.create(recursive: true);
        final filename = 'AVHA_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final saved = File('${exportDir.path}${Platform.pathSeparator}$filename');
        // Stream the response straight to disk; don't keep a potentially large 4K
        // output in RAM on a mobile device.
        final sink = saved.openWrite();
        try {
          await streamed.stream
              .timeout(const Duration(minutes: 35))
              .listen(sink.add)
              .asFuture<void>();
          await sink.flush();
        } finally {
          await sink.close();
        }
        if (!await saved.exists() || await saved.length() < 1024) {
          await saved.delete().catchError((_) => saved);
          throw Exception('فایل خروجی معتبر نیست.');
        }
        final finalPath = saved.path;
        if (mounted) {
          setState(() {
            lastExportedPath = finalPath;
            lastExportedWorkspace = workspace;
            status = 'خروجی MP4 با موفقیت ساخته شد.';
            tab = 5;
          });
          await loadExportsLibrary();
          showInfo(
            'خروجی آماده شد',
            'ویدئوی نهایی در فضای ${workspace == 'کاری' ? 'کاری' : 'شخصی'} ذخیره شد. از دکمه «اشتراک‌گذاری خروجی» می‌توانی آن را به برنامه‌های دیگر بفرستی.\n\nمسیر داخلی: $finalPath',
          );
        }
      }, 'در حال تدوین و ساخت فایل MP4 روی سرور...');

  Future<void> shareExportedVideo() async {
    final path = lastExportedPath;
    if (path.isEmpty || lastExportedWorkspace != workspace) {
      showInfo('اشتراک‌گذاری خروجی', 'ابتدا در همین فضا یک خروجی MP4 بساز.');
      return;
    }
    await shareVideoFile(File(path));
  }

  Future<void> shareVideoFile(File file) async {
    try {
      if (!await file.exists() || await file.length() == 0) {
        showInfo('اشتراک‌گذاری خروجی', 'فایل ویدئو پیدا نشد یا خالی است.');
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'video/mp4')],
          text: 'ویدئوی ساخته‌شده با AVHA',
        ),
      );
    } catch (e) {
      showInfo('اشتراک‌گذاری خروجی', 'ارسال فایل انجام نشد: $e');
    }
  }

  Future<Directory> exportsRootDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory(
      '${appDir.path}${Platform.pathSeparator}AVHA${Platform.pathSeparator}Exports',
    );
  }

  Future<void> loadExportsLibrary() async {
    try {
      final root = await exportsRootDirectory();
      for (final name in [_workspaceFolder('شخصی'), _workspaceFolder('کاری')]) {
        await Directory('${root.path}${Platform.pathSeparator}$name').create(recursive: true);
      }
      final files = root
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.mp4'))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted) setState(() => exportsLibrary = files);
    } catch (e) {
      if (mounted) setState(() => status = 'خطا در بارگذاری خروجی‌ها: $e');
    }
  }

  Future<void> deleteExportFile(File file) async {
    final filename = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : 'ویدئو';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: const Text('حذف خروجی'),
        content: Text('فایل «$filename» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await file.delete();
      if (lastExportedPath == file.path) {
        lastExportedPath = '';
        await loadLatestExportForWorkspace(workspace);
      }
      await loadExportsLibrary();
      if (mounted) setState(() => status = 'خروجی حذف شد.');
    } catch (e) {
      if (mounted) showInfo('حذف خروجی', 'حذف فایل انجام نشد: $e');
    }
  }

  Future<void> loadLatestExportForWorkspace(String targetWorkspace) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final directory = Directory(
        '${appDir.path}${Platform.pathSeparator}AVHA'
        '${Platform.pathSeparator}Exports${Platform.pathSeparator}${_workspaceFolder(targetWorkspace)}',
      );
      if (!await directory.exists()) {
        if (mounted && workspace == targetWorkspace) {
          setState(() {
            lastExportedPath = '';
            lastExportedWorkspace = targetWorkspace;
          });
        }
        return;
      }
      final exports = directory
          .listSync()
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.mp4'))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted && workspace == targetWorkspace) {
        setState(() {
          lastExportedPath = exports.isEmpty ? '' : exports.first.path;
          lastExportedWorkspace = targetWorkspace;
        });
      }
    } catch (e) {
      if (mounted) setState(() => status = 'بارگذاری خروجی‌های قبلی ناموفق بود: $e');
    }
  }

  Future<void> createIdeas() => runTask(() async {
        if (transcript.trim().isEmpty) {
          throw Exception('ابتدا متن ویدئو را استخراج یا وارد کنید.');
        }
        if (!transcriptApproved) {
          throw Exception('ابتدا زیرنویس را بررسی و تأیید کنید.');
        }
        final response = await http
            .post(
              Uri.parse('$apiBaseUrl/content'),
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'application/json',
              },
              body: utf8.encode(jsonEncode({
                'transcript': transcript.trim(),
                'business': workspace == 'کاری'
                    ? 'کناف هاشمی؛ خدمات کناف، پاتینا، رنگ‌آمیزی، طراحی دکوراتیو، نورپردازی، بازسازی و نظارت پروژه در اصفهان.'
                    : 'AVHA Personal؛ محتوای شخصی و روزمره سازنده.',
                'tone': aiTone,
              })),
            )
            .timeout(const Duration(minutes: 3));
        final body = responseText(response);
        if (response.statusCode != 200) {
          throw Exception('خطای تولید محتوا (${response.statusCode}): $body');
        }
        final data = decodeJson(body);
        if (data['ok'] != true || data['content'] is! Map) {
          throw Exception('ساختار پاسخ سرور معتبر نیست.');
        }
        final content = Map<String, dynamic>.from(data['content']);
        final tags = content['hashtags'];
        setState(() {
          topic = (content['topic'] ?? '').toString();
          ideas = (content['idea'] ?? '').toString();
          caption = (content['caption'] ?? '').toString();
          hashtags = tags is List ? tags.join('  ') : '';
          status = 'ایده و کپشن آماده شد.';
          scheduleProjectAutosave();
        });
      }, 'در حال ساخت ایده و کپشن با هوش مصنوعی...');

  Future<void> createVoice() => runTask(() async {
        final text = voiceController.text.trim();
        if (text.isEmpty) throw Exception('متن موردنظر را وارد کنید.');
        final response = await http
            .post(
              Uri.parse('$apiBaseUrl/tts'),
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'audio/mpeg',
              },
              body: utf8.encode(jsonEncode({
                'text': text,
                'voice': selectedVoice,
              })),
            )
            .timeout(const Duration(minutes: 3));
        if (response.statusCode != 200) {
          throw Exception('تولید صدا ناموفق بود: ${responseText(response)}');
        }
        if (response.bodyBytes.isEmpty) throw Exception('فایل صوتی خالی است.');
        final audioDir = await voiceDirectory();
        await audioDir.create(recursive: true);
        final file = File(
          '${audioDir.path}${Platform.pathSeparator}AVHA_${DateTime.now().millisecondsSinceEpoch}.mp3',
        );
        await file.writeAsBytes(response.bodyBytes, flush: true);
        await loadVoiceLibrary();
        setState(() {
          voiceFilePath = file.path;
          voiceResult = 'فایل صوتی در پوشه فضای ${workspace == 'کاری' ? 'کاری' : 'شخصی'} ذخیره شد.';
          status = 'تولید صدا با موفقیت انجام شد.';
        });
      }, 'در حال تولید فایل صوتی...');

  Future<Directory> voiceDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory(
      '${appDir.path}${Platform.pathSeparator}AVHA'
      '${Platform.pathSeparator}Audio${Platform.pathSeparator}${_workspaceFolder(workspace)}'
      '${Platform.pathSeparator}Voice',
    );
  }

  Future<void> loadVoiceLibrary() async {
    try {
      final currentDir = await voiceDirectory();
      await currentDir.create(recursive: true);
      final appDir = await getApplicationDocumentsDirectory();
      final currentLegacyDir = Directory(
        '${appDir.path}${Platform.pathSeparator}AVHA'
        '${Platform.pathSeparator}Audio${Platform.pathSeparator}${_workspaceFolder(workspace)}',
      );
      final legacyDir = Directory(
        '${appDir.path}${Platform.pathSeparator}AVHA'
        '${Platform.pathSeparator}Audio${Platform.pathSeparator}${_legacyWorkspaceFolder(workspace)}',
      );
      final files = <File>[];
      for (final dir in [currentDir, currentLegacyDir, legacyDir]) {
        if (!await dir.exists()) continue;
        files.addAll(dir
            .listSync()
            .whereType<File>()
            .where((file) => file.path.toLowerCase().endsWith('.mp3')));
      }
      final uniqueFiles = {for (final file in files) file.path: file}.values.toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted) setState(() => voiceLibrary = uniqueFiles);
    } catch (e) {
      if (mounted) setState(() => status = 'خطا در بارگذاری فایل‌های صوتی: $e');
    }
  }

  Future<void> saveVoiceFile(File file) async {
    try {
      final name = file.path.split(Platform.pathSeparator).last;
      final destination = await FilePicker.saveFile(
        dialogTitle: 'ذخیره فایل صوتی',
        fileName: name,
        bytes: await file.readAsBytes(),
      );
      if (destination != null && mounted) {
        setState(() => status = 'فایل صوتی ذخیره شد.');
      }
    } catch (e) {
      if (mounted) setState(() => status = 'ذخیره فایل ناموفق بود: $e');
    }
  }

  Future<void> deleteVoiceFile(File file) async {
    final name = file.path.split(Platform.pathSeparator).last;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: const Text('حذف فایل صوتی'),
        content: Text('فایل «$name» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (currentlyPlayingVoice == file.path) {
        await voiceAudioPlayer.stop();
      }
      await file.delete();
      await loadVoiceLibrary();
      if (mounted) {
        setState(() {
          if (voiceFilePath == file.path) {
            voiceFilePath = '';
            voiceResult = '';
          }
          if (voiceTrackFile?.path == file.path) {
            voiceTrackFile = null;
            scheduleProjectAutosave();
          }
          if (currentlyPlayingVoice == file.path) currentlyPlayingVoice = '';
          status = 'فایل صوتی حذف شد.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => status = 'حذف فایل ناموفق بود: $e');
    }
  }

  Future<Directory> clipsRootDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory('${appDir.path}${Platform.pathSeparator}AVHA${Platform.pathSeparator}Clips');
  }

  Future<void> loadClipsLibrary() async {
    try {
      final root = await clipsRootDirectory();
      for (final name in [_workspaceFolder('شخصی'), _workspaceFolder('کاری')]) {
        await Directory('${root.path}${Platform.pathSeparator}$name').create(recursive: true);
      }
      final files = root.listSync(recursive: true).whereType<File>().where((f) {
        final ext = f.path.toLowerCase();
        return ext.endsWith('.mp4') || ext.endsWith('.mov') || ext.endsWith('.m4v') || ext.endsWith('.mkv');
      }).toList()..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted) setState(() => clipsLibrary = files);
    } catch (e) {
      if (mounted) setState(() => status = 'خطا در بارگذاری کلیپ‌ها: $e');
    }
  }

  String clipWorkspace(File file) {
    final folder = file.parent.path.split(Platform.pathSeparator).last;
    if (folder == _legacyWorkspaceFolder('کاری') || folder == 'کاری') return 'کاری';
    if (folder == _legacyWorkspaceFolder('شخصی') || folder == 'شخصی') return 'شخصی';
    return folder;
  }

  Future<File> _projectSidecar(File clip) async =>
      File('${clip.path}.avha.json');

  Map<String, dynamic> _projectData() => {
        'version': 3,
        'videoPositionMs': (videoController?.value.position.inMilliseconds ?? 0),
        'workspace': workspace,
        'transcript': transcript,
        'subtitleCues': subtitleCues.map((cue) => cue.toJson()).toList(),
        'musicPath': musicFile?.path,
        'voiceTrackPath': voiceTrackFile?.path,
        'musicVolume': musicVolume,
        'voiceTrackVolume': voiceTrackVolume,
        'originalVolume': originalVolume,
        'timelineZoom': timelineZoom,
        'outputQuality': outputQuality,
        'aspectRatio': aspectRatio,
        'aiTone': aiTone,
        'selectedVoice': selectedVoice,
        'splitPoints': splitPoints,
        'removedRanges': removedRanges.map((range) => range.toJson()).toList(),
        'trimStartSeconds': trimStartSeconds,
        'trimEndSeconds': trimEndSeconds,
        'overlayText': overlayTextController.text,

        'transcriptApproved': transcriptApproved,
        'subtitleFontSize': subtitleFontSize,
        'subtitleVerticalPosition': subtitleVerticalPosition,
        'subtitleHorizontalPosition': subtitleHorizontalPosition,
        'subtitleColorChoice': subtitleColorChoice,
        'subtitleBackgroundChoice': subtitleBackgroundChoice,
        'subtitleAnimation': subtitleAnimation,
        'subtitleFontFamily': subtitleFontFamily,
        'ideas': ideas,
        'caption': caption,
        'topic': topic,
        'hashtags': hashtags,
        'savedAt': DateTime.now().toIso8601String(),
      };

  Future<void> _writeProjectData({bool showMessage = false}) async {
    final clip = activeProjectClip;
    if (clip == null) return;
    // A concurrent write is allowed to finish; _flushProjectAutosave will
    // perform one final write afterwards so the newest state is not lost.
    if (projectSaving) return;
    projectSaving = true;
    try {
      if (!await clip.exists()) return;
      final sidecar = await _projectSidecar(clip);
      final snapshot = _projectData();
      await sidecar.writeAsString(
        const JsonEncoder.withIndent('  ').convert(snapshot),
        flush: true,
      );
      if (showMessage && mounted) {
        setState(() => status = 'پروژه و تنظیمات تدوین ذخیره شد.');
        showInfo('پروژه ذخیره شد', 'ویدئو و تنظیمات آن در فضای $workspace ذخیره شدند. هر تغییری که از این به بعد انجام بدهی، به‌صورت خودکار ذخیره می‌شود.');
      }
    } catch (e) {
      if (mounted) setState(() => status = 'ذخیره تغییرات پروژه ناموفق بود: $e');
    } finally {
      projectSaving = false;
    }
  }

  Future<void> _flushProjectAutosave() async {
    projectAutosaveTimer?.cancel();
    projectAutosaveTimer = null;
    // Wait for an already-running write, then persist the latest state.
    while (projectSaving) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (activeProjectClip != null) await _writeProjectData();
  }

  void scheduleProjectAutosave() {
    if (!autoSave || activeProjectClip == null) return;
    projectAutosaveTimer?.cancel();
    projectAutosaveTimer = Timer(const Duration(milliseconds: 800), () async {
      await _writeProjectData();
    });
  }

  Future<void> _restoreProjectData(File clip) async {
    try {
      final sidecar = await _projectSidecar(clip);
      if (!await sidecar.exists()) {
        transcriptController.clear();
        if (mounted) setState(() {
          transcript = '';
          transcriptApproved = false;
          ideas = caption = topic = hashtags = '';
          subtitleFontSize = 22;
          subtitleVerticalPosition = 0.82;
          subtitleHorizontalPosition = 0.0;
          subtitleColorChoice = 'سفید';
          subtitleBackgroundChoice = 'نیمه‌شفاف';
          subtitleAnimation = 'کلمه‌به‌کلمه';
          subtitleFontFamily = 'پیش‌فرض';
        });
        return;
      }
      final raw = jsonDecode(await sidecar.readAsString());
      if (raw is! Map) return;
      final data = Map<String, dynamic>.from(raw);
      if (!mounted) return;
      final restoredTranscript = (data['transcript'] ?? '').toString();
      transcriptController.value = TextEditingValue(
        text: restoredTranscript,
        selection: TextSelection.collapsed(offset: restoredTranscript.length),
      );
      setState(() {
        transcript = restoredTranscript;
        transcriptApproved = data['transcriptApproved'] == true;
        final rawCues = data['subtitleCues'];
        subtitleCues = rawCues is List
            ? rawCues.whereType<Map>().map((item) => SubtitleCue.fromJson(Map<String, dynamic>.from(item))).toList()
            : <SubtitleCue>[];
        final savedMusicPath = (data['musicPath'] ?? '').toString();
        musicFile = savedMusicPath.isNotEmpty && File(savedMusicPath).existsSync()
            ? File(savedMusicPath) : null;
        final savedVoicePath = (data['voiceTrackPath'] ?? '').toString();
        voiceTrackFile = savedVoicePath.isNotEmpty && File(savedVoicePath).existsSync()
            ? File(savedVoicePath) : null;
        musicVolume = (data['musicVolume'] as num?)?.toDouble() ?? 0.35;
        voiceTrackVolume = (data['voiceTrackVolume'] as num?)?.toDouble() ?? 1.0;
        originalVolume = (data['originalVolume'] as num?)?.toDouble() ?? 1.0;
        timelineZoom = ((data['timelineZoom'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 2.5).toDouble();
        final savedQuality = (data['outputQuality'] ?? outputQuality).toString();
        if (['720p', '1080p', '2K', '4K'].contains(savedQuality)) outputQuality = savedQuality;
        final savedRatio = (data['aspectRatio'] ?? aspectRatio).toString();
        if (['9:16', '16:9', '1:1', '4:5'].contains(savedRatio)) aspectRatio = savedRatio;
        final savedTone = (data['aiTone'] ?? aiTone).toString();
        if (['دوستانه', 'رسمی', 'تبلیغاتی', 'صمیمی'].contains(savedTone)) aiTone = savedTone;
        final savedVoice = (data['selectedVoice'] ?? selectedVoice).toString();
        if (['fa-IR-FaridNeural', 'fa-IR-DilaraNeural'].contains(savedVoice)) selectedVoice = savedVoice;
        final rawSplitPoints = data['splitPoints'];
        splitPoints = rawSplitPoints is List
            ? (rawSplitPoints.whereType<num>().map((value) => value.toDouble()).toList()..sort())
            : <double>[];
        final rawRemoved = data['removedRanges'];
        removedRanges = rawRemoved is List
            ? rawRemoved.whereType<Map>().map((item) => EditRange.fromJson(Map<String, dynamic>.from(item))).toList()
            : <EditRange>[];
        final durationSeconds = videoController?.value.duration.inMilliseconds.toDouble() ?? 0;
        trimStartSeconds = ((data['trimStartSeconds'] as num?)?.toDouble() ?? 0).clamp(0.0, durationSeconds).toDouble();
        trimEndSeconds = ((data['trimEndSeconds'] as num?)?.toDouble() ?? durationSeconds).clamp(trimStartSeconds, durationSeconds).toDouble();
        if (trimEndSeconds <= trimStartSeconds && durationSeconds > 0) {
          trimStartSeconds = 0;
          trimEndSeconds = durationSeconds;
        }
        currentPositionSeconds = ((data['videoPositionMs'] as num?)?.toDouble() ?? 0) / 1000.0;
        overlayTextController.text = (data['overlayText'] ?? '').toString();
        subtitleFontSize = (data['subtitleFontSize'] as num?)?.toDouble() ?? 22;
        subtitleVerticalPosition = (data['subtitleVerticalPosition'] as num?)?.toDouble() ?? 0.82;
        subtitleHorizontalPosition = (data['subtitleHorizontalPosition'] as num?)?.toDouble() ?? 0.0;
        subtitleColorChoice = _normalizeSavedSubtitleOption(
          (data['subtitleColorChoice'] ?? 'سفید').toString(), 'color');
        if (!['سفید', 'طلایی', 'زرد', 'آبی', 'مشکی'].contains(subtitleColorChoice)) {
          subtitleColorChoice = 'سفید';
        }
        subtitleBackgroundChoice = _normalizeSavedSubtitleOption(
          (data['subtitleBackgroundChoice'] ?? 'نیمه‌شفاف').toString(), 'background');
        if (!['نیمه‌شفاف', 'پررنگ', 'بدون پس‌زمینه'].contains(subtitleBackgroundChoice)) {
          subtitleBackgroundChoice = 'نیمه‌شفاف';
        }
        subtitleAnimation = _normalizeSavedSubtitleOption(
          (data['subtitleAnimation'] ?? 'کلمه‌به‌کلمه').toString(), 'animation');
        if (!['یک‌جا', 'حرف‌به‌حرف', 'کلمه‌به‌کلمه', 'برجسته‌سازی کلمه فعال'].contains(subtitleAnimation)) {
          subtitleAnimation = 'کلمه‌به‌کلمه';
        }
        subtitleFontFamily = _normalizeSavedSubtitleOption(
          (data['subtitleFontFamily'] ?? 'پیش‌فرض').toString(), 'font');
        if (!['پیش‌فرض', 'serif', 'monospace'].contains(subtitleFontFamily)) {
          subtitleFontFamily = 'پیش‌فرض';
        }
        ideas = (data['ideas'] ?? '').toString();
        caption = (data['caption'] ?? '').toString();
        topic = (data['topic'] ?? '').toString();
        hashtags = (data['hashtags'] ?? '').toString();
        status = 'پروژه قبلی همراه با تنظیماتش بازیابی شد؛ می‌توانی تدوین را ادامه بدهی.';
      });
      final savedPosition = (data['videoPositionMs'] as num?)?.toInt() ?? 0;
      final duration = videoController?.value.duration.inMilliseconds ?? 0;
      if (duration > 0) {
        final safePosition = savedPosition.clamp(0, duration).toInt();
        await videoController?.seekTo(Duration(milliseconds: safePosition));
        if (mounted) {
          setState(() => currentPositionSeconds = safePosition / 1000.0);
        }
      }
    } catch (e) {
      if (mounted) setState(() => status = 'فایل ویدئو باز شد، اما بازیابی تنظیمات پروژه انجام نشد: $e');
    }
  }

  Future<void> saveCurrentClipToLibrary() async {
    if (videoFile == null) {
      showInfo('ذخیره پروژه', 'ابتدا یک ویدئو انتخاب کن.');
      return;
    }
    try {
      await _flushProjectAutosave();
      final root = await clipsRootDirectory();
      final dir = Directory('${root.path}${Platform.pathSeparator}${_workspaceFolder(workspace)}');
      await dir.create(recursive: true);
      File projectClip;
      final currentPath = videoFile!.absolute.path;
      final expectedPrefix = '${dir.absolute.path}${Platform.pathSeparator}';
      if (currentPath.startsWith(expectedPrefix) && await videoFile!.exists()) {
        projectClip = videoFile!;
      } else {
        final original = videoFile!.path.split(Platform.pathSeparator).last;
        final dot = original.lastIndexOf('.');
        final base = dot > 0 ? original.substring(0, dot) : original;
        final ext = dot > 0 ? original.substring(dot) : '.mp4';
        final target = File('${dir.path}${Platform.pathSeparator}${base}_${DateTime.now().millisecondsSinceEpoch}$ext');
        projectClip = await videoFile!.copy(target.path);
        final previousPosition = videoController?.value.position ?? Duration.zero;
        await videoController?.pause();
        videoController?.removeListener(_onVideoValueChanged);
        await videoController?.dispose();
        final controller = VideoPlayerController.file(projectClip);
        await controller.initialize();
        await controller.setLooping(false);
        final safePosition = previousPosition > controller.value.duration
            ? controller.value.duration : previousPosition;
        await controller.seekTo(safePosition);
        _attachVideoListener(controller);
        if (!mounted) { await controller.dispose(); return; }
        setState(() {
          videoFile = projectClip;
          videoController = controller;
          currentPositionSeconds = safePosition.inMilliseconds / 1000.0;
        });
      }
      activeProjectClip = projectClip;
      await _writeProjectData(showMessage: true);
      await loadClipsLibrary();
    } catch (e) {
      if (mounted) setState(() => status = 'ذخیره پروژه ناموفق بود: $e');
    }
  }

  Future<void> renameClip(File file) async {
    final controller = TextEditingController(text: file.uri.pathSegments.last);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel,
      title: const Text('تغییر نام کلیپ'),
      content: TextField(controller: controller, textDirection: TextDirection.rtl, decoration: const InputDecoration(hintText: 'نام فایل')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('ذخیره'))],
    ));
    controller.dispose();
    if (value == null || value.isEmpty) return;
    try {
      final safe = value.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final oldPath = file.path;
      final dot = file.path.lastIndexOf('.');
      final requested = safe.contains('.') || dot < 0 ? safe : '$safe${file.path.substring(dot)}';
      final target = File('${file.parent.path}${Platform.pathSeparator}$requested');
      final isActive = activeProjectClip?.path == oldPath || videoFile?.path == oldPath;
      final previousPosition = videoController?.value.position ?? Duration.zero;
      if (isActive) await _flushProjectAutosave();
      if (isActive) {
        await videoController?.pause();
        videoController?.removeListener(_onVideoValueChanged);
        await videoController?.dispose();
        videoController = null;
      }
      final renamed = await file.rename(target.path);
      final oldSidecar = await _projectSidecar(file);
      if (await oldSidecar.exists()) {
        final newSidecar = await _projectSidecar(renamed);
        await oldSidecar.rename(newSidecar.path);
      }
      if (isActive) {
        final nextController = VideoPlayerController.file(renamed);
        await nextController.initialize();
        await nextController.setLooping(false);
        final safePosition = previousPosition > nextController.value.duration
            ? nextController.value.duration : previousPosition;
        await nextController.seekTo(safePosition);
        _attachVideoListener(nextController);
        if (!mounted) { await nextController.dispose(); return; }
        setState(() {
          videoFile = renamed;
          activeProjectClip = renamed;
          videoController = nextController;
          currentPositionSeconds = safePosition.inMilliseconds / 1000.0;
        });
      }
      await loadClipsLibrary();
    } catch (e) {
      if (mounted) showInfo('خطا', 'تغییر نام انجام نشد: $e');
    }
  }

  Future<void> deleteClip(File file) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('حذف کلیپ'), content: const Text('این فایل از کتابخانه AVHA حذف شود؟'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف', style: TextStyle(color: Colors.redAccent)))],
    ));
    if (ok != true) return;
    try {
      final isActive = activeProjectClip?.path == file.path || videoFile?.path == file.path;
      if (isActive) {
        await _flushProjectAutosave();
        await videoController?.pause();
        videoController?.removeListener(_onVideoValueChanged);
        await videoController?.dispose();
        videoController = null;
      }
      final sidecar = await _projectSidecar(file);
      if (await file.exists()) await file.delete();
      if (await sidecar.exists()) await sidecar.delete();
      if (isActive && mounted) {
        setState(() {
          videoFile = null;
          activeProjectClip = null;
          transcript = '';
          transcriptApproved = false;
          transcriptController.clear();
          ideas = caption = topic = hashtags = '';
          subtitleFontSize = 22;
          subtitleVerticalPosition = 0.82;
          subtitleHorizontalPosition = 0.0;
          musicFile = null;
          voiceTrackFile = null;
          subtitleCues = [];
          splitPoints = [];
          removedRanges = [];
          trimStartSeconds = 0;
          trimEndSeconds = 0;
          currentPositionSeconds = 0;
          overlayTextController.clear();
          subtitleColorChoice = 'سفید';
          subtitleBackgroundChoice = 'نیمه‌شفاف';
          subtitleAnimation = 'کلمه‌به‌کلمه';
          subtitleFontFamily = 'پیش‌فرض';
          status = 'پروژه حذف شد.';
        });
      }
      await loadClipsLibrary();
    } catch (e) {
      if (mounted) showInfo('خطا', 'حذف کلیپ انجام نشد: $e');
    }
  }

  Future<void> openClip(File file) async {
    try {
      // Save the currently open project before switching to another one.
      await _flushProjectAutosave();
      await videoController?.pause();
      videoController?.removeListener(_onVideoValueChanged);
      await videoController?.dispose();
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(false);
      _attachVideoListener(controller);
      if (!mounted) { await controller.dispose(); return; }
      transcriptController.clear();
      setState(() {
        videoFile = file;
        activeProjectClip = file;
        videoController = controller;
        transcript = '';
        transcriptApproved = false;
        subtitleCues = [];
        musicFile = null;
        voiceTrackFile = null;
        splitPoints = [];
        removedRanges = [];
        trimStartSeconds = 0;
        trimEndSeconds = controller.value.duration.inMilliseconds / 1000.0;
        currentPositionSeconds = 0;
        overlayTextController.clear();
        ideas = caption = topic = hashtags = '';
        workspace = clipWorkspace(file);
        workspaceSelected = true;
        clipsFilter = workspace;
        tab = 5;
      });
      await _restoreProjectData(file);
      await loadVoiceLibrary();
      await loadExportsLibrary();
      await loadLatestExportForWorkspace(workspace);
    } catch (e) {
      if (mounted) showInfo('خطا در پخش', '$e');
    }
  }

  void go(int index) => setState(() => tab = index);

  Widget sectionTitle(String title, {String? subtitle}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            if (subtitle != null) ...[
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(color: Colors.white60)),
            ],
          ],
        ),
      );

  Widget goldButton(String text, VoidCallback? action, {IconData icon = Icons.auto_awesome}) =>
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: busy ? null : action,
          icon: Icon(icon),
          label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      );

  Widget card({required Widget child, EdgeInsets padding = const EdgeInsets.all(15)}) =>
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(.06)),
        ),
        child: child,
      );

  Widget videoPreview({double height = 205}) {
    final c = videoController;
    if (c == null || !c.value.isInitialized) {
      return Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library_outlined, size: 48, color: gold),
            SizedBox(height: 9),
            Text('پیش‌نمایش ویدئو', style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: c.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(c),
            if (overlayTextController.text.trim().isNotEmpty)
              Align(
                alignment: const Alignment(0, -0.75),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                  child: Text(overlayTextController.text, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
              ),
            if (transcript.trim().isNotEmpty && subtitleSample.isNotEmpty)
              Align(
                alignment: Alignment(subtitleHorizontalPosition, subtitleVerticalPosition),
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      subtitleVerticalPosition = (subtitleVerticalPosition + details.delta.dy / 180).clamp(-0.9, 0.9).toDouble();
                      subtitleHorizontalPosition = (subtitleHorizontalPosition + details.delta.dx / 180).clamp(-0.9, 0.9).toDouble();
                      scheduleProjectAutosave();
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: subtitleBackgroundChoice == 'بدون پس‌زمینه'
                          ? Colors.transparent
                          : Colors.black.withOpacity(
                              subtitleBackgroundChoice == 'پررنگ' ? .85 : .55),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text.rich(
                      subtitlePreviewSpan(),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: subtitleFontSize,
                        fontFamily: subtitleFontFamily == 'پیش‌فرض' ? null : subtitleFontFamily,
                        shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
                      ),
                    ),
                  ),
                ),
              ),
            VideoProgressIndicator(c, allowScrubbing: true,
                colors: const VideoProgressColors(playedColor: gold)),
            Center(
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                iconSize: 38,
                onPressed: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
                icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget modeCard(String title, String subtitle, IconData icon, Color color) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          if (busy) return;
          setState(() {
            workspace = title == 'فضای کاری' ? 'کاری' : 'شخصی';
            workspaceSelected = true;
            tab = 0;
            clipsFilter = workspace;
          });
          await loadVoiceLibrary();
          await loadClipsLibrary();
          await loadExportsLibrary();
          await loadLatestExportForWorkspace(workspace);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [color.withOpacity(.30), panel, panel],
            ),
            border: Border.all(color: color.withOpacity(.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 31),
              const SizedBox(height: 14),
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white60)),
              const SizedBox(height: 12),
              Row(children: [
                Text('ورود به فضا', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                const Icon(Icons.chevron_left, size: 18),
              ]),
            ],
          ),
        ),
      );

  Future<void> changeWorkspace() async {
    if (busy) return;
    await _flushProjectAutosave();
    await videoController?.pause();
    videoController?.removeListener(_onVideoValueChanged);
    await videoController?.dispose();
    voiceController.clear();
    if (!mounted) return;
    setState(() {
      workspaceSelected = false;
      tab = 0;
      videoController = null;
      videoFile = null;
      activeProjectClip = null;
      musicFile = null;
      voiceTrackFile = null;
      subtitleCues = [];
      splitPoints = [];
      removedRanges = [];
      trimStartSeconds = 0;
      trimEndSeconds = 0;
      currentPositionSeconds = 0;
      overlayTextController.clear();
      transcript = '';
      transcriptApproved = false;
      transcriptController.clear();
      ideas = '';
      caption = '';
      topic = '';
      hashtags = '';
      voiceResult = '';
      voiceFilePath = '';
      voiceLibrary = [];
      clipsFilter = workspace;
      status = 'فضای جدید را انتخاب کنید.';
    });
  }

  Widget workspaceSelectionPage() => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.auto_awesome, color: gold, size: 54),
                const SizedBox(height: 12),
                const Center(child: Text('AVHA', style: TextStyle(
                  color: gold, fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 4,
                ))),
                const SizedBox(height: 5),
                const Center(child: Text('AI CONTENT STUDIO', style: TextStyle(
                  color: Colors.white54, fontSize: 11, letterSpacing: 3,
                ))),
                const SizedBox(height: 14),
                const Center(child: Text('خلق کن، متفاوت باش.', style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w600,
                ))),
                const SizedBox(height: 10),
                const Center(child: Text('برای شروع، نوع پروژه خود را انتخاب کنید.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white60))),
                const SizedBox(height: 30),
                modeCard('فضای شخصی', 'برای ولاگ، سفر و محتوای شبکه‌های اجتماعی',
                    Icons.person_outline, blue),
                const SizedBox(height: 14),
                modeCard('فضای کاری', 'برای پروژه‌ها، برند و محتوای کسب‌وکار',
                    Icons.business_center_outlined, gold),
                const SizedBox(height: 22),
                const Center(child: Text('فضاها و فایل‌های ذخیره‌شده از یکدیگر جدا هستند.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 11))),
              ],
            ),
          ),
        ),
      );

  Widget homePage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('AVHA', style: TextStyle(color: gold, fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  Text('AI CONTENT STUDIO', style: TextStyle(color: Colors.white54, fontSize: 9, letterSpacing: 2)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: workspace == 'کاری' ? gold.withOpacity(.14) : blue.withOpacity(.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: workspace == 'کاری' ? gold : blue)),
                child: Text(workspace == 'کاری' ? 'فضای کاری' : 'فضای شخصی',
                  style: TextStyle(color: workspace == 'کاری' ? gold : blue, fontSize: 11)),
              ),
              IconButton(
                tooltip: 'تغییر فضا',
                onPressed: changeWorkspace,
                icon: const Icon(Icons.swap_horiz, color: gold, size: 27),
              ),
              IconButton(
                tooltip: 'تنظیمات',
                onPressed: () => go(4),
                icon: const Icon(Icons.settings_outlined, color: gold, size: 27),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('سلام، کاربر عزیز 👋', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text('به AVHA خوش آمدی؛ آماده‌ای چیزی متفاوت خلق کنی؟',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => go(6),
            icon: const Icon(Icons.folder_open, color: gold),
            label: const Text('کلیپ‌های من'),
          ),
          const SizedBox(height: 22),
          const Text('شروع سریع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          card(child: Column(children: [
            Row(children: [
              const Icon(Icons.video_library_outlined, color: gold, size: 30),
              const SizedBox(width: 10),
              const Expanded(child: Text('ویدئوی خود را انتخاب کن')),
              TextButton(onPressed: busy ? null : pickVideo, child: const Text('انتخاب ویدئو')),
            ]),
            if (videoFile != null) ...[
              const SizedBox(height: 10),
              videoPreview(),
              const SizedBox(height: 7),
              Text(videoFile!.path.split(Platform.pathSeparator).last,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
              const SizedBox(height: 10),
              goldButton('رفتن به محیط تدوین', () => go(5), icon: Icons.movie_edit),
            ],
          ])),
          const SizedBox(height: 18),
          const Text('ابزارهای هوشمند', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          featureRow(Icons.subtitles, 'زیرنویس هوشمند', 'تبدیل گفتار ویدئو به متن', () => go(1), blue),
          featureRow(Icons.graphic_eq, 'متن به گفتار', 'تولید صدای فارسی', () => go(2), purple),
          featureRow(Icons.lightbulb_outline, 'ایده و کپشن', 'عنوان، سناریو، کپشن و هشتگ', () => go(3), gold),
          const SizedBox(height: 14),
          card(child: Row(children: [
            const Icon(Icons.info_outline, color: gold),
            const SizedBox(width: 10),
            Expanded(child: Text(status, style: const TextStyle(color: Colors.white70))),
          ])),
        ],
      );

  Widget featureRow(IconData icon, String title, String subtitle, VoidCallback onTap, Color color) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: card(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: color, size: 29),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            trailing: const Icon(Icons.chevron_left),
            onTap: onTap,
          ),
        ),
      );

  Widget captionsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('استودیوی زیرنویس', subtitle: 'اول متن را اصلاح و تأیید کن؛ سپس ظاهر زیرنویس را تنظیم کن.'),
          card(child: Column(children: [
            goldButton('استخراج متن از ویدئو', videoFile == null ? null : transcribe, icon: Icons.subtitles),
            const SizedBox(height: 12),
            TextFormField(
              controller: transcriptController,
              maxLines: 8,
              onChanged: (v) => setState(() {
                transcript = v;
                transcriptApproved = false;
                scheduleProjectAutosave();
              }),
              decoration: const InputDecoration(
                hintText: 'متن تشخیص‌داده‌شده را اینجا اصلاح کن؛ مثلاً کناف، تراز سانت و ام‌دی‌اف...',
                labelText: 'متن قابل ویرایش زیرنویس',
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Icon(transcriptApproved ? Icons.verified : Icons.edit_note,
                  color: transcriptApproved ? Colors.greenAccent : gold),
              const SizedBox(width: 8),
              Expanded(child: Text(
                transcriptApproved ? 'متن تأیید شده؛ هوش مصنوعی از همین متن استفاده می‌کند.'
                    : 'قبل از ساخت کپشن و ایده، متن را بررسی و تأیید کن.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              )),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: busy || transcript.trim().isEmpty ? null : correctTranscript,
                icon: const Icon(Icons.spellcheck, color: gold),
                label: const Text('اصلاح هوشمند متن'),
              )),
              const SizedBox(width: 8),
              Expanded(child: goldButton(
                transcriptApproved ? 'متن تأیید شد' : 'تأیید متن',
                transcript.trim().isEmpty ? null : approveTranscript,
                icon: Icons.check_circle_outline,
              )),
            ]),
          ])),
          const SizedBox(height: 16),
          sectionTitle('طراحی و جایگاه زیرنویس'),
          if (videoFile != null) ...[
            videoPreview(height: 230),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('برای جابه‌جایی، متن زیرنویس را روی تصویر به هر جهت بکش.',
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
            ),
          ] else
            card(child: const Text('برای دیدن پیش‌نمایش، ابتدا یک ویدئو انتخاب کن.')),
          const SizedBox(height: 12),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('اندازه فونت: ${subtitleFontSize.round()}',
                style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            Slider(
              value: subtitleFontSize,
              min: 12,
              max: 42,
              divisions: 15,
              activeColor: gold,
              onChanged: (v) => setState(() { subtitleFontSize = v; scheduleProjectAutosave(); }),
            ),
            DropdownButtonFormField<String>(
              value: subtitleFontFamily,
              decoration: const InputDecoration(labelText: 'نوع فونت'),
              items: const [
                DropdownMenuItem(value: 'پیش‌فرض', child: Text('پیش‌فرض')),
                DropdownMenuItem(value: 'serif', child: Text('سریف')),
                DropdownMenuItem(value: 'monospace', child: Text('تک‌فاصله')),
              ],
              onChanged: (v) { if (v != null) setState(() { subtitleFontFamily = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleColorChoice,
              decoration: const InputDecoration(labelText: 'رنگ نوشته'),
              items: ['سفید', 'طلایی', 'زرد', 'آبی', 'مشکی']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleColorChoice = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleBackgroundChoice,
              decoration: const InputDecoration(labelText: 'پس‌زمینه زیرنویس'),
              items: ['نیمه‌شفاف', 'پررنگ', 'بدون پس‌زمینه']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleBackgroundChoice = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleAnimation,
              decoration: const InputDecoration(labelText: 'نحوه نمایش متن'),
              items: ['یک‌جا', 'حرف‌به‌حرف', 'کلمه‌به‌کلمه', 'برجسته‌سازی کلمه فعال']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleAnimation = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            Text('موقعیت عمودی: ${(subtitleVerticalPosition * 100).round()}%',
                style: const TextStyle(color: Colors.white70)),
            Slider(
              value: subtitleVerticalPosition,
              min: -0.9,
              max: 0.9,
              activeColor: gold,
              onChanged: (v) => setState(() { subtitleVerticalPosition = v; scheduleProjectAutosave(); }),
            ),
            const SizedBox(height: 8),
            Text('موقعیت افقی: ${(subtitleHorizontalPosition * 100).round()}%',
                style: const TextStyle(color: Colors.white70)),
            Slider(
              value: subtitleHorizontalPosition,
              min: -0.9,
              max: 0.9,
              activeColor: gold,
              onChanged: (v) => setState(() { subtitleHorizontalPosition = v; scheduleProjectAutosave(); }),
            ),
          ])),
          const SizedBox(height: 12),
          card(child: Text(
            subtitleCues.isNotEmpty
                ? 'زمان‌بندی زیرنویس از تشخیص گفتار دریافت شده است. پس از تأیید متن، زیرنویس در خروجی MP4 چسبانده می‌شود.'
                : 'اگر زمان‌بندی کلمه‌ای از سرویس دریافت نشود، پس از تأیید متن زمان‌بندی تقریبی ساخته می‌شود.',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          )),
        ],
      );

  Widget voicePage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('تبدیل متن به صدا', subtitle: 'متن خود را با صدای فارسی به فایل صوتی تبدیل کن.'),
          TextField(
            controller: voiceController,
            maxLines: 7,
            decoration: const InputDecoration(hintText: 'متن موردنظر برای تبدیل به صدا...'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: selectedVoice,
            decoration: const InputDecoration(labelText: 'صدای گوینده'),
            items: const [
              DropdownMenuItem(value: 'fa-IR-FaridNeural', child: Text('صدای مرد')),
              DropdownMenuItem(value: 'fa-IR-DilaraNeural', child: Text('صدای زن')),
            ],
            onChanged: (v) { if (v != null) setState(() { selectedVoice = v; scheduleProjectAutosave(); }); },
          ),
          const SizedBox(height: 14),
          goldButton('تولید فایل صوتی', createVoice, icon: Icons.graphic_eq),
          if (voiceResult.isNotEmpty) ...[
            const SizedBox(height: 14),
            card(child: SelectableText(voiceResult, style: const TextStyle(color: gold))),
          ],
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: Text('فایل‌های صوتی من', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: loadVoiceLibrary, tooltip: 'به‌روزرسانی', icon: const Icon(Icons.refresh, color: gold)),
          ]),
          Text('فایل‌های ساخته‌شده در پوشه اختصاصی AVHA نگهداری می‌شوند.', style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 10),
          if (voiceLibrary.isEmpty)
            card(child: const Row(children: [
              Icon(Icons.audio_file_outlined, color: gold, size: 30),
              SizedBox(width: 10),
              Expanded(child: Text('هنوز فایل صوتی ذخیره‌شده‌ای نداری.')),
            ]))
          else
            ...voiceLibrary.map((file) {
              final name = file.path.split(Platform.pathSeparator).last;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: card(child: Row(children: [
                  const Icon(Icons.audio_file, color: gold, size: 30),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${(file.lengthSync() / 1024).toStringAsFixed(0)} KB', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ])),
                  IconButton(
                    tooltip: currentlyPlayingVoice == file.path ? 'توقف پخش' : 'پخش فایل',
                    onPressed: () => playVoiceFile(file),
                    icon: Icon(currentlyPlayingVoice == file.path ? Icons.stop_circle_outlined : Icons.play_circle_outline, color: gold),
                  ),
                  IconButton(tooltip: 'ذخیره در دستگاه', onPressed: () => saveVoiceFile(file), icon: const Icon(Icons.save_alt, color: blue)),
                  IconButton(tooltip: 'حذف فایل', onPressed: () => deleteVoiceFile(file), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
                ])),
              );
            }),
        ],
      );

  Widget aiPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('استودیوی هوشمند AI', subtitle: 'برای فضای ${workspace == 'کاری' ? 'کاری' : 'شخصی'} محتوای مناسب بساز.'),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.psychology_alt, color: purple, size: 48),
            const SizedBox(height: 8),
            const Text('تولید ایده، سناریو، کپشن و هشتگ', textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            goldButton('ساخت محتوای پیشنهادی', (transcript.trim().isEmpty || !transcriptApproved) ? null : createIdeas),
          ])),
          const SizedBox(height: 14),
          if (topic.isNotEmpty) resultCard('عنوان پیشنهادی', topic),
          if (ideas.isNotEmpty) resultCard('ایده و سناریو', ideas),
          if (caption.isNotEmpty) resultCard('کپشن', caption),
          if (hashtags.isNotEmpty) resultCard('هشتگ‌ها', hashtags),
          if (transcript.trim().isEmpty || !transcriptApproved)
            const Padding(
              padding: EdgeInsets.only(top: 15),
              child: Text('ابتدا در بخش زیرنویس، متن را اصلاح و تأیید کن.',
                  style: TextStyle(color: Colors.white54)),
            ),
        ],
      );

  Widget resultCard(String title, String value) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SelectableText(value),
        ])),
      );

  Widget projectsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(children: [
            IconButton(onPressed: () => go(0), icon: const Icon(Icons.arrow_forward, color: gold)),
            const Expanded(child: Text('پروژه‌های من', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          ]),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              showAllProjects ? 'نمایش همه پروژه‌های شخصی و کاری.' : 'فایل‌های ذخیره‌شده در فضای ${workspace == 'کاری' ? 'کاری' : 'شخصی'}.',
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('فضای جاری'), selected: !showAllProjects,
                onSelected: (_) => setState(() => showAllProjects = false), selectedColor: gold.withOpacity(.22)),
            ChoiceChip(label: const Text('همه پروژه‌ها'), selected: showAllProjects,
                onSelected: (_) => setState(() => showAllProjects = true), selectedColor: gold.withOpacity(.22)),
          ]),
          const SizedBox(height: 10),
          if (clipsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).isEmpty)
            card(child: const Column(children: [
              Icon(Icons.video_library_outlined, color: gold, size: 42),
              SizedBox(height: 8),
              Text('هنوز کلیپی در این فضا ذخیره نشده است.'),
              SizedBox(height: 6),
              Text('از محیط تدوین، گزینه «ذخیره در کلیپ‌های من» را بزن.',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            ]))
          else
            ...clipsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).map((file) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: card(child: Row(children: [
                const Icon(Icons.video_file_outlined, color: gold, size: 34),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(file.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(1)} مگابایت • ${clipWorkspace(file) == 'کاری' ? 'کاری' : 'شخصی'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                IconButton(tooltip: 'پخش و تدوین', onPressed: () => openClip(file),
                  icon: const Icon(Icons.play_circle_outline, color: gold)),
                PopupMenuButton<String>(
                  onSelected: (v) { if (v == 'rename') renameClip(file); if (v == 'delete') deleteClip(file); },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('تغییر نام')),
                    PopupMenuItem(value: 'delete', child: Text('حذف')),
                  ],
                ),
              ])),
            )),
          const SizedBox(height: 16),
          const Text('خروجی‌های نهایی MP4', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (exportsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).isEmpty)
            card(child: const Text('هنوز خروجی نهایی در این فضا ساخته نشده است.',
                style: TextStyle(color: Colors.white60)))
          else
            ...exportsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).map((file) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: card(child: Row(children: [
                const Icon(Icons.movie_creation_outlined, color: gold, size: 32),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(file.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(1)} مگابایت • ${clipWorkspace(file) == 'کاری' ? 'کاری' : 'شخصی'}',
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                IconButton(tooltip: 'اشتراک‌گذاری', onPressed: () => shareVideoFile(file),
                    icon: const Icon(Icons.share_outlined, color: gold)),
                IconButton(tooltip: 'حذف خروجی', onPressed: () => deleteExportFile(file),
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ])),
            )),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () async {
            await loadClipsLibrary();
            await loadExportsLibrary();
          }, icon: const Icon(Icons.refresh), label: const Text('به‌روزرسانی کتابخانه')),
        ],
      );

  Widget _timelineTrack(String title, String detail, Color color, IconData icon, double duration) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(children: [
          SizedBox(width: 88, child: Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis)),
          ])),
          Expanded(child: Container(
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withOpacity(.55)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            alignment: Alignment.centerRight,
            child: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
          )),
          const SizedBox(width: 6),
          SizedBox(width: 38, child: Text('${duration.toStringAsFixed(0)}s',
              textAlign: TextAlign.left, style: const TextStyle(color: Colors.white38, fontSize: 9))),
        ]),
      );

  Widget editorPage() {
    final controller = videoController;
    final duration = controller?.value.isInitialized == true
        ? controller!.value.duration.inMilliseconds / 1000.0 : 0.0;
    final canEdit = videoFile != null && controller != null && controller.value.isInitialized && duration > 0;
    final safeStart = duration > 0 ? trimStartSeconds.clamp(0.0, duration).toDouble() : 0.0;
    final safeEnd = duration > 0 ? (trimEndSeconds <= safeStart ? duration : trimEndSeconds.clamp(safeStart, duration).toDouble()) : 0.0;
    final playhead = duration > 0 ? currentPositionSeconds.clamp(0.0, duration).toDouble() : 0.0;
    final timeLabel = (double value) => '${(value ~/ 60).toString().padLeft(2, '0')}:${(value.floor() % 60).toString().padLeft(2, '0')}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          IconButton(onPressed: () => go(0), icon: const Icon(Icons.arrow_forward, color: gold)),
          const Expanded(child: Text('استودیوی تدوین AVHA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          IconButton(tooltip: 'ذخیره پروژه', onPressed: saveCurrentClipToLibrary,
              icon: const Icon(Icons.save_outlined, color: gold)),
        ]),
        if (!canEdit) ...[
          card(child: const Column(children: [
            Icon(Icons.movie_creation_outlined, color: gold, size: 44),
            SizedBox(height: 8),
            Text('برای شروع، یک ویدئو انتخاب کن.'),
          ])),
          const SizedBox(height: 10),
          goldButton('انتخاب ویدئو', pickVideo, icon: Icons.video_library),
        ] else ...[
          card(padding: const EdgeInsets.all(9), child: Column(children: [
            videoPreview(height: 245),
            const SizedBox(height: 8),
            Row(children: [
              Text(timeLabel(playhead), style: const TextStyle(color: gold)),
              const Spacer(),
              IconButton(
                tooltip: controller.value.isPlaying ? 'توقف' : 'پخش',
                onPressed: () => setState(() {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    if (currentPositionSeconds >= safeEnd) controller.seekTo(Duration(milliseconds: (safeStart * 1000).round()));
                    controller.play();
                  }
                }),
                icon: Icon(controller.value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                    color: gold, size: 34),
              ),
              Text(timeLabel(duration), style: const TextStyle(color: Colors.white54)),
            ]),
            Slider(
              value: playhead.clamp(safeStart, safeEnd).toDouble(),
              min: safeStart,
              max: safeEnd,
              activeColor: gold,
              onChanged: (value) {
                setState(() => currentPositionSeconds = value);
                controller.seekTo(Duration(milliseconds: (value * 1000).round()));
              },
            ),
          ])),
          const SizedBox(height: 12),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تایم‌لاین چندلایه', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('نوار زمان را جابه‌جا کن، ابتدا و انتهای خروجی را مشخص کن و لایه‌های صدا، متن و زیرنویس را مدیریت کن.',
                style: TextStyle(color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 12),
            Row(children: [
              Text('بزرگ‌نمایی تایم‌لاین ${timelineZoom.toStringAsFixed(1)}×', style: const TextStyle(fontSize: 11)),
              Expanded(child: Slider(
                value: timelineZoom, min: 0.5, max: 2.5, divisions: 8, activeColor: gold,
                onChanged: (v) => setState(() { timelineZoom = v; scheduleProjectAutosave(); }),
              )),
            ]),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Builder(builder: (context) {
                final timelineWidth = (duration * 44 * timelineZoom)
                    .clamp(420.0, 1800.0).toDouble();
                final playheadX = (timelineWidth * playhead / duration)
                    .clamp(0.0, timelineWidth).toDouble();
                void seekFromTimeline(double dx) {
                  final next = (dx / timelineWidth * duration)
                      .clamp(safeStart, safeEnd).toDouble();
                  setState(() => currentPositionSeconds = next);
                  controller.seekTo(Duration(milliseconds: (next * 1000).round()));
                }
                return SizedBox(
                  width: timelineWidth,
                  child: Stack(
                    children: [
                      Column(children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) => seekFromTimeline(details.localPosition.dx),
                          onHorizontalDragUpdate: (details) => seekFromTimeline(details.localPosition.dx),
                          child: SizedBox(
                            height: 24,
                            child: Stack(children: [
                              Align(alignment: Alignment.centerLeft, child: Text('00:00', style: const TextStyle(color: Colors.white38, fontSize: 9))),
                              Align(alignment: Alignment.center, child: Text(timeLabel(duration / 2), style: const TextStyle(color: Colors.white38, fontSize: 9))),
                              Align(alignment: Alignment.centerRight, child: Text(timeLabel(duration), style: const TextStyle(color: Colors.white38, fontSize: 9))),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 5),
                        _timelineTrack('ویدئو', '${videoFile!.uri.pathSegments.last} • ${removedRanges.length} حذف', gold, Icons.video_file, duration),
                        _timelineTrack('موسیقی', musicFile?.uri.pathSegments.last ?? 'برای افزودن موسیقی لمس کن', blue, Icons.music_note, duration),
                        _timelineTrack('نریشن', voiceTrackFile?.uri.pathSegments.last ?? 'از کتابخانه صدا انتخاب کن', purple, Icons.record_voice_over, duration),
                        _timelineTrack('زیرنویس', transcriptApproved ? '${subtitleCues.length} قطعه زمان‌بندی‌شده' : 'متن تأیید نشده', purple, Icons.subtitles, duration),
                        _timelineTrack('متن', overlayTextController.text.isEmpty ? 'بدون نوشته اضافه' : overlayTextController.text, Colors.tealAccent, Icons.text_fields, duration),
                      ]),
                      Positioned(
                        left: playheadX, top: 0, bottom: 0,
                        child: IgnorePointer(
                          child: Container(width: 2, color: gold.withOpacity(.9)),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const Divider(color: Colors.white12, height: 22),
            Text('محدوده برش: ${timeLabel(safeStart)} تا ${timeLabel(safeEnd)}',
                style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            RangeSlider(
              values: RangeValues(safeStart, safeEnd),
              min: 0,
              max: duration,
              activeColor: gold,
              inactiveColor: Colors.white24,
              onChanged: (values) => setState(() {
                trimStartSeconds = values.start;
                trimEndSeconds = values.end;
                if (currentPositionSeconds < values.start || currentPositionSeconds > values.end) {
                  currentPositionSeconds = values.start;
                  controller.seekTo(Duration(milliseconds: (values.start * 1000).round()));
                }
                scheduleProjectAutosave();
              }),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  trimStartSeconds = 0;
                  trimEndSeconds = duration;
                  removedRanges = [];
                  splitPoints = [];
                  scheduleProjectAutosave();
                }),
                icon: const Icon(Icons.restart_alt), label: const Text('بازنشانی برش‌ها'),
              ),
              OutlinedButton.icon(
                onPressed: addSplitPoint,
                icon: const Icon(Icons.content_cut, color: gold), label: const Text('تقسیم در محل پخش'),
              ),
              OutlinedButton.icon(
                onPressed: splitPoints.isEmpty ? null : deleteSelectedSegment,
                icon: const Icon(Icons.delete_sweep, color: Colors.redAccent), label: const Text('حذف قطعه بین دو مرز'),
              ),
              OutlinedButton.icon(
                onPressed: addMusicTrack,
                icon: const Icon(Icons.library_music, color: blue), label: const Text('افزودن موسیقی'),
              ),
              OutlinedButton.icon(
                onPressed: addVoiceTrack,
                icon: const Icon(Icons.record_voice_over, color: purple), label: const Text('افزودن نریشن'),
              ),
            ]),
            if (splitPoints.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('نقاط تقسیم (برای جابه‌جایی نشانگر لمس کن):', style: TextStyle(color: Colors.white60, fontSize: 11)),
              Wrap(spacing: 6, children: splitPoints.map((point) => ActionChip(
                label: Text('${point.toStringAsFixed(1)}s'),
                onPressed: () {
                  setState(() => currentPositionSeconds = point);
                  controller.seekTo(Duration(milliseconds: (point * 1000).round()));
                },
                backgroundColor: gold.withOpacity(.16),
              )).toList()),
            ],
            if (removedRanges.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('${removedRanges.length} قطعه برای حذف علامت‌گذاری شده', style: const TextStyle(color: Colors.redAccent, fontSize: 11))),
                TextButton.icon(onPressed: undoLastDeletedSegment, icon: const Icon(Icons.undo), label: const Text('برگرداندن آخرین حذف')),
              ]),
            ],
            if (musicFile != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(musicFile!.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: blue, fontSize: 11))),
                IconButton(onPressed: removeMusicTrack, tooltip: 'حذف موسیقی', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ]),
              Text('بلندی موسیقی: ${(musicVolume * 100).round()}٪', style: const TextStyle(fontSize: 11)),
              Slider(value: musicVolume, min: 0, max: 1, activeColor: blue,
                  onChanged: (v) => setState(() { musicVolume = v; scheduleProjectAutosave(); })),
            ],
            Text('صدای اصلی ویدئو: ${(originalVolume * 100).round()}٪', style: const TextStyle(fontSize: 11)),
            Slider(value: originalVolume, min: 0, max: 1, activeColor: gold,
                onChanged: (v) => setState(() { originalVolume = v; scheduleProjectAutosave(); })),
            if (voiceTrackFile != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(voiceTrackFile!.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: purple, fontSize: 11))),
                IconButton(onPressed: removeVoiceTrack, tooltip: 'حذف نریشن', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ]),
              Text('بلندی نریشن: ${(voiceTrackVolume * 100).round()}٪', style: const TextStyle(fontSize: 11)),
              Slider(value: voiceTrackVolume, min: 0, max: 1, activeColor: purple,
                  onChanged: (v) => setState(() { voiceTrackVolume = v; scheduleProjectAutosave(); })),
            ],
          ])),
          const SizedBox(height: 12),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('لایه متن روی تصویر', style: TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: overlayTextController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'متن دلخواه', hintText: 'مثلاً عنوان یا نام پروژه...'),
              onChanged: (_) { setState(() {}); scheduleProjectAutosave(); },
            ),
          ])),
          const SizedBox(height: 12),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تنظیمات خروجی', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            dropdownSetting('کیفیت خروجی', outputQuality, ['720p', '1080p', '2K', '4K'],
                (v) => setState(() { outputQuality = v; scheduleProjectAutosave(); })),
            dropdownSetting('ابعاد ویدئو', aspectRatio, ['9:16', '16:9', '1:1', '4:5'],
                (v) => setState(() { aspectRatio = v; scheduleProjectAutosave(); })),
            const SizedBox(height: 8),
            goldButton('ساخت خروجی نهایی MP4', exportFinalVideo, icon: Icons.file_download_outlined),
            if (lastExportedPath.isNotEmpty && lastExportedWorkspace == workspace) ...[
              const SizedBox(height: 7),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : shareExportedVideo,
                  icon: const Icon(Icons.share_outlined, color: gold),
                  label: const Text('اشتراک‌گذاری آخرین خروجی'),
                ),
              ),
            ],
            const SizedBox(height: 6),
            OutlinedButton.icon(onPressed: saveCurrentClipToLibrary,
                icon: const Icon(Icons.save_outlined, color: gold), label: const Text('ذخیره پروژه برای ادامه بعداً')),
          ])),
        ],
      ],
    );
  }

  void showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('متوجه شدم'))],
      ),
    );
  }

  Widget settingsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('تنظیمات', subtitle: 'شخصی‌سازی تجربه استفاده از AVHA'),
          card(child: Row(children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(color: gold.withOpacity(.15), shape: BoxShape.circle),
              child: const Icon(Icons.person_outline, color: gold, size: 30),
            ),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('کاربر AVHA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              Text('بدون نیاز به حساب کاربری', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ])),
            const Icon(Icons.check_circle, color: Colors.green),
          ])),
          const SizedBox(height: 12),
          settingsGroup('تنظیمات تدوین', Icons.movie_outlined, [
            dropdownSetting('کیفیت پیش‌فرض خروجی', outputQuality, ['720p', '1080p', '2K', '4K'],
                (v) => setState(() { outputQuality = v; scheduleProjectAutosave(); })),
            dropdownSetting('نسبت تصویر پیش‌فرض', aspectRatio, ['9:16', '16:9', '1:1', '4:5'],
                (v) => setState(() { aspectRatio = v; scheduleProjectAutosave(); })),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ذخیره خودکار پروژه‌ها'),
              subtitle: const Text('ذخیره خودکار تغییرات پروژه‌هایی که در کتابخانه ذخیره شده‌اند'),
              value: autoSave,
              activeColor: gold,
              onChanged: (v) => setState(() => autoSave = v),
            ),
          ]),
          settingsGroup('هوش مصنوعی', Icons.psychology_outlined, [
            dropdownSetting('لحن متن', aiTone, ['دوستانه', 'رسمی', 'تبلیغاتی', 'صمیمی'],
                (v) => setState(() { aiTone = v; scheduleProjectAutosave(); })),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('صدای گوینده'),
              subtitle: Text(selectedVoice == 'fa-IR-FaridNeural' ? 'صدای مرد' : 'صدای زن'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => setState(() {
                selectedVoice = selectedVoice == 'fa-IR-FaridNeural'
                    ? 'fa-IR-DilaraNeural' : 'fa-IR-FaridNeural';
                scheduleProjectAutosave();
              }),
            ),
          ]),
          settingsGroup('فضای ذخیره‌سازی', Icons.storage_outlined, [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('مجلد پروژه‌ها و خروجی‌ها'),
              subtitle: Text('فایل‌ها در پوشه AVHA و جداگانه برای هر فضا ذخیره می‌شوند.'),
            ),
          ]),
          settingsGroup('درباره AVHA', Icons.info_outline, [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('AVHA – AI Content Studio'),
              subtitle: Text('خلق کن، متفاوت باش.'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('ابوالفضل هاشمی'),
              subtitle: Text('Founder & Creator | ایده‌پرداز و سازنده AVHA'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.camera_alt_outlined, color: gold),
              title: const Text('اینستاگرام سازنده'),
              subtitle: const Text('@aboalfazl7852'),
              onTap: () => showInfo('اینستاگرام سازنده', 'https://www.instagram.com/aboalfazl7852/'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('نسخه برنامه'),
              subtitle: Text('نسخه آزمایشی توسعه'),
            ),
          ]),
          const SizedBox(height: 12),
          const Center(child: Text('حساب کاربری، کد ورود و رمز عبور فعلاً در برنامه وجود ندارد.',
              style: TextStyle(color: Colors.white38, fontSize: 11))),
        ],
      );

  Widget settingsGroup(String title, IconData icon, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: gold),
            const SizedBox(width: 9),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const Divider(height: 22, color: Colors.white12),
          ...children,
        ])),
      );

  Widget dropdownSetting(String title, String value, List<String> options, ValueChanged<String> onChanged) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(labelText: title, isDense: true),
          items: options.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) { if (v != null) onChanged(v); },
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!workspaceSelected) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(child: workspaceSelectionPage()),
        ),
      );
    }
    final pages = [
      homePage(),
      captionsPage(),
      voicePage(),
      aiPage(),
      settingsPage(),
      editorPage(),
      projectsPage(),
    ];
    final safeTab = tab.clamp(0, pages.length - 1) as int;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Stack(children: [
            IndexedStack(index: safeTab, children: pages),
            if (busy)
              Container(
                color: Colors.black54,
                child: Center(
                  child: Card(
                    color: panel,
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const CircularProgressIndicator(color: gold),
                        const SizedBox(height: 14),
                        Text(status, textAlign: TextAlign.center),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        bottomNavigationBar: tab <= 4
            ? NavigationBar(
                backgroundColor: panel,
                indicatorColor: gold.withOpacity(.18),
                selectedIndex: tab,
                onDestinationSelected: (i) => go(i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: gold), label: 'خانه'),
                  NavigationDestination(icon: Icon(Icons.subtitles_outlined), selectedIcon: Icon(Icons.subtitles, color: gold), label: 'زیرنویس'),
                  NavigationDestination(icon: Icon(Icons.record_voice_over_outlined), selectedIcon: Icon(Icons.record_voice_over, color: gold), label: 'صدا'),
                  NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome, color: gold), label: 'هوش مصنوعی'),
                  NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings, color: gold), label: 'تنظیمات'),
                ],
              )
            : null,
      ),
    );
  }
}
