import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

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


class TextOverlayLayer {
  TextOverlayLayer({
    required this.id,
    required this.text,
    required this.start,
    required this.end,
    this.x = 0.0,
    this.y = -0.55,
    this.fontSize = 26.0,
    this.color = 'Ø³ÙÛŒØ¯',
    this.background = 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù',
    this.effect = 'Ù…Ø­Ùˆ ØªØ¯Ø±ÛŒØ¬ÛŒ',
    this.fontFamily = 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶',
    this.bold = true,
  });

  final String id;
  String text;
  double start;
  double end;
  double x;
  double y;
  double fontSize;
  String color;
  String background;
  String effect;
  String fontFamily;
  bool bold;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'start': start,
        'end': end,
        'x': x,
        'y': y,
        'fontSize': fontSize,
        'color': color,
        'background': background,
        'effect': effect,
        'fontFamily': fontFamily,
        'bold': bold,
      };

  factory TextOverlayLayer.fromJson(Map<String, dynamic> json) {
    final start = ((json['start'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 86399.9).toDouble();
    final end = (json['end'] as num?)?.toDouble() ?? (start + 5.0);
    final savedColor = (json['color'] ?? 'Ø³ÙÛŒØ¯').toString();
    final savedBackground = (json['background'] ?? 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù').toString();
    final savedEffect = (json['effect'] ?? 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª').toString();
    final savedFont = (json['fontFamily'] ?? 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶').toString();
    return TextOverlayLayer(
      id: (json['id'] ?? DateTime.now().microsecondsSinceEpoch).toString(),
      text: (json['text'] ?? '').toString(),
      start: start.clamp(0.0, 86400.0).toDouble(),
      end: end.clamp(start + 0.05, 86400.0).toDouble(),
      x: ((json['x'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0).toDouble(),
      y: ((json['y'] as num?)?.toDouble() ?? -0.55).clamp(-1.0, 1.0).toDouble(),
      fontSize: ((json['fontSize'] as num?)?.toDouble() ?? 26.0).clamp(12.0, 80.0).toDouble(),
      color: ['Ø³ÙÛŒØ¯', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø²Ø±Ø¯', 'Ø¢Ø¨ÛŒ', 'Ù…Ø´Ú©ÛŒ'].contains(savedColor) ? savedColor : 'Ø³ÙÛŒØ¯',
      background: ['Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡', 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù', 'Ù¾Ø±Ø±Ù†Ú¯'].contains(savedBackground) ? savedBackground : 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù',
      effect: [
        'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª', 'Ù…Ø­Ùˆ ØªØ¯Ø±ÛŒØ¬ÛŒ', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ù¾Ø§ÛŒÛŒÙ†', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø¨Ø§Ù„Ø§',
        'ÙˆØ±ÙˆØ¯ Ø§Ø² Ú†Ù¾', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø±Ø§Ø³Øª', 'Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ Ù†Ø±Ù…', 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ', 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡', 'Ù¾Ø±Ø´ Ù†Ø±Ù…'
      ].contains(savedEffect) ? savedEffect : 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª',
      fontFamily: ['Ù¾ÛŒØ´â€ŒÙØ±Ø¶', 'serif', 'monospace'].contains(savedFont) ? savedFont : 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶',
      bold: json['bold'] != false,
    );
  }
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

class _ToneCurvePainter extends CustomPainter {
  const _ToneCurvePainter(this.points, this.activePoint);
  final List<double> points;
  final int activePoint;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 13.0;
    final rect = Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2);
    final grid = Paint()..color = Colors.white24..strokeWidth = .7;
    for (var i = 0; i <= 4; i++) {
      final x = rect.left + rect.width * i / 4;
      final y = rect.top + rect.height * i / 4;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = Offset(rect.left + rect.width * i / (points.length - 1), rect.bottom - rect.height * points[i]);
      if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
    }
    canvas.drawPath(path, Paint()..color = gold..style = PaintingStyle.stroke..strokeWidth = 2.4);
    for (var i = 0; i < points.length; i++) {
      final point = Offset(rect.left + rect.width * i / (points.length - 1), rect.bottom - rect.height * points[i]);
      canvas.drawCircle(point, i == activePoint ? 7 : 5, Paint()..color = i == activePoint ? Colors.white : gold);
      canvas.drawCircle(point, i == activePoint ? 7 : 5, Paint()..color = gold..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(covariant _ToneCurvePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.activePoint != activePoint;
}

class _CropSelectionPainter extends CustomPainter {
  const _CropSelectionPainter(this.cropRect);
  final Rect cropRect;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = Paint()..color = Colors.black.withOpacity(.48);
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(cropRect);
    canvas.drawPath(mask, shade);
    final border = Paint()..color = gold..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.drawRect(cropRect, border);
    final grid = Paint()..color = Colors.white70..style = PaintingStyle.stroke..strokeWidth = .7;
    for (var i = 1; i < 3; i++) {
      final x = cropRect.left + cropRect.width * i / 3;
      final y = cropRect.top + cropRect.height * i / 3;
      canvas.drawLine(Offset(x, cropRect.top), Offset(x, cropRect.bottom), grid);
      canvas.drawLine(Offset(cropRect.left, y), Offset(cropRect.right, y), grid);
    }
    final handle = Paint()..color = gold;
    final edgeHandle = Paint()..color = gold..style = PaintingStyle.stroke..strokeWidth = 3;
    for (final point in [cropRect.topLeft, cropRect.topRight, cropRect.bottomLeft, cropRect.bottomRight]) {
      canvas.drawCircle(point, 5, handle);
    }
    canvas.drawLine(Offset(cropRect.center.dx - 10, cropRect.top), Offset(cropRect.center.dx + 10, cropRect.top), edgeHandle);
    canvas.drawLine(Offset(cropRect.center.dx - 10, cropRect.bottom), Offset(cropRect.center.dx + 10, cropRect.bottom), edgeHandle);
    canvas.drawLine(Offset(cropRect.left, cropRect.center.dy - 10), Offset(cropRect.left, cropRect.center.dy + 10), edgeHandle);
    canvas.drawLine(Offset(cropRect.right, cropRect.center.dy - 10), Offset(cropRect.right, cropRect.center.dy + 10), edgeHandle);
  }

  @override
  bool shouldRepaint(covariant _CropSelectionPainter oldDelegate) => oldDelegate.cropRect != cropRect;
}

class AvhaHome extends StatefulWidget {
  const AvhaHome({super.key});

  @override
  State<AvhaHome> createState() => _AvhaHomeState();
}

class _AvhaHomeState extends State<AvhaHome> with WidgetsBindingObserver {
  int tab = 0;
  String workspace = 'Ø´Ø®ØµÛŒ';
  bool workspaceSelected = false;

  File? videoFile;
  File? activeProjectClip;
  Timer? projectAutosaveTimer;
  bool projectSaving = false;
  VideoPlayerController? videoController;
  bool busy = false;
  String status = 'Ø¨Ø±Ø§ÛŒ Ø´Ø±ÙˆØ¹ØŒ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†ÛŒØ¯.';

  String transcript = '';
  bool transcriptApproved = false;
  double subtitleFontSize = 22;
  double subtitleVerticalPosition = 0.82;
  double subtitleHorizontalPosition = 0.0;
  String subtitleColorChoice = 'Ø³ÙÛŒØ¯';
  String subtitleBackgroundChoice = 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù';
  String subtitleAnimation = 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡';
  String subtitleEffect = 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª';
  String subtitleFontFamily = 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶';
  final List<int> _tabHistory = <int>[];

  Color get subtitleColor {
    switch (subtitleColorChoice) {
      case 'Ø·Ù„Ø§ÛŒÛŒ': return gold;
      case 'Ø²Ø±Ø¯': return Colors.yellow;
      case 'Ø¢Ø¨ÛŒ': return Colors.lightBlueAccent;
      case 'Ù…Ø´Ú©ÛŒ': return Colors.black;
      default: return Colors.white;
    }
  }

  static const List<String> subtitleEffectOptions = <String>[
    'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª',
    'Ù…Ø­Ùˆ ØªØ¯Ø±ÛŒØ¬ÛŒ',
    'ÙˆØ±ÙˆØ¯ Ø§Ø² Ù¾Ø§ÛŒÛŒÙ†',
    'ÙˆØ±ÙˆØ¯ Ø§Ø² Ú†Ù¾',
    'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø±Ø§Ø³Øª',
    'Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ Ù†Ø±Ù…',
    'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ',
    'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡',
    'Ù¾Ø±Ø´ Ù†Ø±Ù…',
  ];

  void _nudgeSubtitlePosition(double dx, double dy) {
    setState(() {
      subtitleHorizontalPosition =
          (subtitleHorizontalPosition + dx).clamp(-0.9, 0.9).toDouble();
      subtitleVerticalPosition =
          (subtitleVerticalPosition + dy).clamp(-0.9, 0.9).toDouble();
      scheduleProjectAutosave();
    });
  }

  void _navigateTo(int index) {
    if (index == tab) return;
    setState(() {
      _tabHistory.add(tab);
      if (_tabHistory.length > 24) _tabHistory.removeAt(0);
      tab = index;
    });
  }

  Future<void> _navigateBack() async {
    if (busy) return;
    if (_tabHistory.isNotEmpty) {
      final previous = _tabHistory.removeLast();
      if (mounted) setState(() => tab = previous);
      return;
    }
    if (tab != 0) {
      if (mounted) setState(() => tab = 0);
      return;
    }
    await changeWorkspace();
  }

  BoxDecoration _subtitlePreviewDecoration() {
    final isGlow = subtitleEffect == 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ';
    final isBorder = subtitleEffect == 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡';
    return BoxDecoration(
      color: subtitleBackgroundChoice == 'Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡'
          ? Colors.transparent
          : Colors.black.withOpacity(
              subtitleBackgroundChoice == 'Ù¾Ø±Ø±Ù†Ú¯' ? .85 : .55),
      borderRadius: BorderRadius.circular(8),
      border: isBorder ? Border.all(color: gold.withOpacity(.9), width: 1.4) : null,
      boxShadow: isGlow
          ? [BoxShadow(color: gold.withOpacity(.75), blurRadius: 16, spreadRadius: 2)]
          : isBorder
              ? [const BoxShadow(color: Colors.black87, blurRadius: 7, offset: Offset(0, 3))]
              : const [],
    );
  }

  List<Shadow> _subtitlePreviewShadows() {
    if (subtitleEffect == 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ') {
      return [
        Shadow(color: gold.withOpacity(.95), blurRadius: 12),
        const Shadow(color: Colors.black, blurRadius: 3),
      ];
    }
    if (subtitleEffect == 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡') {
      return const [
        Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1, 2)),
        Shadow(color: Colors.black87, blurRadius: 6, offset: Offset(2, 3)),
      ];
    }
    return const [Shadow(color: Colors.black, blurRadius: 4)];
  }

  Widget _subtitleTransition(Widget child, Animation<double> animation) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    switch (subtitleEffect) {
      case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ù¾Ø§ÛŒÛŒÙ†':
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, .35), end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: animation, child: child),
        );
      case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ú†Ù¾':
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(-.35, 0), end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: animation, child: child),
        );
      case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø±Ø§Ø³Øª':
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(.35, 0), end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: animation, child: child),
        );
      case 'Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ Ù†Ø±Ù…':
      case 'Ù¾Ø±Ø´ Ù†Ø±Ù…':
        return ScaleTransition(
          scale: Tween<double>(begin: subtitleEffect == 'Ù¾Ø±Ø´ Ù†Ø±Ù…' ? .55 : .78, end: 1.0)
              .animate(CurvedAnimation(
                parent: animation,
                curve: subtitleEffect == 'Ù¾Ø±Ø´ Ù†Ø±Ù…' ? Curves.elasticOut : Curves.easeOutBack,
              )),
          child: FadeTransition(opacity: animation, child: child),
        );
      case 'Ù…Ø­Ùˆ ØªØ¯Ø±ÛŒØ¬ÛŒ':
      case 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ':
      case 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡':
      default:
        return FadeTransition(opacity: animation, child: child);
    }
  }

  Widget _subtitlePositionControls() => card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ØªÙ†Ø¸ÛŒÙ… Ø¯Ù‚ÛŒÙ‚ Ø¬Ø§ÛŒÚ¯Ø§Ù‡ Ø²ÛŒØ±Ù†ÙˆÛŒØ³',
                style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Ø§Ù†ØªÙ‚Ø§Ù„ Ø¨Ù‡ Ø¨Ø§Ù„Ø§',
                    onPressed: () => _nudgeSubtitlePosition(0, -.06),
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Ø§Ù†ØªÙ‚Ø§Ù„ Ø¨Ù‡ Ú†Ù¾',
                        onPressed: () => _nudgeSubtitlePosition(-.06, 0),
                        icon: const Icon(Icons.keyboard_arrow_left),
                      ),
                      IconButton.outlined(
                        tooltip: 'Ù‚Ø±Ø§Ø±Ú¯ÛŒØ±ÛŒ Ø¯Ø± Ù…Ø±Ú©Ø²',
                        onPressed: () => setState(() {
                          subtitleHorizontalPosition = 0;
                          subtitleVerticalPosition = 0;
                          scheduleProjectAutosave();
                        }),
                        icon: const Icon(Icons.center_focus_strong),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Ø§Ù†ØªÙ‚Ø§Ù„ Ø¨Ù‡ Ø±Ø§Ø³Øª',
                        onPressed: () => _nudgeSubtitlePosition(.06, 0),
                        icon: const Icon(Icons.keyboard_arrow_right),
                      ),
                    ],
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Ø§Ù†ØªÙ‚Ø§Ù„ Ø¨Ù‡ Ù¾Ø§ÛŒÛŒÙ†',
                    onPressed: () => _nudgeSubtitlePosition(0, .06),
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Ù…ÙˆÙ‚Ø¹ÛŒØª Ø¹Ù…ÙˆØ¯ÛŒ Ø§Ø² Ø¨Ø§Ù„Ø§: ${(((subtitleVerticalPosition + .9) / 1.8) * 100).round()}Ùª',
                style: const TextStyle(color: Colors.white70)),
            Slider(
              value: (subtitleVerticalPosition + .9) / 1.8,
              min: 0,
              max: 1,
              divisions: 40,
              activeColor: gold,
              onChanged: (v) => setState(() {
                subtitleVerticalPosition = (v * 1.8) - .9;
                scheduleProjectAutosave();
              }),
            ),
            Text('Ù…ÙˆÙ‚Ø¹ÛŒØª Ø§ÙÙ‚ÛŒ Ø§Ø² Ú†Ù¾: ${(((subtitleHorizontalPosition + .9) / 1.8) * 100).round()}Ùª',
                style: const TextStyle(color: Colors.white70)),
            Slider(
              value: (subtitleHorizontalPosition + .9) / 1.8,
              min: 0,
              max: 1,
              divisions: 40,
              activeColor: gold,
              onChanged: (v) => setState(() {
                subtitleHorizontalPosition = (v * 1.8) - .9;
                scheduleProjectAutosave();
              }),
            ),
            const Text('Ù‡Ù…Ú†Ù†ÛŒÙ† Ù…ÛŒâ€ŒØªÙˆØ§Ù†ÛŒ Ù…ØªÙ† Ø±Ø§ Ø±ÙˆÛŒ Ù¾ÛŒØ´â€ŒÙ†Ù…Ø§ÛŒØ´ Ø¨Ú¯ÛŒØ±ÛŒ Ùˆ Ø¬Ø§Ø¨Ù‡â€ŒØ¬Ø§ Ú©Ù†ÛŒ.',
                style: TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      );

  String get subtitleSample {
    final clean = transcript.trim();
    if (clean.isEmpty) return '';
    if (subtitleAnimation == 'ÛŒÚ©â€ŒØ¬Ø§') {
      return clean.length > 72 ? '${clean.substring(0, 72)}â€¦' : clean;
    }
    final c = videoController;
    final position = c?.value.position.inMilliseconds.toDouble() ?? currentPositionSeconds * 1000;
    final seconds = position / 1000.0;
    final current = subtitleCues.where((cue) => seconds >= cue.start && seconds <= cue.end).toList();
    if (current.isEmpty) {
      if (subtitleAnimation == 'ÛŒÚ©â€ŒØ¬Ø§' || subtitleCues.isEmpty) {
        final firstLine = clean.split(RegExp(r'[.!ØŸ?\n]')).first.trim();
        return firstLine.length > 72 ? '${firstLine.substring(0, 72)}â€¦' : firstLine;
      }
      return '';
    }
    final text = current.map((cue) => cue.text).join(' ').trim();
    if (subtitleAnimation == 'Ø­Ø±Ùâ€ŒØ¨Ù‡â€ŒØ­Ø±Ù' && current.length == 1) {
      final cue = current.first;
      final duration = (cue.end - cue.start).clamp(0.01, 100000.0).toDouble();
      final progress = ((seconds - cue.start) / duration).clamp(0.0, 1.0).toDouble();
      final chars = cue.text.characters.toList();
      final visible = (chars.length * progress).ceil().clamp(1, chars.length).toInt();
      return chars.take(visible).join();
    }
    return text.length > 72 ? '${text.substring(0, 72)}â€¦' : text;
  }

  InlineSpan subtitlePreviewSpan() {
    if (subtitleAnimation == 'Ø¨Ø±Ø¬Ø³ØªÙ‡â€ŒØ³Ø§Ø²ÛŒ Ú©Ù„Ù…Ù‡ ÙØ¹Ø§Ù„' && subtitleCues.isNotEmpty) {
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
  String clipsFilter = 'Ù‡Ù…Ù‡';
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
  final List<TextOverlayLayer> textOverlayLayers = <TextOverlayLayer>[];
  int selectedTextOverlayIndex = -1;
  final AudioPlayer voiceAudioPlayer = AudioPlayer();
  StreamSubscription<void>? voiceCompleteSubscription;
  String currentlyPlayingVoice = '';
  String lastExportedPath = '';
  String lastExportedWorkspace = '';

  // New files use readable Persian folder names. Legacy names remain readable
  // so files created by older AVHA versions are not lost.
  String _workspaceFolder(String value) => value == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ';

  String _legacyWorkspaceFolder(String value) => String.fromCharCodes(
        value == 'Ú©Ø§Ø±ÛŒ'
            ? [218, 169, 216, 167, 216, 177, 219, 338]
            : [216, 180, 216, 174, 216, 181, 219, 338],
      );

  String _normalizeSavedSubtitleOption(String value, String kind) {
    final legacy = <String, Map<String, String>>{
      'color': {
        String.fromCharCodes([216, 179, 217, 129, 219, 338, 216, 175]): 'Ø³ÙÛŒØ¯',
        String.fromCharCodes([216, 183, 217, 8222, 216, 167, 219, 338, 219, 338]): 'Ø·Ù„Ø§ÛŒÛŒ',
        String.fromCharCodes([216, 178, 216, 177, 216, 175]): 'Ø²Ø±Ø¯',
        String.fromCharCodes([216, 162, 216, 168, 219, 338]): 'Ø¢Ø¨ÛŒ',
        String.fromCharCodes([217, 8230, 216, 180, 218, 169, 219, 338]): 'Ù…Ø´Ú©ÛŒ',
      },
      'background': {
        String.fromCharCodes([217, 8224, 219, 338, 217, 8230, 217, 8225, 226, 8364, 338, 216, 180, 217, 129, 216, 167, 217, 129]): 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù',
        String.fromCharCodes([217, 190, 216, 177, 216, 177, 217, 8224, 218, 175]): 'Ù¾Ø±Ø±Ù†Ú¯',
        String.fromCharCodes([216, 168, 216, 175, 217, 710, 217, 8224, 32, 217, 190, 216, 179, 226, 8364, 338, 216, 178, 217, 8230, 219, 338, 217, 8224, 217, 8225]): 'Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡',
      },
      'animation': {
        String.fromCharCodes([218, 169, 217, 8222, 217, 8230, 217, 8225, 226, 8364, 338, 216, 168, 217, 8225, 226, 8364, 338, 218, 169, 217, 8222, 217, 8230, 217, 8225]): 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡',
      },
      'font': {
        String.fromCharCodes([217, 190, 219, 338, 216, 180, 226, 8364, 338, 217, 129, 216, 177, 216, 182]): 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶',
      },
    };
    return legacy[kind]?[value] ?? value;
  }
  String selectedVoice = 'fa-IR-FaridNeural';
  String selectedVoiceTone = 'warm';
  String selectedSpeechStyle = 'friendly';
  String selectedPersianAccent = 'standard';
  double voiceRateAdjustment = 0;
  double voicePitchAdjustment = 0;

  final voiceController = TextEditingController();
  final transcriptController = TextEditingController();

  // Local preferences. Login and password are intentionally not included.
  bool autoSave = true;
  String outputQuality = '1080p';
  String aspectRatio = '9:16';
  String canvasPresetLabel = 'Instagram Reels â€¢ 9:16';
  String canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†';
  String canvasBackground = 'Ù…Ø´Ú©ÛŒ';
  String videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±';
  double editFilterStrength = 1.0;
  double editBrightness = 0.0;
  double editExposure = 0.0;
  double editContrast = 1.0;
  double editHighlights = 0.0;
  double editShadows = 0.0;
  double editWhites = 0.0;
  double editBlacks = 0.0;
  double editGamma = 1.0;
  double editSaturation = 1.0;
  double editVibrance = 0.0;
  double editWarmth = 0.0;
  double editTint = 0.0;
  double editHue = 0.0;
  double editSharpness = 0.0;
  double editClarity = 0.0;
  double editDehaze = 0.0;
  double editDenoise = 0.0;
  double editGrain = 0.0;
  double editFade = 0.0;
  double editShadowWheel = 0.0;
  double editMidtoneWheel = 0.0;
  double editHighlightWheel = 0.0;
  List<double> editCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
  List<double> editRedCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
  List<double> editGreenCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
  List<double> editBlueCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
  String curveChannel = 'RGB';
  int _activeCurvePoint = 2;
  String selectedHslChannel = 'Ù‚Ø±Ù…Ø²';
  Map<String, Map<String, double>> editHslByColor = _defaultHslAdjustments();
  bool editVignette = false;
  double cropLeft = 0.0;
  double cropTop = 0.0;
  double cropWidth = 1.0;
  double cropHeight = 1.0;
  String cropRatioLock = 'Ø¢Ø²Ø§Ø¯';
  int cropRotation = 0;
  bool cropFlipHorizontal = false;
  bool cropFlipVertical = false;
  String activeEditorTool = '';
  String filterCategory = 'Ù‡Ù…Ù‡';
  String adjustCategory = 'Ù†ÙˆØ±';
  Map<String, dynamic> _editorToolSnapshotBefore = <String, dynamic>{};
  String _activeCropDrag = 'move';
  String aiTone = 'Ø¯ÙˆØ³ØªØ§Ù†Ù‡';

  static const List<String> editorFilterOptions = <String>[
    'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±', 'Ø·Ø¨ÛŒØ¹ÛŒ Ø´ÙØ§Ù', 'Ù¾ÙˆØ³Øª Ø·Ø¨ÛŒØ¹ÛŒ', 'Ø²Ù†Ø¯Ù‡', 'Ù¾Ø±Ø±Ù†Ú¯', 'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ',
    'Teal & Orange', 'Ù…ÙˆÙˆØ¯ÛŒ', 'Ø¯Ø±Ø§Ù…Ø§ØªÛŒÚ©', 'Ù‡Ø§Ù„ÛŒÙˆÙˆØ¯ÛŒ', 'Ú¯Ø±Ù…', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø³Ø±Ø¯',
    'Ø¢Ø¨ÛŒ ÛŒØ®ÛŒ', 'Ø³ÛŒØ§Ù‡â€ŒÙˆØ³ÙÛŒØ¯', 'Ù†ÙˆØ¢Ø±', 'Ø³Ù¾ÛŒØ§', 'Ø¢Ù†Ø§Ù„ÙˆÚ¯', 'ÙÛŒÙ„Ù… Û¸Û°', 'ÙÛŒÙ„Ù… Û¹Û°',
    'Ù†ÙˆØ³ØªØ§Ù„Ú˜ÛŒ Û²Û°Û±Û¶', 'Ù¾ÙˆÙ„Ø§Ø±ÙˆÛŒØ¯', 'ÙÛŒØ¯ Ù…Ø§Øª', 'Y2K', 'Ù†Ø¦ÙˆÙ†', 'Ø³Ø§ÛŒØ¨Ø±', 'Ú¯Ù„ÛŒÚ† Ø±Ù†Ú¯ÛŒ',
    'Ù¾Ø§Ø³ØªÙ„ÛŒ', 'Ø±ÙˆÛŒØ§ÛŒÛŒ', 'Ø±ÙˆØ´Ù†', 'Ù…Ø¹Ù…Ø§Ø±ÛŒ Ù„ÙˆÚ©Ø³', 'Ù†ÙˆØ± Ú¯Ø±Ù… Ø¯Ø§Ø®Ù„ÛŒ', 'Ø³ÙÛŒØ¯ Ù…ÛŒÙ†ÛŒÙ…Ø§Ù„',
    'Ø¬Ø²Ø¦ÛŒØ§Øª Ù…ØµØ§Ù„Ø­', 'Ú©Ù†ØªØ±Ø§Ø³Øª Ù…Ø¹Ù…Ø§Ø±ÛŒ',
  ];
  static const Map<String, String> editorRatioPresets = <String, String>{
    'YouTube â€¢ 16:9': '16:9',
    'YouTube Shorts â€¢ 9:16': '9:16',
    'Instagram Reels â€¢ 9:16': '9:16',
    'Instagram Story â€¢ 9:16': '9:16',
    'TikTok â€¢ 9:16': '9:16',
    'Facebook Story â€¢ 9:16': '9:16',
    'Ù¾Ø³Øª Ù…Ø±Ø¨Ø¹ÛŒ â€¢ 1:1': '1:1',
    'Ù¾Ø³Øª Ø¹Ù…ÙˆØ¯ÛŒ â€¢ 4:5': '4:5',
    'Ù¾Ø±ØªØ±Ù‡ â€¢ 3:4': '3:4',
    'Ø¹Ú©Ø§Ø³ÛŒ Ø§ÙÙ‚ÛŒ â€¢ 3:2': '3:2',
    'Ø¹Ú©Ø³ Ø§ÙÙ‚ÛŒ â€¢ 4:3': '4:3',
    'Ø¹Ù…ÙˆØ¯ÛŒ Ú©Ù„Ø§Ø³ÛŒÚ© â€¢ 2:3': '2:3',
    'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ Ø¹Ø±ÛŒØ¶ â€¢ 21:9': '21:9',
  };

  static Map<String, Map<String, double>> _defaultHslAdjustments() => {
        for (final name in ['Ù‚Ø±Ù…Ø²', 'Ù†Ø§Ø±Ù†Ø¬ÛŒ', 'Ø²Ø±Ø¯', 'Ø³Ø¨Ø²', 'ÙÛŒØ±ÙˆØ²Ù‡â€ŒØ§ÛŒ', 'Ø¢Ø¨ÛŒ', 'Ø¨Ù†ÙØ´', 'Ø³Ø±Ø®Ø§Ø¨ÛŒ'])
          name: {'hue': 0.0, 'saturation': 0.0, 'lightness': 0.0},
      };

  Map<String, Map<String, double>> _decodeHslAdjustments(dynamic raw) {
    final result = _defaultHslAdjustments();
    if (raw is! Map) return result;
    for (final entry in raw.entries) {
      final name = entry.key.toString();
      if (!result.containsKey(name) || entry.value is! Map) continue;
      final values = entry.value as Map;
      result[name] = {
        'hue': ((values['hue'] as num?)?.toDouble() ?? 0).clamp(-180.0, 180.0).toDouble(),
        'saturation': ((values['saturation'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble(),
        'lightness': ((values['lightness'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble(),
      };
    }
    return result;
  }

  double _previewHslValue(String key) {
    final entries = editHslByColor.values;
    if (entries.isEmpty) return 0;
    final average = entries.fold<double>(0, (sum, item) => sum + (item[key] ?? 0)) / entries.length;
    final selected = editHslByColor[selectedHslChannel]?[key] ?? 0;
    // Approximate selective HSL on the live mobile preview; FFmpeg uses each
    // color range independently when the final MP4 is rendered.
    return average * .5 + selected * .5;
  }

  List<double> get _selectedCurvePoints => switch (curveChannel) {
        'Ù‚Ø±Ù…Ø²' => editRedCurvePoints,
        'Ø³Ø¨Ø²' => editGreenCurvePoints,
        'Ø¢Ø¨ÛŒ' => editBlueCurvePoints,
        _ => editCurvePoints,
      };

  void _setSelectedCurvePoints(List<double> points) {
    switch (curveChannel) {
      case 'Ù‚Ø±Ù…Ø²': editRedCurvePoints = points; break;
      case 'Ø³Ø¨Ø²': editGreenCurvePoints = points; break;
      case 'Ø¢Ø¨ÛŒ': editBlueCurvePoints = points; break;
      default: editCurvePoints = points;
    }
  }

  String _defaultCanvasPresetForRatio(String ratio) {
    for (final entry in editorRatioPresets.entries) {
      if (entry.value == ratio) return entry.key;
    }
    return editorRatioPresets.keys.first;
  }

  ColorFilter get _editorPreviewColorFilter {
    final looks = <String, List<double>>{
      'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±': [0, 1, 1, 0],
      'Ø·Ø¨ÛŒØ¹ÛŒ Ø´ÙØ§Ù': [.015, 1.04, 1.08, 0],
      'Ù¾ÙˆØ³Øª Ø·Ø¨ÛŒØ¹ÛŒ': [.015, 1.02, .92, .05],
      'Ø²Ù†Ø¯Ù‡': [0, 1.12, 1.35, 0],
      'Ù¾Ø±Ø±Ù†Ú¯': [-.01, 1.22, 1.28, 0],
      'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ': [-.01, 1.16, .82, .10],
      'Teal & Orange': [-.01, 1.15, 1.08, .10],
      'Ù…ÙˆÙˆØ¯ÛŒ': [-.04, 1.24, .78, -.04],
      'Ø¯Ø±Ø§Ù…Ø§ØªÛŒÚ©': [-.025, 1.35, .92, -.03],
      'Ù‡Ø§Ù„ÛŒÙˆÙˆØ¯ÛŒ': [.015, 1.12, 1.06, .04],
      'Ú¯Ø±Ù…': [.01, 1.02, 1.03, .24],
      'Ø·Ù„Ø§ÛŒÛŒ': [.025, 1.08, 1.08, .30],
      'Ø³Ø±Ø¯': [0, 1.03, .96, -.23],
      'Ø¢Ø¨ÛŒ ÛŒØ®ÛŒ': [.02, 1.10, .90, -.35],
      'Ø³ÛŒØ§Ù‡â€ŒÙˆØ³ÙÛŒØ¯': [0, 1.08, 0, 0],
      'Ù†ÙˆØ¢Ø±': [-.025, 1.30, .06, 0],
      'Ø³Ù¾ÛŒØ§': [.02, 1.03, .58, .34],
      'Ø¢Ù†Ø§Ù„ÙˆÚ¯': [.025, .94, .82, .12],
      'ÙÛŒÙ„Ù… Û¸Û°': [.02, .96, .92, .16],
      'ÙÛŒÙ„Ù… Û¹Û°': [0, 1.04, .86, .06],
      'Ù†ÙˆØ³ØªØ§Ù„Ú˜ÛŒ Û²Û°Û±Û¶': [.02, 1.08, 1.12, .08],
      'Ù¾ÙˆÙ„Ø§Ø±ÙˆÛŒØ¯': [.04, .90, .78, .08],
      'ÙÛŒØ¯ Ù…Ø§Øª': [.035, .88, .82, .04],
      'Y2K': [.025, 1.08, 1.18, -.03],
      'Ù†Ø¦ÙˆÙ†': [0, 1.20, 1.55, -.08],
      'Ø³Ø§ÛŒØ¨Ø±': [-.015, 1.24, 1.35, -.18],
      'Ú¯Ù„ÛŒÚ† Ø±Ù†Ú¯ÛŒ': [0, 1.16, 1.30, .02],
      'Ù¾Ø§Ø³ØªÙ„ÛŒ': [.05, .91, .78, .06],
      'Ø±ÙˆÛŒØ§ÛŒÛŒ': [.06, .92, .88, .10],
      'Ø±ÙˆØ´Ù†': [.10, 1.02, 1.0, .02],
      'Ù…Ø¹Ù…Ø§Ø±ÛŒ Ù„ÙˆÚ©Ø³': [.015, 1.12, 1.02, .05],
      'Ù†ÙˆØ± Ú¯Ø±Ù… Ø¯Ø§Ø®Ù„ÛŒ': [.025, 1.05, 1.04, .18],
      'Ø³ÙÛŒØ¯ Ù…ÛŒÙ†ÛŒÙ…Ø§Ù„': [.06, 1.04, .84, .02],
      'Ø¬Ø²Ø¦ÛŒØ§Øª Ù…ØµØ§Ù„Ø­': [0, 1.20, 1.04, 0],
      'Ú©Ù†ØªØ±Ø§Ø³Øª Ù…Ø¹Ù…Ø§Ø±ÛŒ': [-.01, 1.24, .92, 0],
    };
    final look = looks[videoFilterPreset] ?? looks['Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±']!;
    final strength = editFilterStrength.clamp(0.0, 1.0);
    final presetBrightness = look[0] * strength;
    final presetContrast = 1 + (look[1] - 1) * strength;
    final presetSaturation = 1 + (look[2] - 1) * strength;
    final presetWarmth = look[3] * strength;
    // The device preview uses a fast, global approximation for selective HSL
    // and channel curves; the MP4 export applies the exact per-channel filters.
    final hslSaturation = _previewHslValue('saturation');
    final hslLightness = _previewHslValue('lightness');
    final saturation = (editSaturation * presetSaturation + editVibrance * .22 + hslSaturation * .35).clamp(0.0, 3.0).toDouble();
    final curveMid = (editCurvePoints[2] + editRedCurvePoints[2] + editGreenCurvePoints[2] + editBlueCurvePoints[2]) / 4;
    final curveContrast = 1 + (.5 - curveMid) * 1.3;
    final contrast = (editContrast * presetContrast * (1 + editSharpness * .05 + editClarity * .10 + editDehaze * .12) * curveContrast).clamp(.1, 3.0).toDouble();
    final exposure = (editExposure * .22) + (editHighlights * .045) + (editShadows * .045) + (editWhites * .035) + (editBlacks * .035) + editFade * .025;
    final brightness = (editBrightness + presetBrightness + exposure + hslLightness * .08).clamp(-1.0, 1.0) * 255;
    final warmth = (editWarmth + presetWarmth + editShadowWheel * .10 + editMidtoneWheel * .10 + editHighlightWheel * .10).clamp(-1.0, 1.0) * 30;
    final tint = editTint * 22;
    final gamma = (editGamma * (1 + editShadows * .08 - editHighlights * .05)).clamp(.35, 2.5);
    final contrastWithGamma = (contrast * (1 + (gamma - 1) * .18)).clamp(.1, 3.0).toDouble();
    final offset = 128 * (1 - contrastWithGamma) + brightness;
    return ColorFilter.matrix(<double>[
      (.213 + .787 * saturation) * contrastWithGamma,
      (.715 - .715 * saturation) * contrastWithGamma,
      (.072 - .072 * saturation) * contrastWithGamma, 0, offset + warmth,
      (.213 - .213 * saturation) * contrastWithGamma,
      (.715 + .285 * saturation) * contrastWithGamma,
      (.072 - .072 * saturation) * contrastWithGamma, 0, offset + tint,
      (.213 - .213 * saturation) * contrastWithGamma,
      (.715 - .715 * saturation) * contrastWithGamma,
      (.072 + .928 * saturation) * contrastWithGamma, 0, offset - warmth,
      0, 0, 0, 1, 0,
    ]);
  }

  ColorFilter get _editorHueColorFilter {
    final angle = (editHue + _previewHslValue('hue')) * 3.141592653589793 / 180.0;
    final c = math.cos(angle);
    final sn = math.sin(angle);
    return ColorFilter.matrix(<double>[
      .213 + c * .787 - sn * .213, .715 - c * .715 - sn * .715, .072 - c * .072 + sn * .928, 0, 0,
      .213 - c * .213 + sn * .143, .715 + c * .285 + sn * .140, .072 - c * .072 - sn * .283, 0, 0,
      .213 - c * .213 - sn * .787, .715 - c * .715 + sn * .715, .072 + c * .928 + sn * .072, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }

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
    if (decoded is! Map) throw Exception('Ù¾Ø§Ø³Ø® Ø³Ø±ÙˆØ± Ù…Ø¹ØªØ¨Ø± Ù†ÛŒØ³Øª.');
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


  TextOverlayLayer? get selectedTextOverlay =>
      selectedTextOverlayIndex >= 0 && selectedTextOverlayIndex < textOverlayLayers.length
          ? textOverlayLayers[selectedTextOverlayIndex]
          : null;

  static const List<String> _overlayEffects = <String>[
    'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª', 'Ù…Ø­Ùˆ ØªØ¯Ø±ÛŒØ¬ÛŒ', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ù¾Ø§ÛŒÛŒÙ†', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø¨Ø§Ù„Ø§',
    'ÙˆØ±ÙˆØ¯ Ø§Ø² Ú†Ù¾', 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø±Ø§Ø³Øª', 'Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ Ù†Ø±Ù…', 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ', 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡', 'Ù¾Ø±Ø´ Ù†Ø±Ù…',
  ];
  static const List<String> _overlayColors = <String>['Ø³ÙÛŒØ¯', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø²Ø±Ø¯', 'Ø¢Ø¨ÛŒ', 'Ù…Ø´Ú©ÛŒ'];
  static const List<String> _overlayBackgrounds = <String>['Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡', 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù', 'Ù¾Ø±Ø±Ù†Ú¯'];

  Color _overlayColor(String value) {
    switch (value) {
      case 'Ø·Ù„Ø§ÛŒÛŒ': return gold;
      case 'Ø²Ø±Ø¯': return Colors.yellow;
      case 'Ø¢Ø¨ÛŒ': return Colors.lightBlueAccent;
      case 'Ù…Ø´Ú©ÛŒ': return Colors.black;
      default: return Colors.white;
    }
  }

  Color _overlayBackground(String value) {
    switch (value) {
      case 'Ù¾Ø±Ø±Ù†Ú¯': return Colors.black.withOpacity(.88);
      case 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù': return Colors.black.withOpacity(.56);
      default: return Colors.transparent;
    }
  }

  void _selectTextOverlay(int index) {
    if (index < 0 || index >= textOverlayLayers.length) return;
    setState(() {
      selectedTextOverlayIndex = index;
      overlayTextController.text = textOverlayLayers[index].text;
    });
  }

  void _addTextOverlay() {
    if (textOverlayLayers.length >= 50) {
      showInfo('Ù…Ø­Ø¯ÙˆØ¯ÛŒØª Ù„Ø§ÛŒÙ‡â€ŒÙ‡Ø§', 'Ø¯Ø± Ù‡Ø± Ù¾Ø±ÙˆÚ˜Ù‡ Ø­Ø¯Ø§Ú©Ø«Ø± ÛµÛ° Ù„Ø§ÛŒÙ‡ Ù…ØªÙ† Ù…ÛŒâ€ŒØªÙˆØ§Ù†ÛŒ Ø¨Ø³Ø§Ø²ÛŒ.');
      return;
    }
    final duration = videoController?.value.isInitialized == true
        ? videoController!.value.duration.inMilliseconds / 1000.0
        : 10.0;
    final start = currentPositionSeconds.clamp(0.0, duration > 0.1 ? duration - 0.1 : duration).toDouble();
    final end = duration > start + 0.1 ? duration : start + 5.0;
    final layer = TextOverlayLayer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: 'Ù…ØªÙ† Ø¬Ø¯ÛŒØ¯',
      start: start,
      end: end,
    );
    setState(() {
      textOverlayLayers.add(layer);
      selectedTextOverlayIndex = textOverlayLayers.length - 1;
      overlayTextController.text = layer.text;
    });
    scheduleProjectAutosave();
  }

  void _updateSelectedTextOverlay(void Function(TextOverlayLayer layer) update) {
    final layer = selectedTextOverlay;
    if (layer == null) return;
    setState(() {
      update(layer);
      layer.x = layer.x.clamp(-1.0, 1.0).toDouble();
      layer.y = layer.y.clamp(-1.0, 1.0).toDouble();
      layer.fontSize = layer.fontSize.clamp(12.0, 80.0).toDouble();
      if (layer.end <= layer.start) layer.end = layer.start + 0.1;
    });
    scheduleProjectAutosave();
  }

  void _deleteSelectedTextOverlay() {
    if (selectedTextOverlay == null) return;
    setState(() {
      textOverlayLayers.removeAt(selectedTextOverlayIndex);
      selectedTextOverlayIndex = textOverlayLayers.isEmpty
          ? -1
          : selectedTextOverlayIndex.clamp(0, textOverlayLayers.length - 1).toInt();
      overlayTextController.text = selectedTextOverlay?.text ?? '';
    });
    scheduleProjectAutosave();
  }

  void _duplicateSelectedTextOverlay() {
    final layer = selectedTextOverlay;
    if (layer == null) return;
    final copy = TextOverlayLayer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: '${layer.text} (Ú©Ù¾ÛŒ)',
      start: layer.start,
      end: layer.end,
      x: (layer.x + 0.08).clamp(-1.0, 1.0).toDouble(),
      y: (layer.y + 0.08).clamp(-1.0, 1.0).toDouble(),
      fontSize: layer.fontSize,
      color: layer.color,
      background: layer.background,
      effect: layer.effect,
      fontFamily: layer.fontFamily,
      bold: layer.bold,
    );
    setState(() {
      textOverlayLayers.add(copy);
      selectedTextOverlayIndex = textOverlayLayers.length - 1;
      overlayTextController.text = copy.text;
    });
    scheduleProjectAutosave();
  }

  Widget _textOverlayPreview(TextOverlayLayer layer, int index, Size previewSize) {
    final isSelected = index == selectedTextOverlayIndex;
    final textColor = _overlayColor(layer.color);
    final effect = layer.effect;
    final shadows = effect == 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ'
        ? [Shadow(color: gold.withOpacity(.95), blurRadius: 13), const Shadow(color: Colors.black, blurRadius: 3)]
        : effect == 'Ø³Ø§ÛŒÙ‡ Ø¨Ø±Ø¬Ø³ØªÙ‡'
            ? const [Shadow(color: Colors.black, blurRadius: 3, offset: Offset(2, 3))]
            : const [Shadow(color: Colors.black87, blurRadius: 4, offset: Offset(1, 2))];
    Widget child = Container(
      key: ValueKey('${layer.id}:${layer.text}:${layer.effect}'),
      constraints: BoxConstraints(maxWidth: previewSize.width * .86),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _overlayBackground(layer.background),
        borderRadius: BorderRadius.circular(8),
        border: isSelected ? Border.all(color: gold, width: 1.2) : null,
        boxShadow: effect == 'Ø¯Ø±Ø®Ø´Ø´ Ø·Ù„Ø§ÛŒÛŒ'
            ? [BoxShadow(color: gold.withOpacity(.55), blurRadius: 15)]
            : const [],
      ),
      child: Text(
        layer.text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: textColor,
          fontSize: layer.fontSize,
          fontWeight: layer.bold ? FontWeight.w900 : FontWeight.normal,
          fontFamily: layer.fontFamily == 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶' ? null : layer.fontFamily,
          shadows: shadows,
        ),
      ),
    );
    child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: effect == 'Ù¾Ø±Ø´ Ù†Ø±Ù…' ? Curves.elasticOut : Curves.easeOutCubic,
      transitionBuilder: (widget, animation) {
        final fade = FadeTransition(opacity: animation, child: widget);
        switch (effect) {
          case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ù¾Ø§ÛŒÛŒÙ†':
            return SlideTransition(position: Tween<Offset>(begin: const Offset(0, .35), end: Offset.zero).animate(animation), child: fade);
          case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø¨Ø§Ù„Ø§':
            return SlideTransition(position: Tween<Offset>(begin: const Offset(0, -.35), end: Offset.zero).animate(animation), child: fade);
          case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ú†Ù¾':
            return SlideTransition(position: Tween<Offset>(begin: const Offset(-.35, 0), end: Offset.zero).animate(animation), child: fade);
          case 'ÙˆØ±ÙˆØ¯ Ø§Ø² Ø±Ø§Ø³Øª':
            return SlideTransition(position: Tween<Offset>(begin: const Offset(.35, 0), end: Offset.zero).animate(animation), child: fade);
          case 'Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ Ù†Ø±Ù…':
            return ScaleTransition(scale: Tween<double>(begin: .75, end: 1).animate(animation), child: fade);
          case 'Ù¾Ø±Ø´ Ù†Ø±Ù…':
            return ScaleTransition(scale: Tween<double>(begin: .55, end: 1).animate(animation), child: fade);
          default:
            return fade;
        }
      },
      child: child,
    );
    return Align(
      alignment: Alignment(layer.x, layer.y),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _selectTextOverlay(index),
        onPanUpdate: (details) {
          _selectTextOverlay(index);
          _updateSelectedTextOverlay((selected) {
            selected.x += (details.delta.dx / (previewSize.width / 2));
            selected.y += (details.delta.dy / (previewSize.height / 2));
          });
        },
        child: child,
      ),
    );
  }

  Widget _textOverlayEditor(double duration) {
    final selected = selectedTextOverlay;
    return card(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(child: Text('Ù„Ø§ÛŒÙ‡â€ŒÙ‡Ø§ÛŒ Ù…ØªÙ† Ø±ÙˆÛŒ ØªØµÙˆÛŒØ±', style: TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold, fontSize: 16))),
          IconButton(onPressed: _addTextOverlay, tooltip: 'Ø§ÙØ²ÙˆØ¯Ù† Ù„Ø§ÛŒÙ‡', icon: const Icon(Icons.add_circle, color: gold)),
        ]),
        const Text('Ù‡Ø± Ù†ÙˆØ´ØªÙ‡ ÛŒÚ© Ù„Ø§ÛŒÙ‡ Ù…Ø³ØªÙ‚Ù„ Ø§Ø³ØªØ› Ù…ÛŒâ€ŒØªÙˆØ§Ù†ÛŒ Ú†Ù†Ø¯ Ù†ÙˆØ´ØªÙ‡ Ø¨Ø§ Ø²Ù…Ø§Ù† Ùˆ Ø¬Ø§ÛŒÚ¯Ø§Ù‡ Ø¬Ø¯Ø§Ú¯Ø§Ù†Ù‡ Ø¯Ø§Ø´ØªÙ‡ Ø¨Ø§Ø´ÛŒ.', style: TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 8),
        if (textOverlayLayers.isEmpty)
          OutlinedButton.icon(onPressed: _addTextOverlay, icon: const Icon(Icons.add), label: const Text('Ø§ÙØ²ÙˆØ¯Ù† Ø§ÙˆÙ„ÛŒÙ† Ù†ÙˆØ´ØªÙ‡'))
        else
          ...textOverlayLayers.asMap().entries.map((entry) {
            final index = entry.key;
            final layer = entry.value;
            final active = index == selectedTextOverlayIndex;
            return Card(
              color: active ? gold.withOpacity(.13) : bg,
              child: ListTile(
                dense: true,
                selected: active,
                selectedTileColor: gold.withOpacity(.08),
                leading: CircleAvatar(radius: 13, backgroundColor: _overlayColor(layer.color), child: Text('${index + 1}', style: const TextStyle(color: Colors.black, fontSize: 11))),
                title: Text(layer.text.isEmpty ? 'Ù„Ø§ÛŒÙ‡ Ø¨Ø¯ÙˆÙ† Ù…ØªÙ†' : layer.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${layer.start.toStringAsFixed(1)} ØªØ§ ${layer.end.toStringAsFixed(1)} Ø«Ø§Ù†ÛŒÙ‡ â€¢ ${layer.effect}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                trailing: Icon(active ? Icons.edit : Icons.chevron_left, color: gold),
                onTap: () => _selectTextOverlay(index),
              ),
            );
          }),
        if (selected != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(
              controller: overlayTextController,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Ù…ØªÙ† Ø§ÛŒÙ† Ù„Ø§ÛŒÙ‡', hintText: 'Ø¹Ù†ÙˆØ§Ù†ØŒ Ù†Ø§Ù… Ù¾Ø±ÙˆÚ˜Ù‡ ÛŒØ§ Ù¾ÛŒØ§Ù… ØªØ¨Ù„ÛŒØºØ§ØªÛŒ...'),
              onChanged: (value) => _updateSelectedTextOverlay((layer) => layer.text = value),
            )),
            const SizedBox(width: 6),
            IconButton(onPressed: _duplicateSelectedTextOverlay, tooltip: 'Ú©Ù¾ÛŒ Ù„Ø§ÛŒÙ‡', icon: const Icon(Icons.copy, color: gold)),
            IconButton(onPressed: _deleteSelectedTextOverlay, tooltip: 'Ø­Ø°Ù Ù„Ø§ÛŒÙ‡', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
          ]),
          Text('Ø§Ù†Ø¯Ø§Ø²Ù‡ Ù…ØªÙ†: ${selected.fontSize.round()}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Slider(value: selected.fontSize.clamp(12.0, 80.0).toDouble(), min: 12, max: 80, activeColor: gold,
              onChanged: (v) => _updateSelectedTextOverlay((layer) => layer.fontSize = v)),
          dropdownSetting('Ø±Ù†Ú¯ Ù†ÙˆØ´ØªÙ‡', selected.color, _overlayColors,
              (v) => _updateSelectedTextOverlay((layer) => layer.color = v)),
          dropdownSetting('Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡ Ù†ÙˆØ´ØªÙ‡', selected.background, _overlayBackgrounds,
              (v) => _updateSelectedTextOverlay((layer) => layer.background = v)),
          dropdownSetting('Ø§ÙÚ©Øª ÙˆØ±ÙˆØ¯ Ùˆ Ø®Ø±ÙˆØ¬', selected.effect, _overlayEffects,
              (v) => _updateSelectedTextOverlay((layer) => layer.effect = v)),
          dropdownSetting('ÙÙˆÙ†Øª', selected.fontFamily, ['Ù¾ÛŒØ´â€ŒÙØ±Ø¶', 'serif', 'monospace'],
              (v) => _updateSelectedTextOverlay((layer) => layer.fontFamily = v)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ù…ØªÙ† Ø¶Ø®ÛŒÙ…'),
            value: selected.bold,
            activeColor: gold,
            onChanged: (v) => _updateSelectedTextOverlay((layer) => layer.bold = v),
          ),
          Text('Ù…ÙˆÙ‚Ø¹ÛŒØª Ø§ÙÙ‚ÛŒ: ${(selected.x * 100).round()}Ùª', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Slider(value: selected.x.clamp(-1.0, 1.0).toDouble(), min: -1, max: 1, activeColor: gold,
              onChanged: (v) => _updateSelectedTextOverlay((layer) => layer.x = v)),
          Text('Ù…ÙˆÙ‚Ø¹ÛŒØª Ø¹Ù…ÙˆØ¯ÛŒ: ${(selected.y * 100).round()}Ùª', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Slider(value: selected.y.clamp(-1.0, 1.0).toDouble(), min: -1, max: 1, activeColor: gold,
              onChanged: (v) => _updateSelectedTextOverlay((layer) => layer.y = v)),
          if (duration > 0.2) ...[
            const SizedBox(height: 4),
            Text('Ø²Ù…Ø§Ù† Ù†Ù…Ø§ÛŒØ´: ${selected.start.toStringAsFixed(1)} ØªØ§ ${selected.end.toStringAsFixed(1)} Ø«Ø§Ù†ÛŒÙ‡', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            RangeSlider(
              values: RangeValues(
                selected.start.clamp(0.0, duration - 0.1).toDouble(),
                selected.end.clamp(selected.start.clamp(0.0, duration - 0.1).toDouble() + 0.1, duration).toDouble(),
              ),
              min: 0,
              max: duration,
              divisions: (duration * 2).round().clamp(1, 1000).toInt(),
              activeColor: gold,
              inactiveColor: Colors.white24,
              onChanged: (values) => _updateSelectedTextOverlay((layer) {
                layer.start = values.start;
                layer.end = values.end;
              }),
            ),
          ],
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(onPressed: () => _updateSelectedTextOverlay((layer) { layer.x = 0; layer.y = 0; }), icon: const Icon(Icons.center_focus_strong), label: const Text('ÙˆØ³Ø· ØªØµÙˆÛŒØ±')),
            OutlinedButton.icon(onPressed: () => _updateSelectedTextOverlay((layer) { layer.start = 0; layer.end = duration > 0 ? duration : 10; }), icon: const Icon(Icons.fit_screen), label: const Text('Ù†Ù…Ø§ÛŒØ´ Ø¯Ø± Ú©Ù„ ÙˆÛŒØ¯Ø¦Ùˆ')),
          ]),
        ],
      ],
    ));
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
      if (mounted) setState(() => status = 'Ø®Ø·Ø§: $e');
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
        activeEditorTool = '';
        _editorToolSnapshotBefore = <String, dynamic>{};
        musicFile = null;
        voiceTrackFile = null;
        aspectRatio = '9:16';
        canvasPresetLabel = 'Instagram Reels â€¢ 9:16';
        canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†';
        canvasBackground = 'Ù…Ø´Ú©ÛŒ';
        videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±';
        editBrightness = 0;
        editContrast = 1;
        editSaturation = 1;
        editWarmth = 0;
        editSharpness = 0;
        editVignette = false;
        editFilterStrength = 1;
        editExposure = 0;
        editHighlights = 0;
        editShadows = 0;
        editWhites = 0;
        editBlacks = 0;
        editGamma = 1;
        editVibrance = 0;
        editTint = 0;
        editHue = 0;
        editClarity = 0;
        editDehaze = 0;
        editDenoise = 0;
        editGrain = 0;
        editFade = 0;
        editShadowWheel = 0;
        editMidtoneWheel = 0;
        editHighlightWheel = 0;
        editCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editRedCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editGreenCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editBlueCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        curveChannel = 'RGB';
        selectedHslChannel = 'Ù‚Ø±Ù…Ø²';
        editHslByColor = _defaultHslAdjustments();
        cropLeft = 0;
        cropTop = 0;
        cropWidth = 1;
        cropHeight = 1;
        cropRatioLock = 'Ø¢Ø²Ø§Ø¯';
        cropRotation = 0;
        cropFlipHorizontal = false;
        cropFlipVertical = false;
        subtitleCues = [];
        splitPoints = [];
        removedRanges = [];
        trimStartSeconds = 0;
        trimEndSeconds = 0;
        currentPositionSeconds = 0;
        overlayTextController.clear();
        textOverlayLayers.clear();
        selectedTextOverlayIndex = -1;
        transcript = '';
        transcriptApproved = false;
        transcriptController.clear();
        ideas = '';
        caption = '';
        topic = '';
        hashtags = '';
        voiceResult = '';
        voiceFilePath = '';
        status = 'ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ø´Ø¯.';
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
      if (mounted) setState(() => status = 'Ø®Ø·Ø§ Ø¯Ø± Ø§Ù†ØªØ®Ø§Ø¨ ÙˆÛŒØ¯Ø¦Ùˆ: $e');
    }
  }

  Future<Map<String, dynamic>> uploadVideoForTranscription() async {
    if (videoFile == null) throw Exception('Ø§Ø¨ØªØ¯Ø§ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†ÛŒØ¯.');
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
      throw Exception('Ø®Ø·Ø§ÛŒ Ø³Ø±ÙˆØ± (${streamed.statusCode}): $body');
    }
    return decodeJson(body);
  }

  Future<void> transcribe() => runTask(() async {
        final data = await uploadVideoForTranscription();
        final text = (data['text'] ?? '').toString();
        if (text.trim().isEmpty) throw Exception('Ù…ØªÙ†ÛŒ Ø§Ø² ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ù†Ø´Ø¯.');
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
              ? 'Ù…ØªÙ† Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ø´Ø¯Ø› Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ú©Ù„Ù…Ù‡â€ŒØ§ÛŒ Ù…ÙˆØ¬ÙˆØ¯ Ù†Ø¨ÙˆØ¯ Ùˆ Ù¾Ø³ Ø§Ø² ØªØ£ÛŒÛŒØ¯ Ø¨Ù‡â€ŒØµÙˆØ±Øª ØªÙ‚Ø±ÛŒØ¨ÛŒ Ø³Ø§Ø®ØªÙ‡ Ù…ÛŒâ€ŒØ´ÙˆØ¯.'
              : 'Ù…ØªÙ† Ùˆ Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ú©Ù„Ù…Ù‡â€ŒÙ‡Ø§ Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ø´Ø¯.';
          scheduleProjectAutosave();
        });
      }, 'Ø¯Ø± Ø­Ø§Ù„ Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ú¯ÙØªØ§Ø± ÙˆÛŒØ¯Ø¦Ùˆ...');

  Future<void> correctTranscript() => runTask(() async {
        if (transcript.trim().isEmpty) throw Exception('Ø§Ø¨ØªØ¯Ø§ Ù…ØªÙ† Ø±Ø§ Ø§Ø³ØªØ®Ø±Ø§Ø¬ ÛŒØ§ ÙˆØ§Ø±Ø¯ Ú©Ù†.');
        final response = await http.post(
          Uri.parse('$apiBaseUrl/correct'),
          headers: {'Content-Type': 'application/json; charset=utf-8', 'Accept': 'application/json'},
          body: utf8.encode(jsonEncode({'transcript': transcript.trim()})),
        ).timeout(const Duration(minutes: 3));
        final body = responseText(response);
        if (response.statusCode != 200) throw Exception('Ø§ØµÙ„Ø§Ø­ Ù…ØªÙ† Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $body');
        final data = decodeJson(body);
        final corrected = (data['corrected_text'] ?? '').toString();
        if (corrected.trim().isEmpty) throw Exception('Ù…ØªÙ† Ø§ØµÙ„Ø§Ø­â€ŒØ´Ø¯Ù‡ Ø§Ø² Ø³Ø±ÙˆØ± Ø¯Ø±ÛŒØ§ÙØª Ù†Ø´Ø¯.');
        transcriptController.value = TextEditingValue(
          text: corrected,
          selection: TextSelection.collapsed(offset: corrected.length),
        );
        setState(() {
          transcript = corrected;
          transcriptApproved = false;
          status = 'Ù…ØªÙ† Ø§ØµÙ„Ø§Ø­ Ø´Ø¯Ø› Ù„Ø·ÙØ§Ù‹ Ø¢Ù† Ø±Ø§ Ø¨Ø±Ø±Ø³ÛŒ Ùˆ Ø¯ÙˆØ¨Ø§Ø±Ù‡ ØªØ£ÛŒÛŒØ¯ Ú©Ù†.';
          scheduleProjectAutosave();
        });
        final uncertain = data['uncertain_words'];
        if (uncertain is List && uncertain.isNotEmpty && mounted) {
          final details = uncertain.map((item) {
            if (item is! Map) return item.toString();
            return '${item['original'] ?? ''} â† ${item['suggestion'] ?? 'Ø¨Ø¯ÙˆÙ† Ù¾ÛŒØ´Ù†Ù‡Ø§Ø¯'}\n${item['reason'] ?? ''}';
          }).join('\n\n');
          showInfo('Ú©Ù„Ù…Ø§Øª Ù†ÛŒØ§Ø²Ù…Ù†Ø¯ Ø¨Ø±Ø±Ø³ÛŒ', details);
        }
      }, 'Ø¯Ø± Ø­Ø§Ù„ Ø§ØµÙ„Ø§Ø­ Ù‡ÙˆØ´Ù…Ù†Ø¯ Ù…ØªÙ† ÙØ§Ø±Ø³ÛŒ...');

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
          ? 'Ù…ØªÙ† ØªØ£ÛŒÛŒØ¯ Ø´Ø¯Ø› Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø¨Ù‡â€ŒØµÙˆØ±Øª ØªÙ‚Ø±ÛŒØ¨ÛŒ Ø³Ø§Ø®ØªÙ‡ Ø´Ø¯.'
          : 'Ù…ØªÙ† Ùˆ Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ ØªØ£ÛŒÛŒØ¯ Ø´Ø¯.';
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
        status = 'Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ø¨Ù‡ Ù„Ø§ÛŒÙ‡ ØµÙˆØªÛŒ Ø§Ø¶Ø§ÙÙ‡ Ø´Ø¯.';
        scheduleProjectAutosave();
      });
    } catch (e) {
      if (mounted) setState(() => status = 'Ø§ÙØ²ÙˆØ¯Ù† Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
    }
  }

  void removeMusicTrack() {
    setState(() {
      musicFile = null;
      scheduleProjectAutosave();
      status = 'Ù„Ø§ÛŒÙ‡ Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ø­Ø°Ù Ø´Ø¯.';
    });
  }

  Future<void> addVoiceTrack() async {
    if (voiceLibrary.isEmpty) await loadVoiceLibrary();
    if (!mounted) return;
    if (voiceLibrary.isEmpty) {
      showInfo('Ù„Ø§ÛŒÙ‡ Ù†Ø±ÛŒØ´Ù†', 'Ø§Ø¨ØªØ¯Ø§ Ø¯Ø± Ø¨Ø®Ø´ ØªØ¨Ø¯ÛŒÙ„ Ù…ØªÙ† Ø¨Ù‡ ØµØ¯Ø§ØŒ ÛŒÚ© ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ ØªÙˆÙ„ÛŒØ¯ Ú©Ù†.');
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
              child: Text('Ø§Ù†ØªØ®Ø§Ø¨ ÙØ§ÛŒÙ„ Ù†Ø±ÛŒØ´Ù†', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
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
      status = 'ÙØ§ÛŒÙ„ Ù†Ø±ÛŒØ´Ù† Ø¨Ù‡ ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ† Ø§Ø¶Ø§ÙÙ‡ Ø´Ø¯.';
      scheduleProjectAutosave();
    });
  }

  void removeVoiceTrack() {
    setState(() {
      voiceTrackFile = null;
      scheduleProjectAutosave();
      status = 'Ù„Ø§ÛŒÙ‡ Ù†Ø±ÛŒØ´Ù† Ø­Ø°Ù Ø´Ø¯.';
    });
  }

  void addSplitPoint() {
    final duration = videoController?.value.duration.inMilliseconds.toDouble() ?? 0;
    final point = currentPositionSeconds;
    if (duration <= 0 || point <= trimStartSeconds + 0.08 || point >= trimEndSeconds - 0.08) {
      showInfo('ØªÙ‚Ø³ÛŒÙ… Ú©Ù„ÛŒÙ¾', 'Ù†Ø´Ø§Ù†Ú¯Ø± Ù¾Ø®Ø´ Ø±Ø§ Ø¯Ø§Ø®Ù„ Ù…Ø­Ø¯ÙˆØ¯Ù‡ ØªØ¯ÙˆÛŒÙ† Ù‚Ø±Ø§Ø± Ø¨Ø¯Ù‡Ø› Ù†Ù‡ Ø±ÙˆÛŒ Ø§Ø¨ØªØ¯Ø§ ÛŒØ§ Ø§Ù†ØªÙ‡Ø§ÛŒ Ø¢Ù†.');
      return;
    }
    if (splitPoints.any((item) => (item - point).abs() < 0.15)) return;
    setState(() {
      splitPoints = [...splitPoints, point]..sort();
      scheduleProjectAutosave();
      status = 'Ù†Ù‚Ø·Ù‡ ØªÙ‚Ø³ÛŒÙ… Ø¯Ø± ${point.toStringAsFixed(2)} Ø«Ø§Ù†ÛŒÙ‡ Ø«Ø¨Øª Ø´Ø¯.';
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
      showInfo('Ø­Ø°Ù Ù‚Ø·Ø¹Ù‡', 'Ø§Ø¨ØªØ¯Ø§ Ø¨Ø§ Ø¯Ú©Ù…Ù‡ ØªÙ‚Ø³ÛŒÙ…ØŒ Ø¯Ùˆ Ù…Ø±Ø² Ø¯Ø± Ø§Ø·Ø±Ø§Ù Ù‚Ø·Ø¹Ù‡ Ù…ÙˆØ±Ø¯Ù†Ø¸Ø± Ø§ÛŒØ¬Ø§Ø¯ Ú©Ù† Ùˆ Ù†Ø´Ø§Ù†Ú¯Ø± Ù¾Ø®Ø´ Ø±Ø§ Ø¯Ø§Ø®Ù„ Ø¢Ù† Ù‚Ø±Ø§Ø± Ø¨Ø¯Ù‡.');
      return;
    }
    final overlaps = removedRanges.any((range) => previous! < range.end && next! > range.start);
    if (overlaps) {
      showInfo('Ø­Ø°Ù Ù‚Ø·Ø¹Ù‡', 'Ø§ÛŒÙ† Ù…Ø­Ø¯ÙˆØ¯Ù‡ Ù‚Ø¨Ù„Ø§Ù‹ Ø­Ø°Ù Ø´Ø¯Ù‡ Ø§Ø³Øª.');
      return;
    }
    setState(() {
      removedRanges = [...removedRanges, EditRange(start: previous!, end: next!) ]
        ..sort((a, b) => a.start.compareTo(b.start));
      currentPositionSeconds = previous!;
      videoController?.seekTo(Duration(milliseconds: (previous * 1000).round()));
      scheduleProjectAutosave();
      status = 'Ù‚Ø·Ø¹Ù‡ ${previous.toStringAsFixed(1)} ØªØ§ ${next.toStringAsFixed(1)} Ø«Ø§Ù†ÛŒÙ‡ Ø¨Ø±Ø§ÛŒ Ø­Ø°Ù Ø¹Ù„Ø§Ù…Øªâ€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø´Ø¯.';
    });
  }

  void undoLastDeletedSegment() {
    if (removedRanges.isEmpty) return;
    setState(() {
      removedRanges = [...removedRanges]..removeLast();
      scheduleProjectAutosave();
      status = 'Ø¢Ø®Ø±ÛŒÙ† Ø­Ø°Ù Ø¨Ø±Ú¯Ø±Ø¯Ø§Ù†Ø¯Ù‡ Ø´Ø¯.';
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
      if (mounted) showInfo('Ù¾Ø®Ø´ ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ', 'Ù¾Ø®Ø´ ÙØ§ÛŒÙ„ Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
    }
  }

  Future<void> exportFinalVideo() => runTask(() async {
        final source = videoFile;
        final controller = videoController;
        if (source == null || controller == null || !controller.value.isInitialized) {
          throw Exception('Ø§Ø¨ØªØ¯Ø§ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†.');
        }
        final duration = controller.value.duration.inMilliseconds / 1000.0;
        final start = trimStartSeconds.clamp(0.0, duration).toDouble();
        final end = trimEndSeconds <= start || trimEndSeconds > duration ? duration : trimEndSeconds;
        if (end - start < 0.25) throw Exception('Ø¨Ø§Ø²Ù‡ Ø¨Ø±Ø´ Ø¨Ø§ÛŒØ¯ Ø­Ø¯Ø§Ù‚Ù„ Û°Ù«Û²Ûµ Ø«Ø§Ù†ÛŒÙ‡ Ø¨Ø§Ø´Ø¯.');
        await _flushProjectAutosave();
        final request = http.MultipartRequest('POST', Uri.parse('$apiBaseUrl/render'));
        request.fields.addAll({
          'start_seconds': start.toStringAsFixed(3),
          'end_seconds': end.toStringAsFixed(3),
          'cut_ranges_json': jsonEncode(removedRanges.map((range) => [range.start, range.end]).toList()),
          'aspect_ratio': aspectRatio,
          'quality': outputQuality,
          'canvas_mode': canvasMode == 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†' ? 'fit' : 'fill',
          'canvas_background': canvasBackground,
          'filter_preset': videoFilterPreset,
          'filter_strength': editFilterStrength.toStringAsFixed(4),
          'brightness': editBrightness.toStringAsFixed(4),
          'exposure': editExposure.toStringAsFixed(4),
          'contrast': editContrast.toStringAsFixed(4),
          'highlights': editHighlights.toStringAsFixed(4),
          'shadows': editShadows.toStringAsFixed(4),
          'whites': editWhites.toStringAsFixed(4),
          'blacks': editBlacks.toStringAsFixed(4),
          'gamma': editGamma.toStringAsFixed(4),
          'saturation': editSaturation.toStringAsFixed(4),
          'vibrance': editVibrance.toStringAsFixed(4),
          'warmth': editWarmth.toStringAsFixed(4),
          'tint': editTint.toStringAsFixed(4),
          'hue': editHue.toStringAsFixed(3),
          'sharpness': editSharpness.toStringAsFixed(4),
          'clarity': editClarity.toStringAsFixed(4),
          'dehaze': editDehaze.toStringAsFixed(4),
          'denoise': editDenoise.toStringAsFixed(4),
          'grain': editGrain.toStringAsFixed(4),
          'fade': editFade.toStringAsFixed(4),
          'shadow_wheel': editShadowWheel.toStringAsFixed(4),
          'midtone_wheel': editMidtoneWheel.toStringAsFixed(4),
          'highlight_wheel': editHighlightWheel.toStringAsFixed(4),
          'curve_points_json': jsonEncode(List.generate(5, (i) => [i / 4, editCurvePoints[i]])),
          'red_curve_points_json': jsonEncode(List.generate(5, (i) => [i / 4, editRedCurvePoints[i]])),
          'green_curve_points_json': jsonEncode(List.generate(5, (i) => [i / 4, editGreenCurvePoints[i]])),
          'blue_curve_points_json': jsonEncode(List.generate(5, (i) => [i / 4, editBlueCurvePoints[i]])),
          'hsl_adjustments_json': jsonEncode(editHslByColor),
          'vignette': editVignette ? 'true' : 'false',
          'crop_rotation': cropRotation.toString(),
          'crop_flip_horizontal': cropFlipHorizontal ? 'true' : 'false',
          'crop_flip_vertical': cropFlipVertical ? 'true' : 'false',
          'crop_x': cropLeft.toStringAsFixed(4),
          'crop_y': cropTop.toStringAsFixed(4),
          'crop_width': cropWidth.toStringAsFixed(4),
          'crop_height': cropHeight.toStringAsFixed(4),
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
          'subtitle_effect': subtitleEffect,
          'text_overlay': textOverlayLayers.isEmpty ? overlayTextController.text.trim() : '',
          'text_overlays_json': jsonEncode(textOverlayLayers.where((layer) => layer.text.trim().isNotEmpty).map((layer) => layer.toJson()).toList()),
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
          throw Exception('Ø®Ø±ÙˆØ¬ÛŒâ€ŒÚ¯Ø±ÙØªÙ† Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯ (${streamed.statusCode}): $error');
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
          throw Exception('ÙØ§ÛŒÙ„ Ø®Ø±ÙˆØ¬ÛŒ Ù…Ø¹ØªØ¨Ø± Ù†ÛŒØ³Øª.');
        }
        final finalPath = saved.path;
        if (mounted) {
          setState(() {
            lastExportedPath = finalPath;
            lastExportedWorkspace = workspace;
            status = 'Ø®Ø±ÙˆØ¬ÛŒ MP4 Ø¨Ø§ Ù…ÙˆÙÙ‚ÛŒØª Ø³Ø§Ø®ØªÙ‡ Ø´Ø¯.';
            if (tab != 5) _tabHistory.add(tab);
            tab = 5;
          });
          await loadExportsLibrary();
          showInfo(
            'Ø®Ø±ÙˆØ¬ÛŒ Ø¢Ù…Ø§Ø¯Ù‡ Ø´Ø¯',
            'ÙˆÛŒØ¯Ø¦ÙˆÛŒ Ù†Ù‡Ø§ÛŒÛŒ Ø¯Ø± ÙØ¶Ø§ÛŒ ${workspace == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'} Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯. Ø§Ø² Ø¯Ú©Ù…Ù‡ Â«Ø§Ø´ØªØ±Ø§Ú©â€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒÂ» Ù…ÛŒâ€ŒØªÙˆØ§Ù†ÛŒ Ø¢Ù† Ø±Ø§ Ø¨Ù‡ Ø¨Ø±Ù†Ø§Ù…Ù‡â€ŒÙ‡Ø§ÛŒ Ø¯ÛŒÚ¯Ø± Ø¨ÙØ±Ø³ØªÛŒ.\n\nÙ…Ø³ÛŒØ± Ø¯Ø§Ø®Ù„ÛŒ: $finalPath',
          );
        }
      }, 'Ø¯Ø± Ø­Ø§Ù„ ØªØ¯ÙˆÛŒÙ† Ùˆ Ø³Ø§Ø®Øª ÙØ§ÛŒÙ„ MP4 Ø±ÙˆÛŒ Ø³Ø±ÙˆØ±...');

  Future<void> shareExportedVideo() async {
    final path = lastExportedPath;
    if (path.isEmpty || lastExportedWorkspace != workspace) {
      showInfo('Ø§Ø´ØªØ±Ø§Ú©â€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒ', 'Ø§Ø¨ØªØ¯Ø§ Ø¯Ø± Ù‡Ù…ÛŒÙ† ÙØ¶Ø§ ÛŒÚ© Ø®Ø±ÙˆØ¬ÛŒ MP4 Ø¨Ø³Ø§Ø².');
      return;
    }
    await shareVideoFile(File(path));
  }

  Future<void> shareVideoFile(File file) async {
    try {
      if (!await file.exists() || await file.length() == 0) {
        showInfo('Ø§Ø´ØªØ±Ø§Ú©â€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒ', 'ÙØ§ÛŒÙ„ ÙˆÛŒØ¯Ø¦Ùˆ Ù¾ÛŒØ¯Ø§ Ù†Ø´Ø¯ ÛŒØ§ Ø®Ø§Ù„ÛŒ Ø§Ø³Øª.');
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'video/mp4')],
          text: 'ÙˆÛŒØ¯Ø¦ÙˆÛŒ Ø³Ø§Ø®ØªÙ‡â€ŒØ´Ø¯Ù‡ Ø¨Ø§ AVHA',
        ),
      );
    } catch (e) {
      showInfo('Ø§Ø´ØªØ±Ø§Ú©â€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒ', 'Ø§Ø±Ø³Ø§Ù„ ÙØ§ÛŒÙ„ Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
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
      for (final name in [_workspaceFolder('Ø´Ø®ØµÛŒ'), _workspaceFolder('Ú©Ø§Ø±ÛŒ')]) {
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
      if (mounted) setState(() => status = 'Ø®Ø·Ø§ Ø¯Ø± Ø¨Ø§Ø±Ú¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒâ€ŒÙ‡Ø§: $e');
    }
  }

  Future<void> deleteExportFile(File file) async {
    final filename = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : 'ÙˆÛŒØ¯Ø¦Ùˆ';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: const Text('Ø­Ø°Ù Ø®Ø±ÙˆØ¬ÛŒ'),
        content: Text('ÙØ§ÛŒÙ„ Â«$filenameÂ» Ø­Ø°Ù Ø´ÙˆØ¯ØŸ'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Ø§Ù†ØµØ±Ø§Ù')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ø­Ø°Ù', style: TextStyle(color: Colors.redAccent))),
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
      if (mounted) setState(() => status = 'Ø®Ø±ÙˆØ¬ÛŒ Ø­Ø°Ù Ø´Ø¯.');
    } catch (e) {
      if (mounted) showInfo('Ø­Ø°Ù Ø®Ø±ÙˆØ¬ÛŒ', 'Ø­Ø°Ù ÙØ§ÛŒÙ„ Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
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
      if (mounted) setState(() => status = 'Ø¨Ø§Ø±Ú¯Ø°Ø§Ø±ÛŒ Ø®Ø±ÙˆØ¬ÛŒâ€ŒÙ‡Ø§ÛŒ Ù‚Ø¨Ù„ÛŒ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
    }
  }

  Future<void> createIdeas() => runTask(() async {
        if (transcript.trim().isEmpty) {
          throw Exception('Ø§Ø¨ØªØ¯Ø§ Ù…ØªÙ† ÙˆÛŒØ¯Ø¦Ùˆ Ø±Ø§ Ø§Ø³ØªØ®Ø±Ø§Ø¬ ÛŒØ§ ÙˆØ§Ø±Ø¯ Ú©Ù†ÛŒØ¯.');
        }
        if (!transcriptApproved) {
          throw Exception('Ø§Ø¨ØªØ¯Ø§ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø±Ø§ Ø¨Ø±Ø±Ø³ÛŒ Ùˆ ØªØ£ÛŒÛŒØ¯ Ú©Ù†ÛŒØ¯.');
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
                'business': workspace == 'Ú©Ø§Ø±ÛŒ'
                    ? 'Ú©Ù†Ø§Ù Ù‡Ø§Ø´Ù…ÛŒØ› Ø®Ø¯Ù…Ø§Øª Ú©Ù†Ø§ÙØŒ Ù¾Ø§ØªÛŒÙ†Ø§ØŒ Ø±Ù†Ú¯â€ŒØ¢Ù…ÛŒØ²ÛŒØŒ Ø·Ø±Ø§Ø­ÛŒ Ø¯Ú©ÙˆØ±Ø§ØªÛŒÙˆØŒ Ù†ÙˆØ±Ù¾Ø±Ø¯Ø§Ø²ÛŒØŒ Ø¨Ø§Ø²Ø³Ø§Ø²ÛŒ Ùˆ Ù†Ø¸Ø§Ø±Øª Ù¾Ø±ÙˆÚ˜Ù‡ Ø¯Ø± Ø§ØµÙÙ‡Ø§Ù†.'
                    : 'AVHA PersonalØ› Ù…Ø­ØªÙˆØ§ÛŒ Ø´Ø®ØµÛŒ Ùˆ Ø±ÙˆØ²Ù…Ø±Ù‡ Ø³Ø§Ø²Ù†Ø¯Ù‡.',
                'tone': aiTone,
              })),
            )
            .timeout(const Duration(minutes: 3));
        final body = responseText(response);
        if (response.statusCode != 200) {
          throw Exception('Ø®Ø·Ø§ÛŒ ØªÙˆÙ„ÛŒØ¯ Ù…Ø­ØªÙˆØ§ (${response.statusCode}): $body');
        }
        final data = decodeJson(body);
        if (data['ok'] != true || data['content'] is! Map) {
          throw Exception('Ø³Ø§Ø®ØªØ§Ø± Ù¾Ø§Ø³Ø® Ø³Ø±ÙˆØ± Ù…Ø¹ØªØ¨Ø± Ù†ÛŒØ³Øª.');
        }
        final content = Map<String, dynamic>.from(data['content']);
        final tags = content['hashtags'];
        setState(() {
          topic = (content['topic'] ?? '').toString();
          ideas = (content['idea'] ?? '').toString();
          caption = (content['caption'] ?? '').toString();
          hashtags = tags is List ? tags.join('  ') : '';
          status = 'Ø§ÛŒØ¯Ù‡ Ùˆ Ú©Ù¾Ø´Ù† Ø¢Ù…Ø§Ø¯Ù‡ Ø´Ø¯.';
          scheduleProjectAutosave();
        });
      }, 'Ø¯Ø± Ø­Ø§Ù„ Ø³Ø§Ø®Øª Ø§ÛŒØ¯Ù‡ Ùˆ Ú©Ù¾Ø´Ù† Ø¨Ø§ Ù‡ÙˆØ´ Ù…ØµÙ†ÙˆØ¹ÛŒ...');

  Map<String, dynamic> _ttsPayload(String text) => {
        'text': text,
        'voice': selectedVoice,
        'voice_tone': selectedVoiceTone,
        'speech_style': selectedSpeechStyle,
        'accent': selectedPersianAccent,
        'rate_adjustment': voiceRateAdjustment.round(),
        'pitch_adjustment': voicePitchAdjustment.round(),
      };

  Future<void> previewVoiceSettings() => runTask(() async {
        const sampleText = 'Ø³Ù„Ø§Ù…! Ø¨Ù‡ Ø§Ø³ØªÙˆØ¯ÛŒÙˆÛŒ Ù‡ÙˆØ´Ù…Ù†Ø¯ Ø¢ÙˆÙ‡Ø§ Ø®ÙˆØ´ Ø¢Ù…Ø¯ÛŒØ¯. Ø§ÛŒÙ† ÛŒÚ© Ù†Ù…ÙˆÙ†Ù‡ Ø§Ø² ØµØ¯Ø§ÛŒ Ø§Ù†ØªØ®Ø§Ø¨â€ŒØ´Ø¯Ù‡ Ø´Ù…Ø§Ø³Øª.';
        final response = await http
            .post(
              Uri.parse('$apiBaseUrl/tts'),
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'audio/mpeg',
              },
              body: utf8.encode(jsonEncode(_ttsPayload(sampleText))),
            )
            .timeout(const Duration(minutes: 2));
        if (response.statusCode != 200) {
          throw Exception('Ø³Ø§Ø®Øª Ù†Ù…ÙˆÙ†Ù‡ ØµØ¯Ø§ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: ${responseText(response)}');
        }
        if (response.bodyBytes.isEmpty) throw Exception('Ù†Ù…ÙˆÙ†Ù‡ ØµÙˆØªÛŒ Ø®Ø§Ù„ÛŒ Ø§Ø³Øª.');
        final tempDir = await getTemporaryDirectory();
        final sampleFile = File(
          '${tempDir.path}${Platform.pathSeparator}avha_tts_preview_${DateTime.now().millisecondsSinceEpoch}.mp3',
        );
        await sampleFile.writeAsBytes(response.bodyBytes, flush: true);
        await playVoiceFile(sampleFile);
      }, 'Ø¯Ø± Ø­Ø§Ù„ Ø³Ø§Ø®Øª Ù†Ù…ÙˆÙ†Ù‡ ØµØ¯Ø§ÛŒ Ø§Ù†ØªØ®Ø§Ø¨â€ŒØ´Ø¯Ù‡...');

  Future<void> createVoice() => runTask(() async {
        final text = voiceController.text.trim();
        if (text.isEmpty) throw Exception('Ù…ØªÙ† Ù…ÙˆØ±Ø¯Ù†Ø¸Ø± Ø±Ø§ ÙˆØ§Ø±Ø¯ Ú©Ù†ÛŒØ¯.');
        final response = await http
            .post(
              Uri.parse('$apiBaseUrl/tts'),
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'audio/mpeg',
              },
              body: utf8.encode(jsonEncode(_ttsPayload(text))),
            )
            .timeout(const Duration(minutes: 3));
        if (response.statusCode != 200) {
          throw Exception('ØªÙˆÙ„ÛŒØ¯ ØµØ¯Ø§ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: ${responseText(response)}');
        }
        if (response.bodyBytes.isEmpty) throw Exception('ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ Ø®Ø§Ù„ÛŒ Ø§Ø³Øª.');
        final audioDir = await voiceDirectory();
        await audioDir.create(recursive: true);
        final file = File(
          '${audioDir.path}${Platform.pathSeparator}AVHA_${DateTime.now().millisecondsSinceEpoch}.mp3',
        );
        await file.writeAsBytes(response.bodyBytes, flush: true);
        await loadVoiceLibrary();
        setState(() {
          voiceFilePath = file.path;
          voiceResult = 'ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ Ø¯Ø± Ù¾ÙˆØ´Ù‡ ÙØ¶Ø§ÛŒ ${workspace == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'} Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯.';
          status = 'ØªÙˆÙ„ÛŒØ¯ ØµØ¯Ø§ Ø¨Ø§ Ù…ÙˆÙÙ‚ÛŒØª Ø§Ù†Ø¬Ø§Ù… Ø´Ø¯.';
        });
      }, 'Ø¯Ø± Ø­Ø§Ù„ ØªÙˆÙ„ÛŒØ¯ ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ...');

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
      if (mounted) setState(() => status = 'Ø®Ø·Ø§ Ø¯Ø± Ø¨Ø§Ø±Ú¯Ø°Ø§Ø±ÛŒ ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ÛŒ ØµÙˆØªÛŒ: $e');
    }
  }

  Future<void> saveVoiceFile(File file) async {
    try {
      final name = file.path.split(Platform.pathSeparator).last;
      final destination = await FilePicker.saveFile(
        dialogTitle: 'Ø°Ø®ÛŒØ±Ù‡ ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ',
        fileName: name,
        bytes: await file.readAsBytes(),
      );
      if (destination != null && mounted) {
        setState(() => status = 'ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯.');
      }
    } catch (e) {
      if (mounted) setState(() => status = 'Ø°Ø®ÛŒØ±Ù‡ ÙØ§ÛŒÙ„ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
    }
  }

  Future<void> deleteVoiceFile(File file) async {
    final name = file.path.split(Platform.pathSeparator).last;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: const Text('Ø­Ø°Ù ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ'),
        content: Text('ÙØ§ÛŒÙ„ Â«$nameÂ» Ø­Ø°Ù Ø´ÙˆØ¯ØŸ'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Ø§Ù†ØµØ±Ø§Ù')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Ø­Ø°Ù', style: TextStyle(color: Colors.redAccent))),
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
          status = 'ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ Ø­Ø°Ù Ø´Ø¯.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => status = 'Ø­Ø°Ù ÙØ§ÛŒÙ„ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
    }
  }

  Future<Directory> clipsRootDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory('${appDir.path}${Platform.pathSeparator}AVHA${Platform.pathSeparator}Clips');
  }

  Future<void> loadClipsLibrary() async {
    try {
      final root = await clipsRootDirectory();
      for (final name in [_workspaceFolder('Ø´Ø®ØµÛŒ'), _workspaceFolder('Ú©Ø§Ø±ÛŒ')]) {
        await Directory('${root.path}${Platform.pathSeparator}$name').create(recursive: true);
      }
      final files = root.listSync(recursive: true).whereType<File>().where((f) {
        final ext = f.path.toLowerCase();
        return ext.endsWith('.mp4') || ext.endsWith('.mov') || ext.endsWith('.m4v') || ext.endsWith('.mkv');
      }).toList()..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (mounted) setState(() => clipsLibrary = files);
    } catch (e) {
      if (mounted) setState(() => status = 'Ø®Ø·Ø§ Ø¯Ø± Ø¨Ø§Ø±Ú¯Ø°Ø§Ø±ÛŒ Ú©Ù„ÛŒÙ¾â€ŒÙ‡Ø§: $e');
    }
  }

  String clipWorkspace(File file) {
    final folder = file.parent.path.split(Platform.pathSeparator).last;
    if (folder == _legacyWorkspaceFolder('Ú©Ø§Ø±ÛŒ') || folder == 'Ú©Ø§Ø±ÛŒ') return 'Ú©Ø§Ø±ÛŒ';
    if (folder == _legacyWorkspaceFolder('Ø´Ø®ØµÛŒ') || folder == 'Ø´Ø®ØµÛŒ') return 'Ø´Ø®ØµÛŒ';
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
        'canvasPresetLabel': canvasPresetLabel,
        'canvasMode': canvasMode,
        'canvasBackground': canvasBackground,
        'videoFilterPreset': videoFilterPreset,
        'editFilterStrength': editFilterStrength,
        'editBrightness': editBrightness,
        'editExposure': editExposure,
        'editContrast': editContrast,
        'editHighlights': editHighlights,
        'editShadows': editShadows,
        'editWhites': editWhites,
        'editBlacks': editBlacks,
        'editGamma': editGamma,
        'editSaturation': editSaturation,
        'editVibrance': editVibrance,
        'editWarmth': editWarmth,
        'editTint': editTint,
        'editHue': editHue,
        'editSharpness': editSharpness,
        'editClarity': editClarity,
        'editDehaze': editDehaze,
        'editDenoise': editDenoise,
        'editGrain': editGrain,
        'editFade': editFade,
        'editShadowWheel': editShadowWheel,
        'editMidtoneWheel': editMidtoneWheel,
        'editHighlightWheel': editHighlightWheel,
        'editCurvePoints': editCurvePoints.toList(),
        'editRedCurvePoints': editRedCurvePoints.toList(),
        'editGreenCurvePoints': editGreenCurvePoints.toList(),
        'editBlueCurvePoints': editBlueCurvePoints.toList(),
        'curveChannel': curveChannel,
        'editHslByColor': editHslByColor.map((key, value) => MapEntry(key, Map<String, double>.from(value))),
        'selectedHslChannel': selectedHslChannel,
        'editVignette': editVignette,
        'cropRatioLock': cropRatioLock,
        'cropRotation': cropRotation,
        'cropFlipHorizontal': cropFlipHorizontal,
        'cropFlipVertical': cropFlipVertical,
        'cropLeft': cropLeft,
        'cropTop': cropTop,
        'cropWidth': cropWidth,
        'cropHeight': cropHeight,
        'aiTone': aiTone,
        'selectedVoice': selectedVoice,
        'selectedVoiceTone': selectedVoiceTone,
        'selectedSpeechStyle': selectedSpeechStyle,
        'selectedPersianAccent': selectedPersianAccent,
        'voiceRateAdjustment': voiceRateAdjustment,
        'voicePitchAdjustment': voicePitchAdjustment,
        'splitPoints': splitPoints,
        'removedRanges': removedRanges.map((range) => range.toJson()).toList(),
        'trimStartSeconds': trimStartSeconds,
        'trimEndSeconds': trimEndSeconds,
        'overlayText': overlayTextController.text,
        'textOverlays': textOverlayLayers.map((layer) => layer.toJson()).toList(),

        'transcriptApproved': transcriptApproved,
        'subtitleFontSize': subtitleFontSize,
        'subtitleVerticalPosition': subtitleVerticalPosition,
        'subtitleHorizontalPosition': subtitleHorizontalPosition,
        'subtitleColorChoice': subtitleColorChoice,
        'subtitleBackgroundChoice': subtitleBackgroundChoice,
        'subtitleAnimation': subtitleAnimation,
        'subtitleEffect': subtitleEffect,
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
        setState(() => status = 'Ù¾Ø±ÙˆÚ˜Ù‡ Ùˆ ØªÙ†Ø¸ÛŒÙ…Ø§Øª ØªØ¯ÙˆÛŒÙ† Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯.');
        showInfo('Ù¾Ø±ÙˆÚ˜Ù‡ Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯', 'ÙˆÛŒØ¯Ø¦Ùˆ Ùˆ ØªÙ†Ø¸ÛŒÙ…Ø§Øª Ø¢Ù† Ø¯Ø± ÙØ¶Ø§ÛŒ $workspace Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯Ù†Ø¯. Ù‡Ø± ØªØºÛŒÛŒØ±ÛŒ Ú©Ù‡ Ø§Ø² Ø§ÛŒÙ† Ø¨Ù‡ Ø¨Ø¹Ø¯ Ø§Ù†Ø¬Ø§Ù… Ø¨Ø¯Ù‡ÛŒØŒ Ø¨Ù‡â€ŒØµÙˆØ±Øª Ø®ÙˆØ¯Ú©Ø§Ø± Ø°Ø®ÛŒØ±Ù‡ Ù…ÛŒâ€ŒØ´ÙˆØ¯.');
      }
    } catch (e) {
      if (mounted) setState(() => status = 'Ø°Ø®ÛŒØ±Ù‡ ØªØºÛŒÛŒØ±Ø§Øª Ù¾Ø±ÙˆÚ˜Ù‡ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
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
          textOverlayLayers.clear();
          selectedTextOverlayIndex = -1;
          overlayTextController.clear();
          ideas = caption = topic = hashtags = '';
          subtitleFontSize = 22;
          subtitleVerticalPosition = 0.82;
          subtitleHorizontalPosition = 0.0;
          subtitleColorChoice = 'Ø³ÙÛŒØ¯';
          subtitleBackgroundChoice = 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù';
          subtitleAnimation = 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡';
          subtitleEffect = 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª';
          subtitleFontFamily = 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶';
          aspectRatio = '9:16';
          canvasPresetLabel = 'Instagram Reels â€¢ 9:16';
          canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†';
          canvasBackground = 'Ù…Ø´Ú©ÛŒ';
          videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±';
          editBrightness = 0;
          editContrast = 1;
          editSaturation = 1;
          editWarmth = 0;
          editSharpness = 0;
          editVignette = false;
          cropLeft = 0;
          cropTop = 0;
          cropWidth = 1;
          cropHeight = 1;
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
        if (editorRatioPresets.values.toSet().contains(savedRatio)) aspectRatio = savedRatio;
        final savedCanvasPreset = (data['canvasPresetLabel'] ?? '').toString();
        canvasPresetLabel = editorRatioPresets[savedCanvasPreset] == aspectRatio
            ? savedCanvasPreset : _defaultCanvasPresetForRatio(aspectRatio);
        final savedCanvasMode = (data['canvasMode'] ?? canvasMode).toString();
        if (['Ù¾Ø± Ú©Ø±Ø¯Ù†', 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†'].contains(savedCanvasMode)) canvasMode = savedCanvasMode;
        final savedCanvasBackground = (data['canvasBackground'] ?? canvasBackground).toString();
        if (['Ù…Ø´Ú©ÛŒ', 'Ø³ÙÛŒØ¯', 'Ø®Ø§Ú©Ø³ØªØ±ÛŒ'].contains(savedCanvasBackground)) canvasBackground = savedCanvasBackground;
        final savedFilter = (data['videoFilterPreset'] ?? videoFilterPreset).toString();
        if (editorFilterOptions.contains(savedFilter)) videoFilterPreset = savedFilter;
        editFilterStrength = ((data['editFilterStrength'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0).toDouble();
        editBrightness = ((data['editBrightness'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editExposure = ((data['editExposure'] as num?)?.toDouble() ?? 0).clamp(-2.0, 2.0).toDouble();
        editContrast = ((data['editContrast'] as num?)?.toDouble() ?? 1).clamp(.5, 2.0).toDouble();
        editHighlights = ((data['editHighlights'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editShadows = ((data['editShadows'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editWhites = ((data['editWhites'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editBlacks = ((data['editBlacks'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editGamma = ((data['editGamma'] as num?)?.toDouble() ?? 1).clamp(.5, 2.0).toDouble();
        editSaturation = ((data['editSaturation'] as num?)?.toDouble() ?? 1).clamp(0.0, 2.0).toDouble();
        editVibrance = ((data['editVibrance'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editWarmth = ((data['editWarmth'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editTint = ((data['editTint'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editHue = ((data['editHue'] as num?)?.toDouble() ?? 0).clamp(-180.0, 180.0).toDouble();
        editSharpness = ((data['editSharpness'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editClarity = ((data['editClarity'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editDehaze = ((data['editDehaze'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editDenoise = ((data['editDenoise'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editGrain = ((data['editGrain'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editFade = ((data['editFade'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
        editShadowWheel = ((data['editShadowWheel'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editMidtoneWheel = ((data['editMidtoneWheel'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        editHighlightWheel = ((data['editHighlightWheel'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0).toDouble();
        List<double> readCurve(dynamic raw) => raw is List && raw.length == 5
            ? raw.map((v) => ((v as num).toDouble()).clamp(0.0, 1.0).toDouble()).toList()
            : <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editCurvePoints = readCurve(data['editCurvePoints']);
        editRedCurvePoints = readCurve(data['editRedCurvePoints']);
        editGreenCurvePoints = readCurve(data['editGreenCurvePoints']);
        editBlueCurvePoints = readCurve(data['editBlueCurvePoints']);
        curveChannel = ['RGB', 'Ù‚Ø±Ù…Ø²', 'Ø³Ø¨Ø²', 'Ø¢Ø¨ÛŒ'].contains(data['curveChannel']) ? data['curveChannel'] as String : 'RGB';
        editHslByColor = _decodeHslAdjustments(data['editHslByColor']);
        selectedHslChannel = _defaultHslAdjustments().containsKey(data['selectedHslChannel'])
            ? data['selectedHslChannel'] as String : 'Ù‚Ø±Ù…Ø²';
        editVignette = data['editVignette'] == true;
        cropRatioLock = (data['cropRatioLock'] ?? 'Ø¢Ø²Ø§Ø¯').toString();
        cropRotation = (data['cropRotation'] as num?)?.toInt() ?? 0;
        cropFlipHorizontal = data['cropFlipHorizontal'] == true;
        cropFlipVertical = data['cropFlipVertical'] == true;
        cropLeft = ((data['cropLeft'] as num?)?.toDouble() ?? 0).clamp(0.0, .8).toDouble();
        cropTop = ((data['cropTop'] as num?)?.toDouble() ?? 0).clamp(0.0, .8).toDouble();
        cropWidth = ((data['cropWidth'] as num?)?.toDouble() ?? 1).clamp(.1, 1.0 - cropLeft).toDouble();
        cropHeight = ((data['cropHeight'] as num?)?.toDouble() ?? 1).clamp(.1, 1.0 - cropTop).toDouble();
        final savedTone = (data['aiTone'] ?? aiTone).toString();
        if (['Ø¯ÙˆØ³ØªØ§Ù†Ù‡', 'Ø±Ø³Ù…ÛŒ', 'ØªØ¨Ù„ÛŒØºØ§ØªÛŒ', 'ØµÙ…ÛŒÙ…ÛŒ'].contains(savedTone)) aiTone = savedTone;
        final savedVoice = (data['selectedVoice'] ?? selectedVoice).toString();
        if (['fa-IR-FaridNeural', 'fa-IR-DilaraNeural'].contains(savedVoice)) selectedVoice = savedVoice;
        final savedVoiceTone = (data['selectedVoiceTone'] ?? selectedVoiceTone).toString();
        if (['natural', 'warm', 'deep', 'bright', 'soft'].contains(savedVoiceTone)) {
          selectedVoiceTone = savedVoiceTone;
        }
        final savedSpeechStyle = (data['selectedSpeechStyle'] ?? selectedSpeechStyle).toString();
        if (['neutral', 'friendly', 'formal', 'advertising', 'storytelling', 'calm', 'energetic'].contains(savedSpeechStyle)) {
          selectedSpeechStyle = savedSpeechStyle;
        }
        final savedAccent = (data['selectedPersianAccent'] ?? selectedPersianAccent).toString();
        if (['standard', 'tehrani'].contains(savedAccent)) selectedPersianAccent = savedAccent;
        voiceRateAdjustment = ((data['voiceRateAdjustment'] as num?)?.toDouble() ?? 0).clamp(-15, 15).toDouble();
        voicePitchAdjustment = ((data['voicePitchAdjustment'] as num?)?.toDouble() ?? 0).clamp(-10, 10).toDouble();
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

        final savedTextOverlays = data['textOverlays'];
        textOverlayLayers
          ..clear()
          ..addAll(savedTextOverlays is List
              ? savedTextOverlays.whereType<Map>().map((item) => TextOverlayLayer.fromJson(Map<String, dynamic>.from(item)))
              : <TextOverlayLayer>[]);
        if (textOverlayLayers.isEmpty && overlayTextController.text.trim().isNotEmpty) {
          textOverlayLayers.add(TextOverlayLayer(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            text: overlayTextController.text,
            start: 0,
            end: durationSeconds > 0 ? durationSeconds : 10,
          ));
        }
        if (durationSeconds > 0.2) {
          for (final layer in textOverlayLayers) {
            layer.start = layer.start.clamp(0.0, durationSeconds - 0.1).toDouble();
            layer.end = layer.end.clamp(layer.start + 0.1, durationSeconds).toDouble();
          }
        }
        selectedTextOverlayIndex = textOverlayLayers.isEmpty ? -1 : 0;
        overlayTextController.text = selectedTextOverlay?.text ?? '';
        subtitleFontSize = (data['subtitleFontSize'] as num?)?.toDouble() ?? 22;
        subtitleVerticalPosition = ((data['subtitleVerticalPosition'] as num?)?.toDouble() ?? 0.82).clamp(-0.9, 0.9).toDouble();
        subtitleHorizontalPosition = ((data['subtitleHorizontalPosition'] as num?)?.toDouble() ?? 0.0).clamp(-0.9, 0.9).toDouble();
        subtitleColorChoice = _normalizeSavedSubtitleOption(
          (data['subtitleColorChoice'] ?? 'Ø³ÙÛŒØ¯').toString(), 'color');
        if (!['Ø³ÙÛŒØ¯', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø²Ø±Ø¯', 'Ø¢Ø¨ÛŒ', 'Ù…Ø´Ú©ÛŒ'].contains(subtitleColorChoice)) {
          subtitleColorChoice = 'Ø³ÙÛŒØ¯';
        }
        subtitleBackgroundChoice = _normalizeSavedSubtitleOption(
          (data['subtitleBackgroundChoice'] ?? 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù').toString(), 'background');
        if (!['Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù', 'Ù¾Ø±Ø±Ù†Ú¯', 'Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡'].contains(subtitleBackgroundChoice)) {
          subtitleBackgroundChoice = 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù';
        }
        subtitleAnimation = _normalizeSavedSubtitleOption(
          (data['subtitleAnimation'] ?? 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡').toString(), 'animation');
        if (!['ÛŒÚ©â€ŒØ¬Ø§', 'Ø­Ø±Ùâ€ŒØ¨Ù‡â€ŒØ­Ø±Ù', 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡', 'Ø¨Ø±Ø¬Ø³ØªÙ‡â€ŒØ³Ø§Ø²ÛŒ Ú©Ù„Ù…Ù‡ ÙØ¹Ø§Ù„'].contains(subtitleAnimation)) {
          subtitleAnimation = 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡';
        }
        subtitleEffect = (data['subtitleEffect'] ?? 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª').toString();
        if (!subtitleEffectOptions.contains(subtitleEffect)) subtitleEffect = 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª';
        subtitleFontFamily = _normalizeSavedSubtitleOption(
          (data['subtitleFontFamily'] ?? 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶').toString(), 'font');
        if (!['Ù¾ÛŒØ´â€ŒÙØ±Ø¶', 'serif', 'monospace'].contains(subtitleFontFamily)) {
          subtitleFontFamily = 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶';
        }
        ideas = (data['ideas'] ?? '').toString();
        caption = (data['caption'] ?? '').toString();
        topic = (data['topic'] ?? '').toString();
        hashtags = (data['hashtags'] ?? '').toString();
        status = 'Ù¾Ø±ÙˆÚ˜Ù‡ Ù‚Ø¨Ù„ÛŒ Ù‡Ù…Ø±Ø§Ù‡ Ø¨Ø§ ØªÙ†Ø¸ÛŒÙ…Ø§ØªØ´ Ø¨Ø§Ø²ÛŒØ§Ø¨ÛŒ Ø´Ø¯Ø› Ù…ÛŒâ€ŒØªÙˆØ§Ù†ÛŒ ØªØ¯ÙˆÛŒÙ† Ø±Ø§ Ø§Ø¯Ø§Ù…Ù‡ Ø¨Ø¯Ù‡ÛŒ.';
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
      if (mounted) setState(() => status = 'ÙØ§ÛŒÙ„ ÙˆÛŒØ¯Ø¦Ùˆ Ø¨Ø§Ø² Ø´Ø¯ØŒ Ø§Ù…Ø§ Ø¨Ø§Ø²ÛŒØ§Ø¨ÛŒ ØªÙ†Ø¸ÛŒÙ…Ø§Øª Ù¾Ø±ÙˆÚ˜Ù‡ Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
    }
  }

  Future<void> saveCurrentClipToLibrary({bool showMessage = true}) async {
    if (videoFile == null) {
      showInfo('Ø°Ø®ÛŒØ±Ù‡ Ù¾Ø±ÙˆÚ˜Ù‡', 'Ø§Ø¨ØªØ¯Ø§ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†.');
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
      await _writeProjectData(showMessage: showMessage);
      await loadClipsLibrary();
    } catch (e) {
      if (mounted) setState(() => status = 'Ø°Ø®ÛŒØ±Ù‡ Ù¾Ø±ÙˆÚ˜Ù‡ Ù†Ø§Ù…ÙˆÙÙ‚ Ø¨ÙˆØ¯: $e');
    }
  }

  Future<void> renameClip(File file) async {
    final controller = TextEditingController(text: file.uri.pathSegments.last);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel,
      title: const Text('ØªØºÛŒÛŒØ± Ù†Ø§Ù… Ú©Ù„ÛŒÙ¾'),
      content: TextField(controller: controller, textDirection: TextDirection.rtl, decoration: const InputDecoration(hintText: 'Ù†Ø§Ù… ÙØ§ÛŒÙ„')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Ø§Ù†ØµØ±Ø§Ù')), TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Ø°Ø®ÛŒØ±Ù‡'))],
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
      if (mounted) showInfo('Ø®Ø·Ø§', 'ØªØºÛŒÛŒØ± Ù†Ø§Ù… Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
    }
  }

  Future<void> deleteClip(File file) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('Ø­Ø°Ù Ú©Ù„ÛŒÙ¾'), content: const Text('Ø§ÛŒÙ† ÙØ§ÛŒÙ„ Ø§Ø² Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡ AVHA Ø­Ø°Ù Ø´ÙˆØ¯ØŸ'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ø§Ù†ØµØ±Ø§Ù')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ø­Ø°Ù', style: TextStyle(color: Colors.redAccent)))],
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
          textOverlayLayers.clear();
          selectedTextOverlayIndex = -1;
          subtitleColorChoice = 'Ø³ÙÛŒØ¯';
          subtitleBackgroundChoice = 'Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù';
          subtitleAnimation = 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡';
          subtitleEffect = 'Ø¨Ø¯ÙˆÙ† Ø§ÙÚ©Øª';
          aspectRatio = '9:16';
          canvasPresetLabel = 'Instagram Reels â€¢ 9:16';
          canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†';
          canvasBackground = 'Ù…Ø´Ú©ÛŒ';
          videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±';
          editBrightness = 0;
          editContrast = 1;
          editSaturation = 1;
          editWarmth = 0;
          editSharpness = 0;
          editVignette = false;
          cropLeft = 0;
          cropTop = 0;
          cropWidth = 1;
          cropHeight = 1;
          subtitleFontFamily = 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶';
          status = 'Ù¾Ø±ÙˆÚ˜Ù‡ Ø­Ø°Ù Ø´Ø¯.';
        });
      }
      await loadClipsLibrary();
    } catch (e) {
      if (mounted) showInfo('Ø®Ø·Ø§', 'Ø­Ø°Ù Ú©Ù„ÛŒÙ¾ Ø§Ù†Ø¬Ø§Ù… Ù†Ø´Ø¯: $e');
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
        activeEditorTool = '';
        _editorToolSnapshotBefore = <String, dynamic>{};
        transcript = '';
        transcriptApproved = false;
        subtitleCues = [];
        musicFile = null;
        voiceTrackFile = null;
        aspectRatio = '9:16';
        canvasPresetLabel = 'Instagram Reels â€¢ 9:16';
        canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†';
        canvasBackground = 'Ù…Ø´Ú©ÛŒ';
        videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±';
        editBrightness = 0;
        editContrast = 1;
        editSaturation = 1;
        editWarmth = 0;
        editSharpness = 0;
        editVignette = false;
        editFilterStrength = 1;
        editExposure = 0;
        editHighlights = 0;
        editShadows = 0;
        editWhites = 0;
        editBlacks = 0;
        editGamma = 1;
        editVibrance = 0;
        editTint = 0;
        editHue = 0;
        editClarity = 0;
        editDehaze = 0;
        editDenoise = 0;
        editGrain = 0;
        editFade = 0;
        editShadowWheel = 0;
        editMidtoneWheel = 0;
        editHighlightWheel = 0;
        editCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editRedCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editGreenCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        editBlueCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
        curveChannel = 'RGB';
        selectedHslChannel = 'Ù‚Ø±Ù…Ø²';
        editHslByColor = _defaultHslAdjustments();
        cropLeft = 0;
        cropTop = 0;
        cropWidth = 1;
        cropHeight = 1;
        cropRatioLock = 'Ø¢Ø²Ø§Ø¯';
        cropRotation = 0;
        cropFlipHorizontal = false;
        cropFlipVertical = false;
        splitPoints = [];
        removedRanges = [];
        trimStartSeconds = 0;
        trimEndSeconds = controller.value.duration.inMilliseconds / 1000.0;
        currentPositionSeconds = 0;
        overlayTextController.clear();
        textOverlayLayers.clear();
        selectedTextOverlayIndex = -1;
        ideas = caption = topic = hashtags = '';
        workspace = clipWorkspace(file);
        workspaceSelected = true;
        clipsFilter = workspace;
        if (tab != 5) _tabHistory.add(tab);
        tab = 5;
      });
      await _restoreProjectData(file);
      await loadVoiceLibrary();
      await loadExportsLibrary();
      await loadLatestExportForWorkspace(workspace);
    } catch (e) {
      if (mounted) showInfo('Ø®Ø·Ø§ Ø¯Ø± Ù¾Ø®Ø´', '$e');
    }
  }

  void go(int index) => _navigateTo(index);

  Future<void> _persistEditorToolChanges({bool showSnack = true}) async {
    if (videoFile == null) return;
    if (activeProjectClip?.path != videoFile!.path) {
      await saveCurrentClipToLibrary(showMessage: false);
    } else {
      scheduleProjectAutosave();
      await _flushProjectAutosave();
    }
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ØªØºÛŒÛŒØ±Ø§Øª ØªØ¯ÙˆÛŒÙ† Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯.')),
      );
    }
  }

  Map<String, dynamic> _captureEditorToolValues() => <String, dynamic>{
        'aspectRatio': aspectRatio,
        'canvasPresetLabel': canvasPresetLabel,
        'canvasMode': canvasMode,
        'canvasBackground': canvasBackground,
        'videoFilterPreset': videoFilterPreset,
        'editFilterStrength': editFilterStrength,
        'editBrightness': editBrightness,
        'editExposure': editExposure,
        'editContrast': editContrast,
        'editHighlights': editHighlights,
        'editShadows': editShadows,
        'editWhites': editWhites,
        'editBlacks': editBlacks,
        'editGamma': editGamma,
        'editSaturation': editSaturation,
        'editVibrance': editVibrance,
        'editWarmth': editWarmth,
        'editTint': editTint,
        'editHue': editHue,
        'editSharpness': editSharpness,
        'editClarity': editClarity,
        'editDehaze': editDehaze,
        'editDenoise': editDenoise,
        'editGrain': editGrain,
        'editFade': editFade,
        'editShadowWheel': editShadowWheel,
        'editMidtoneWheel': editMidtoneWheel,
        'editHighlightWheel': editHighlightWheel,
        'editCurvePoints': editCurvePoints.toList(),
        'editRedCurvePoints': editRedCurvePoints.toList(),
        'editGreenCurvePoints': editGreenCurvePoints.toList(),
        'editBlueCurvePoints': editBlueCurvePoints.toList(),
        'curveChannel': curveChannel,
        'editHslByColor': editHslByColor.map((key, value) => MapEntry(key, Map<String, double>.from(value))),
        'selectedHslChannel': selectedHslChannel,
        'editVignette': editVignette,
        'cropLeft': cropLeft,
        'cropTop': cropTop,
        'cropWidth': cropWidth,
        'cropHeight': cropHeight,
        'cropRatioLock': cropRatioLock,
        'cropRotation': cropRotation,
        'cropFlipHorizontal': cropFlipHorizontal,
        'cropFlipVertical': cropFlipVertical,
      };

  void _restoreEditorToolValues(Map<String, dynamic> values) {
    setState(() {
      aspectRatio = (values['aspectRatio'] ?? aspectRatio).toString();
      canvasPresetLabel = (values['canvasPresetLabel'] ?? _defaultCanvasPresetForRatio(aspectRatio)).toString();
      canvasMode = (values['canvasMode'] ?? canvasMode).toString();
      canvasBackground = (values['canvasBackground'] ?? canvasBackground).toString();
      videoFilterPreset = (values['videoFilterPreset'] ?? videoFilterPreset).toString();
      editFilterStrength = (values['editFilterStrength'] as num?)?.toDouble() ?? 1;
      editBrightness = (values['editBrightness'] as num?)?.toDouble() ?? 0;
      editExposure = (values['editExposure'] as num?)?.toDouble() ?? 0;
      editContrast = (values['editContrast'] as num?)?.toDouble() ?? 1;
      editHighlights = (values['editHighlights'] as num?)?.toDouble() ?? 0;
      editShadows = (values['editShadows'] as num?)?.toDouble() ?? 0;
      editWhites = (values['editWhites'] as num?)?.toDouble() ?? 0;
      editBlacks = (values['editBlacks'] as num?)?.toDouble() ?? 0;
      editGamma = (values['editGamma'] as num?)?.toDouble() ?? 1;
      editSaturation = (values['editSaturation'] as num?)?.toDouble() ?? 1;
      editVibrance = (values['editVibrance'] as num?)?.toDouble() ?? 0;
      editWarmth = (values['editWarmth'] as num?)?.toDouble() ?? 0;
      editTint = (values['editTint'] as num?)?.toDouble() ?? 0;
      editHue = (values['editHue'] as num?)?.toDouble() ?? 0;
      editSharpness = (values['editSharpness'] as num?)?.toDouble() ?? 0;
      editClarity = (values['editClarity'] as num?)?.toDouble() ?? 0;
      editDehaze = (values['editDehaze'] as num?)?.toDouble() ?? 0;
      editDenoise = (values['editDenoise'] as num?)?.toDouble() ?? 0;
      editGrain = (values['editGrain'] as num?)?.toDouble() ?? 0;
      editFade = (values['editFade'] as num?)?.toDouble() ?? 0;
      editShadowWheel = (values['editShadowWheel'] as num?)?.toDouble() ?? 0;
      editMidtoneWheel = (values['editMidtoneWheel'] as num?)?.toDouble() ?? 0;
      editHighlightWheel = (values['editHighlightWheel'] as num?)?.toDouble() ?? 0;
      List<double> readCurve(dynamic raw) => raw is List && raw.length == 5
          ? raw.map((v) => ((v as num).toDouble()).clamp(0.0, 1.0).toDouble()).toList()
          : <double>[0.0, 0.25, 0.5, 0.75, 1.0];
      editCurvePoints = readCurve(values['editCurvePoints']);
      editRedCurvePoints = readCurve(values['editRedCurvePoints']);
      editGreenCurvePoints = readCurve(values['editGreenCurvePoints']);
      editBlueCurvePoints = readCurve(values['editBlueCurvePoints']);
      curveChannel = (values['curveChannel'] ?? 'RGB').toString();
      editHslByColor = _decodeHslAdjustments(values['editHslByColor']);
      selectedHslChannel = (values['selectedHslChannel'] ?? 'Ù‚Ø±Ù…Ø²').toString();
      editVignette = values['editVignette'] == true;
      cropLeft = (values['cropLeft'] as num?)?.toDouble() ?? 0;
      cropTop = (values['cropTop'] as num?)?.toDouble() ?? 0;
      cropWidth = (values['cropWidth'] as num?)?.toDouble() ?? 1;
      cropHeight = (values['cropHeight'] as num?)?.toDouble() ?? 1;
      cropRatioLock = (values['cropRatioLock'] ?? 'Ø¢Ø²Ø§Ø¯').toString();
      cropRotation = (values['cropRotation'] as num?)?.toInt() ?? 0;
      cropFlipHorizontal = values['cropFlipHorizontal'] == true;
      cropFlipVertical = values['cropFlipVertical'] == true;
    });
  }

  Future<void> _activateEditorTool(String tool) async {
    if (activeEditorTool == tool) return;
    // Switching tools keeps the previous live preview values, while opening a
    // fresh rollback point for the newly selected tool.
    if (activeEditorTool.isNotEmpty) {
      await _persistEditorToolChanges(showSnack: false);
    }
    if (!mounted) return;
    setState(() {
      _editorToolSnapshotBefore = _captureEditorToolValues();
      activeEditorTool = tool;
    });
  }

  void _openCanvasTool() => _activateEditorTool('canvas');
  void _openFilterTool() => _activateEditorTool('filter');
  void _openAdjustTool() => _activateEditorTool('adjust');
  void _openCropTool() => _activateEditorTool('crop');

  Future<void> _saveActiveEditorTool() async {
    await _persistEditorToolChanges();
    if (!mounted) return;
    setState(() => _editorToolSnapshotBefore = _captureEditorToolValues());
  }

  void _cancelActiveEditorTool() {
    if (_editorToolSnapshotBefore.isNotEmpty) {
      _restoreEditorToolValues(_editorToolSnapshotBefore);
    }
    setState(() => activeEditorTool = '');
  }

  Widget _editorPanelActions() => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: _cancelActiveEditorTool,
            icon: const Icon(Icons.undo),
            label: const Text('Ø¨Ø§Ø²Ú¯Ø´Øª Ø¨Ø¯ÙˆÙ† Ø°Ø®ÛŒØ±Ù‡'),
          )),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            onPressed: _saveActiveEditorTool,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Ø°Ø®ÛŒØ±Ù‡ ØªØºÛŒÛŒØ±Ø§Øª'),
          )),
        ]),
      );

  Widget _editorToolSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    int divisions = 40,
    String suffix = '',
  }) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12))),
            Text('${value.toStringAsFixed(2)}$suffix', style: const TextStyle(color: gold, fontSize: 11)),
          ]),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: gold,
            inactiveColor: Colors.white12,
            onChanged: onChanged,
          ),
        ],
      );

  Widget _editorCategoryChips(List<String> labels, String selected, ValueChanged<String> onSelect) =>
      SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: labels.length,
          separatorBuilder: (_, __) => const SizedBox(width: 7),
          itemBuilder: (context, index) {
            final label = labels[index];
            return ChoiceChip(
              label: Text(label),
              selected: selected == label,
              selectedColor: gold.withOpacity(.22),
              backgroundColor: bg,
              labelStyle: TextStyle(color: selected == label ? gold : Colors.white70, fontSize: 11),
              side: BorderSide(color: selected == label ? gold : Colors.white12),
              onSelected: (_) => onSelect(label),
            );
          },
        ),
      );

  Widget _canvasToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ø§Ø¨Ø¹Ø§Ø¯ Ø¢Ù…Ø§Ø¯Ù‡ Ø´Ø¨Ú©Ù‡â€ŒÙ‡Ø§ÛŒ Ø§Ø¬ØªÙ…Ø§Ø¹ÛŒ', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: editorRatioPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final entry = editorRatioPresets.entries.elementAt(index);
              return ChoiceChip(
                label: Text(entry.key, style: const TextStyle(fontSize: 10)),
                selected: canvasPresetLabel == entry.key,
                selectedColor: gold.withOpacity(.22),
                onSelected: (_) => setState(() { aspectRatio = entry.value; canvasPresetLabel = entry.key; }),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        const Text('Ù‚Ø±Ø§Ø±Ú¯ÛŒØ±ÛŒ ÙˆÛŒØ¯Ø¦Ùˆ Ø±ÙˆÛŒ Ø¨ÙˆÙ…', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: const Text('Ù¾Ø± Ú©Ø±Ø¯Ù†'), selected: canvasMode == 'Ù¾Ø± Ú©Ø±Ø¯Ù†', onSelected: (_) => setState(() => canvasMode = 'Ù¾Ø± Ú©Ø±Ø¯Ù†')),
          ChoiceChip(label: const Text('Ù†Ù…Ø§ÛŒØ´ Ú©Ø§Ù…Ù„'), selected: canvasMode == 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†', onSelected: (_) => setState(() => canvasMode = 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†')),
        ]),
        if (canvasMode == 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†')
          DropdownButtonFormField<String>(
            value: canvasBackground,
            decoration: const InputDecoration(labelText: 'Ø±Ù†Ú¯ ÙØ¶Ø§ÛŒ Ø®Ø§Ù„ÛŒ'),
            items: ['Ù…Ø´Ú©ÛŒ', 'Ø³ÙÛŒØ¯', 'Ø®Ø§Ú©Ø³ØªØ±ÛŒ'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => canvasBackground = v ?? canvasBackground),
          ),
      ]);

  String _filterGroup(String filter) {
    if (['Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±', 'Ø·Ø¨ÛŒØ¹ÛŒ Ø´ÙØ§Ù', 'Ù¾ÙˆØ³Øª Ø·Ø¨ÛŒØ¹ÛŒ', 'Ø±ÙˆØ´Ù†'].contains(filter)) return 'Ø·Ø¨ÛŒØ¹ÛŒ';
    if (['Ø²Ù†Ø¯Ù‡', 'Ù¾Ø±Ø±Ù†Ú¯', 'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ', 'Teal & Orange', 'Ù…ÙˆÙˆØ¯ÛŒ', 'Ø¯Ø±Ø§Ù…Ø§ØªÛŒÚ©', 'Ù‡Ø§Ù„ÛŒÙˆÙˆØ¯ÛŒ'].contains(filter)) return 'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ';
    if (['Ú¯Ø±Ù…', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø³Ø±Ø¯', 'Ø¢Ø¨ÛŒ ÛŒØ®ÛŒ'].contains(filter)) return 'Ø±Ù†Ú¯ÛŒ';
    if (['Ø³ÛŒØ§Ù‡â€ŒÙˆØ³ÙÛŒØ¯', 'Ù†ÙˆØ¢Ø±', 'Ø³Ù¾ÛŒØ§', 'Ø¢Ù†Ø§Ù„ÙˆÚ¯', 'ÙÛŒÙ„Ù… Û¸Û°', 'ÙÛŒÙ„Ù… Û¹Û°', 'Ù†ÙˆØ³ØªØ§Ù„Ú˜ÛŒ Û²Û°Û±Û¶', 'Ù¾ÙˆÙ„Ø§Ø±ÙˆÛŒØ¯', 'ÙÛŒØ¯ Ù…Ø§Øª'].contains(filter)) return 'Ù†ÙˆØ³ØªØ§Ù„Ú˜ÛŒ';
    if (['Y2K', 'Ù†Ø¦ÙˆÙ†', 'Ø³Ø§ÛŒØ¨Ø±', 'Ú¯Ù„ÛŒÚ† Ø±Ù†Ú¯ÛŒ', 'Ù¾Ø§Ø³ØªÙ„ÛŒ', 'Ø±ÙˆÛŒØ§ÛŒÛŒ'].contains(filter)) return 'Ù…Ø¯Ø±Ù†';
    return 'Ù…Ø¹Ù…Ø§Ø±ÛŒ';
  }

  Widget _filterToolPanel() {
    final categories = ['Ù‡Ù…Ù‡', 'Ø·Ø¨ÛŒØ¹ÛŒ', 'Ø³ÛŒÙ†Ù…Ø§ÛŒÛŒ', 'Ø±Ù†Ú¯ÛŒ', 'Ù†ÙˆØ³ØªØ§Ù„Ú˜ÛŒ', 'Ù…Ø¯Ø±Ù†', 'Ù…Ø¹Ù…Ø§Ø±ÛŒ'];
    final visible = editorFilterOptions.where((f) => filterCategory == 'Ù‡Ù…Ù‡' || _filterGroup(f) == filterCategory).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _editorCategoryChips(categories, filterCategory, (value) => setState(() => filterCategory = value)),
      const SizedBox(height: 10),
      SizedBox(
        height: 76,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: visible.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final filter = visible[index];
            final selected = videoFilterPreset == filter;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => videoFilterPreset = filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 94,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                decoration: BoxDecoration(
                  color: selected ? gold.withOpacity(.18) : bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? gold : Colors.white12),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 48, height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      gradient: LinearGradient(colors: _filterSwatch(filter)),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(filter, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: selected ? gold : Colors.white70)),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      _editorToolSlider(
        label: 'Ø´Ø¯Øª ÙÛŒÙ„ØªØ±', value: editFilterStrength, min: 0, max: 1,
        suffix: '', onChanged: (v) => setState(() => editFilterStrength = v),
      ),
      TextButton.icon(
        onPressed: () => setState(() { videoFilterPreset = 'Ø¨Ø¯ÙˆÙ† ÙÛŒÙ„ØªØ±'; editFilterStrength = 1; }),
        icon: const Icon(Icons.refresh), label: const Text('Ø­Ø°Ù ÙÛŒÙ„ØªØ±'),
      ),
    ]);
  }

  List<Color> _filterSwatch(String filter) {
    if (filter.contains('Ø³ÛŒØ§Ù‡') || filter == 'Ù†ÙˆØ¢Ø±') return [Colors.grey.shade900, Colors.grey.shade300];
    if (filter == 'Ø³Ø±Ø¯' || filter == 'Ø¢Ø¨ÛŒ ÛŒØ®ÛŒ' || filter == 'Ø³Ø§ÛŒØ¨Ø±') return [Colors.blueGrey, Colors.lightBlueAccent];
    if (filter == 'Ú¯Ø±Ù…' || filter == 'Ø·Ù„Ø§ÛŒÛŒ' || filter == 'Ù†ÙˆØ± Ú¯Ø±Ù… Ø¯Ø§Ø®Ù„ÛŒ') return [Colors.brown, Colors.amber];
    if (filter == 'Ù†Ø¦ÙˆÙ†' || filter == 'Y2K' || filter == 'Ú¯Ù„ÛŒÚ† Ø±Ù†Ú¯ÛŒ') return [Colors.purple, Colors.cyanAccent];
    if (filter == 'Ù…Ø¹Ù…Ø§Ø±ÛŒ Ù„ÙˆÚ©Ø³' || filter == 'Ø³ÙÛŒØ¯ Ù…ÛŒÙ†ÛŒÙ…Ø§Ù„' || filter == 'Ø¬Ø²Ø¦ÛŒØ§Øª Ù…ØµØ§Ù„Ø­') return [Colors.blueGrey.shade200, Colors.brown.shade300];
    return [Colors.deepPurple.shade300, gold];
  }

  Widget _toneCurveEditor() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ù…Ù†Ø­Ù†ÛŒâ€ŒÙ‡Ø§ÛŒ RGB â€” Ú©Ø§Ù†Ø§Ù„ Ø±Ø§ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù† Ùˆ Ù†Ù‚Ø§Ø· Ø±Ø§ Ø±ÙˆÛŒ Ù†Ù…ÙˆØ¯Ø§Ø± Ø¨Ú©Ø´.',
              style: TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 8),
          _editorCategoryChips(['RGB', 'Ù‚Ø±Ù…Ø²', 'Ø³Ø¨Ø²', 'Ø¢Ø¨ÛŒ'], curveChannel,
              (value) => setState(() { curveChannel = value; _activeCurvePoint = 2; })),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (context, constraints) {
            const graphHeight = 178.0;
            const inset = 13.0;
            final graphWidth = constraints.maxWidth;
            final points = _selectedCurvePoints;
            void updatePoint(Offset local) {
              final normalizedX = ((local.dx - inset) / (graphWidth - inset * 2)).clamp(0.0, 1.0);
              final index = (normalizedX * 4).round().clamp(0, 4);
              final output = (1 - ((local.dy - inset) / (graphHeight - inset * 2))).clamp(0.0, 1.0);
              setState(() {
                _activeCurvePoint = index;
                final low = index == 0 ? 0.0 : (points[index - 1] + .02);
                final high = index == 4 ? 1.0 : (points[index + 1] - .02);
                final nextPoints = points.toList();
                nextPoints[index] = output.clamp(low, high).toDouble();
                _setSelectedCurvePoints(nextPoints);
              });
            }
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) => updatePoint(details.localPosition),
              onPanUpdate: (details) => updatePoint(details.localPosition),
              child: SizedBox(
                height: graphHeight,
                width: double.infinity,
                child: CustomPaint(painter: _ToneCurvePainter(points, _activeCurvePoint)),
              ),
            );
          }),
          Row(children: [
            Text('Ú©Ø§Ù†Ø§Ù„ $curveChannel â€¢ Ù†Ù‚Ø·Ù‡ ${_activeCurvePoint + 1}',
                style: const TextStyle(color: gold, fontSize: 11)),
            const Spacer(),
            TextButton.icon(
              onPressed: () => setState(() => _setSelectedCurvePoints(<double>[0.0, 0.25, 0.5, 0.75, 1.0])),
              icon: const Icon(Icons.restart_alt, size: 16), label: const Text('Ø¨Ø§Ø²Ù†Ø´Ø§Ù†ÛŒ Ú©Ø§Ù†Ø§Ù„'),
            ),
          ]),
        ],
      );

  Widget _adjustToolPanel() {
    final categories = ['Ù†ÙˆØ±', 'Ø±Ù†Ú¯', 'HSL', 'Ù…Ù†Ø­Ù†ÛŒ', 'Ú†Ø±Ø® Ø±Ù†Ú¯', 'Ø¬Ø²Ø¦ÛŒØ§Øª', 'Ø¬Ù„ÙˆÙ‡â€ŒÙ‡Ø§'];
    final controls = <Widget>[];
    void add(String label, double value, double min, double max, ValueChanged<double> onChanged, {String suffix = ''}) {
      controls.add(_editorToolSlider(label: label, value: value, min: min, max: max, onChanged: (v) => setState(() => onChanged(v)), suffix: suffix));
    }
    switch (adjustCategory) {
      case 'Ù†ÙˆØ±':
        add('Ù†ÙˆØ±Ø¯Ù‡ÛŒ (Exposure)', editExposure, -2, 2, (v) => editExposure = v);
        add('Ø±ÙˆØ´Ù†Ø§ÛŒÛŒ', editBrightness, -1, 1, (v) => editBrightness = v);
        add('Ú©Ù†ØªØ±Ø§Ø³Øª', editContrast, .5, 2, (v) => editContrast = v);
        add('Ù†Ù‚Ø§Ø· Ø±ÙˆØ´Ù† (Highlights)', editHighlights, -1, 1, (v) => editHighlights = v);
        add('Ø³Ø§ÛŒÙ‡â€ŒÙ‡Ø§ (Shadows)', editShadows, -1, 1, (v) => editShadows = v);
        add('Ø³ÙÛŒØ¯ÛŒâ€ŒÙ‡Ø§ (Whites)', editWhites, -1, 1, (v) => editWhites = v);
        add('Ø³ÛŒØ§Ù‡ÛŒâ€ŒÙ‡Ø§ (Blacks)', editBlacks, -1, 1, (v) => editBlacks = v);
        add('Ú¯Ø§Ù…Ø§', editGamma, .5, 2, (v) => editGamma = v);
        break;
      case 'Ø±Ù†Ú¯':
        add('Ø§Ø´Ø¨Ø§Ø¹ Ø±Ù†Ú¯', editSaturation, 0, 2, (v) => editSaturation = v);
        add('Ø²Ù†Ø¯Ù‡â€ŒØ¨ÙˆØ¯Ù† Ø±Ù†Ú¯ (Vibrance)', editVibrance, -1, 1, (v) => editVibrance = v);
        add('Ø¯Ù…Ø§ÛŒ Ø±Ù†Ú¯', editWarmth, -1, 1, (v) => editWarmth = v);
        add('ØªÙ‡â€ŒØ±Ù†Ú¯ Ø³Ø¨Ø² / Ø§Ø±ØºÙˆØ§Ù†ÛŒ', editTint, -1, 1, (v) => editTint = v);
        add('ÙØ§Ù… Ø±Ù†Ú¯ (Hue)', editHue, -180, 180, (v) => editHue = v, suffix: 'Â°');
        break;
      case 'HSL':
        final channels = ['Ù‚Ø±Ù…Ø²', 'Ù†Ø§Ø±Ù†Ø¬ÛŒ', 'Ø²Ø±Ø¯', 'Ø³Ø¨Ø²', 'ÙÛŒØ±ÙˆØ²Ù‡â€ŒØ§ÛŒ', 'Ø¢Ø¨ÛŒ', 'Ø¨Ù†ÙØ´', 'Ø³Ø±Ø®Ø§Ø¨ÛŒ'];
        controls.add(_editorCategoryChips(channels, selectedHslChannel,
            (value) => setState(() => selectedHslChannel = value)));
        final channelValues = editHslByColor[selectedHslChannel] ?? {'hue': 0.0, 'saturation': 0.0, 'lightness': 0.0};
        add('ÙØ§Ù… $selectedHslChannel', channelValues['hue']!, -180, 180,
            (v) => editHslByColor[selectedHslChannel]!['hue'] = v, suffix: 'Â°');
        add('Ø§Ø´Ø¨Ø§Ø¹ $selectedHslChannel', channelValues['saturation']!, -1, 1,
            (v) => editHslByColor[selectedHslChannel]!['saturation'] = v);
        add('Ø±ÙˆØ´Ù†Ø§ÛŒÛŒ $selectedHslChannel', channelValues['lightness']!, -1, 1,
            (v) => editHslByColor[selectedHslChannel]!['lightness'] = v);
        controls.add(Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('ØªÙ†Ø¸ÛŒÙ… Ù…Ø³ØªÙ‚Ù„ ÙØ§Ù…ØŒ Ø§Ø´Ø¨Ø§Ø¹ Ùˆ Ø±ÙˆØ´Ù†Ø§ÛŒÛŒ Ù‡Ø± Ú¯Ø±ÙˆÙ‡ Ø±Ù†Ú¯ÛŒØ› Ù†ØªÛŒØ¬Ù‡ Ø¯Ù‚ÛŒÙ‚ Ø¯Ø± Ø®Ø±ÙˆØ¬ÛŒ MP4 Ø§Ø¹Ù…Ø§Ù„ Ù…ÛŒâ€ŒØ´ÙˆØ¯.',
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ));
        break;
      case 'Ù…Ù†Ø­Ù†ÛŒ':
        controls.add(_toneCurveEditor());
        add('Ú¯Ø§Ù…Ø§ Ùˆ ØªÙˆÙ† Ù…ÛŒØ§Ù†ÛŒ', editGamma, .5, 2, (v) => editGamma = v);
        break;
      case 'Ú†Ø±Ø® Ø±Ù†Ú¯':
        add('ØªÙ‡â€ŒØ±Ù†Ú¯ Ø³Ø§ÛŒÙ‡â€ŒÙ‡Ø§', editShadowWheel, -1, 1, (v) => editShadowWheel = v);
        add('ØªÙ‡â€ŒØ±Ù†Ú¯ Ø±Ù†Ú¯â€ŒÙ‡Ø§ÛŒ Ù…ÛŒØ§Ù†ÛŒ', editMidtoneWheel, -1, 1, (v) => editMidtoneWheel = v);
        add('ØªÙ‡â€ŒØ±Ù†Ú¯ Ù†Ù‚Ø§Ø· Ø±ÙˆØ´Ù†', editHighlightWheel, -1, 1, (v) => editHighlightWheel = v);
        break;
      case 'Ø¬Ø²Ø¦ÛŒØ§Øª':
        add('ÙˆØ¶ÙˆØ­ / Ø´Ø§Ø±Ù¾Ù†Ø³', editSharpness, 0, 1, (v) => editSharpness = v);
        add('ÙˆØ¶ÙˆØ­ Ø¨Ø§ÙØª (Clarity)', editClarity, 0, 1, (v) => editClarity = v);
        add('Ú©Ø§Ù‡Ø´ Ù…Ù‡ (Dehaze)', editDehaze, 0, 1, (v) => editDehaze = v);
        add('Ú©Ø§Ù‡Ø´ Ù†ÙˆÛŒØ² ØªØµÙˆÛŒØ± (Denoise)', editDenoise, 0, 1, (v) => editDenoise = v);
        break;
      case 'Ø¬Ù„ÙˆÙ‡â€ŒÙ‡Ø§':
        add('Ø¯Ø§Ù†Ù‡ ÙÛŒÙ„Ù… (Grain)', editGrain, 0, 1, (v) => editGrain = v);
        add('Ù…Ø­Ùˆ Ùˆ Ù…Ø§Øª (Fade)', editFade, 0, 1, (v) => editFade = v);
        controls.add(SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('ØªÛŒØ±Ú¯ÛŒ Ø­Ø§Ø´ÛŒÙ‡ (Vignette)'),
          value: editVignette,
          activeColor: gold,
          onChanged: (v) => setState(() => editVignette = v),
        ));
        break;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _editorCategoryChips(categories, adjustCategory, (value) => setState(() => adjustCategory = value)),
      const SizedBox(height: 8),
      ...controls,
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(
        onPressed: () => setState(() {
          editBrightness = 0; editExposure = 0; editContrast = 1;
          editHighlights = 0; editShadows = 0; editWhites = 0; editBlacks = 0;
          editGamma = 1; editSaturation = 1; editVibrance = 0; editWarmth = 0;
          editTint = 0; editHue = 0; editSharpness = 0; editClarity = 0;
          editDehaze = 0; editDenoise = 0; editGrain = 0; editFade = 0;
          editShadowWheel = 0; editMidtoneWheel = 0; editHighlightWheel = 0;
          editCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
          editRedCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
          editGreenCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
          editBlueCurvePoints = <double>[0.0, 0.25, 0.5, 0.75, 1.0];
          editHslByColor = _defaultHslAdjustments();
          selectedHslChannel = 'Ù‚Ø±Ù…Ø²';
          curveChannel = 'RGB';
          editVignette = false;
        }),
        icon: const Icon(Icons.restart_alt), label: const Text('Ø¨Ø§Ø²Ù†Ø´Ø§Ù†ÛŒ ØªÙ†Ø¸ÛŒÙ…Ø§Øª'),
      )),
    ]);
  }

  void _applyCropRatio(String ratio) {
    if (ratio == 'Ø¢Ø²Ø§Ø¯') {
      setState(() => cropRatioLock = ratio);
      return;
    }
    if (ratio == 'Ø§ØµÙ„ÛŒ') {
      setState(() {
        cropRatioLock = ratio;
        cropLeft = 0;
        cropTop = 0;
        cropWidth = 1;
        cropHeight = 1;
      });
      return;
    }
    final parts = ratio.split(':');
    final targetRatio = double.parse(parts[0]) / double.parse(parts[1]);
    final source = videoController?.value.size ?? const Size(9, 16);
    final sourceRatio = source.width / source.height;
    double nextWidth = 1;
    double nextHeight = 1;
    if (targetRatio > sourceRatio) {
      nextHeight = sourceRatio / targetRatio;
    } else {
      nextWidth = targetRatio / sourceRatio;
    }
    setState(() {
      cropRatioLock = ratio;
      cropWidth = nextWidth;
      cropHeight = nextHeight;
      cropLeft = (1 - nextWidth) / 2;
      cropTop = (1 - nextHeight) / 2;
    });
  }

  Widget _cropToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ù†Ø³Ø¨Øªâ€ŒÙ‡Ø§ÛŒ Ø¢Ù…Ø§Ø¯Ù‡ Ø¨Ø±Ø´', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 7),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 11,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              const ratios = ['Ø§ØµÙ„ÛŒ', 'Ø¢Ø²Ø§Ø¯', '9:16', '16:9', '1:1', '4:5', '3:4', '4:3', '3:2', '2:3', '21:9'];
              final ratio = ratios[index];
              return ChoiceChip(
                label: Text(ratio, style: const TextStyle(fontSize: 10)),
                selected: cropRatioLock == ratio,
                selectedColor: gold.withOpacity(.22),
                onSelected: (_) => _applyCropRatio(ratio),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 4, children: [
          OutlinedButton.icon(onPressed: () => setState(() => cropRotation = (cropRotation + 270) % 360), icon: const Icon(Icons.rotate_left), label: const Text('Ú†Ø±Ø®Ø´ Ú†Ù¾')),
          OutlinedButton.icon(onPressed: () => setState(() => cropRotation = (cropRotation + 90) % 360), icon: const Icon(Icons.rotate_right), label: const Text('Ú†Ø±Ø®Ø´ Ø±Ø§Ø³Øª')),
          OutlinedButton.icon(onPressed: () => setState(() => cropFlipHorizontal = !cropFlipHorizontal), icon: const Icon(Icons.flip), label: const Text('Ø¢ÛŒÙ†Ù‡ Ø§ÙÙ‚ÛŒ')),
          OutlinedButton.icon(onPressed: () => setState(() => cropFlipVertical = !cropFlipVertical), icon: const Icon(Icons.flip_camera_android), label: const Text('Ø¢ÛŒÙ†Ù‡ Ø¹Ù…ÙˆØ¯ÛŒ')),
        ]),
        const Text('Ø±ÙˆÛŒ Ú©Ø§Ø¯Ø± Ø·Ù„Ø§ÛŒÛŒ Ø¨Ú©Ø´ ØªØ§ Ø¬Ø§Ø¨Ù‡â€ŒØ¬Ø§ Ø´ÙˆØ¯Ø› Ú†Ù‡Ø§Ø± Ú¯ÙˆØ´Ù‡ ÛŒØ§ Ø¯Ø³ØªÚ¯ÛŒØ±Ù‡â€ŒÙ‡Ø§ÛŒ ÙˆØ³Ø· Ø¶Ù„Ø¹â€ŒÙ‡Ø§ Ø±Ø§ Ø¨Ú©Ø´ ØªØ§ Ø§Ù†Ø¯Ø§Ø²Ù‡ Ø¨Ø±Ø´ ØªØºÛŒÛŒØ± Ú©Ù†Ø¯.', style: TextStyle(color: Colors.white60, fontSize: 11)),
        Row(children: [
          TextButton.icon(onPressed: () => setState(() { cropLeft = 0; cropTop = 0; cropWidth = 1; cropHeight = 1; cropRatioLock = 'Ø¢Ø²Ø§Ø¯'; cropRotation = 0; cropFlipHorizontal = false; cropFlipVertical = false; }), icon: const Icon(Icons.crop_free), label: const Text('Ø¨Ø§Ø²Ù†Ø´Ø§Ù†ÛŒ Ø¨Ø±Ø´')),
          const Spacer(),
          Text('${(cropWidth * 100).round()}Ùª Ã— ${(cropHeight * 100).round()}Ùª', style: const TextStyle(color: gold)),
        ]),
      ]);

  Widget _inlineSubtitleToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: transcriptController,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Ù…ØªÙ† Ø²ÛŒØ±Ù†ÙˆÛŒØ³', hintText: 'Ù…ØªÙ† Ú¯ÙØªØ§Ø± ÛŒØ§ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø±Ø§ ÙˆØ§Ø±Ø¯ Ú©Ù†...'),
          onChanged: (value) => setState(() { transcript = value; transcriptApproved = false; }),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton.icon(onPressed: busy || videoFile == null ? null : transcribe,
              icon: const Icon(Icons.subtitles_outlined, color: gold), label: const Text('Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ø§Ø² ÙˆÛŒØ¯Ø¦Ùˆ')),
          OutlinedButton.icon(onPressed: busy || transcript.trim().isEmpty ? null : correctTranscript,
              icon: const Icon(Icons.spellcheck, color: gold), label: const Text('Ø§ØµÙ„Ø§Ø­ Ù…ØªÙ†')),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            onPressed: transcript.trim().isEmpty ? null : approveTranscript,
            icon: const Icon(Icons.check_circle_outline), label: Text(transcriptApproved ? 'Ù…ØªÙ† ØªØ£ÛŒÛŒØ¯ Ø´Ø¯Ù‡' : 'ØªØ£ÛŒÛŒØ¯ Ù…ØªÙ†'),
          ),
        ]),
        const SizedBox(height: 8),
        _subtitlePositionControls(),
        _editorToolSlider(label: 'Ø§Ù†Ø¯Ø§Ø²Ù‡ Ø²ÛŒØ±Ù†ÙˆÛŒØ³', value: subtitleFontSize, min: 12, max: 42,
          onChanged: (v) => setState(() => subtitleFontSize = v), suffix: ' px'),
        dropdownSetting('ÙÙˆÙ†Øª', subtitleFontFamily, ['Ù¾ÛŒØ´â€ŒÙØ±Ø¶', 'serif', 'monospace'],
            (v) => setState(() => subtitleFontFamily = v)),
        dropdownSetting('Ø±Ù†Ú¯ Ù…ØªÙ†', subtitleColorChoice, ['Ø³ÙÛŒØ¯', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø²Ø±Ø¯', 'Ø¢Ø¨ÛŒ', 'Ù…Ø´Ú©ÛŒ'],
            (v) => setState(() => subtitleColorChoice = v)),
        dropdownSetting('Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡', subtitleBackgroundChoice, ['Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù', 'Ù¾Ø±Ø±Ù†Ú¯', 'Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡'],
            (v) => setState(() => subtitleBackgroundChoice = v)),
        dropdownSetting('Ø±ÙˆØ´ Ù†Ù…Ø§ÛŒØ´', subtitleAnimation, ['ÛŒÚ©â€ŒØ¬Ø§', 'Ø­Ø±Ùâ€ŒØ¨Ù‡â€ŒØ­Ø±Ù', 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡', 'Ø¨Ø±Ø¬Ø³ØªÙ‡â€ŒØ³Ø§Ø²ÛŒ Ú©Ù„Ù…Ù‡ ÙØ¹Ø§Ù„'],
            (v) => setState(() => subtitleAnimation = v)),
        dropdownSetting('Ø§ÙÚ©Øª', subtitleEffect, subtitleEffectOptions,
            (v) => setState(() => subtitleEffect = v)),
      ]);

  Widget _inlineMusicToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(musicFile?.uri.pathSegments.last ?? 'Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ø§Ù†ØªØ®Ø§Ø¨ Ù†Ø´Ø¯Ù‡', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12))),
          OutlinedButton.icon(onPressed: addMusicTrack, icon: const Icon(Icons.add, color: gold), label: const Text('Ø§ÙØ²ÙˆØ¯Ù† Ù…ÙˆØ³ÛŒÙ‚ÛŒ')),
          if (musicFile != null) IconButton(onPressed: removeMusicTrack, tooltip: 'Ø­Ø°Ù Ù…ÙˆØ³ÛŒÙ‚ÛŒ', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
        ]),
        _editorToolSlider(label: 'Ø¨Ù„Ù†Ø¯ÛŒ Ù…ÙˆØ³ÛŒÙ‚ÛŒ', value: musicVolume, min: 0, max: 1,
            onChanged: (v) => setState(() => musicVolume = v), suffix: 'Ùª'),
        _editorToolSlider(label: 'Ø¨Ù„Ù†Ø¯ÛŒ ØµØ¯Ø§ÛŒ Ø§ØµÙ„ÛŒ ÙˆÛŒØ¯Ø¦Ùˆ', value: originalVolume, min: 0, max: 1,
            onChanged: (v) => setState(() => originalVolume = v), suffix: 'Ùª'),
      ]);

  Widget _inlineVoiceToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Ù†Ø±ÛŒØ´Ù†â€ŒÙ‡Ø§ÛŒ ØªÙˆÙ„ÛŒØ¯Ø´Ø¯Ù‡ Ø¯Ø± ÙØ¶Ø§ÛŒ Ø¬Ø§Ø±ÛŒ', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          IconButton(onPressed: loadVoiceLibrary, tooltip: 'Ø¨Ø§Ø±Ú¯Ø°Ø§Ø±ÛŒ Ø¯ÙˆØ¨Ø§Ø±Ù‡', icon: const Icon(Icons.refresh, color: gold)),
        ]),
        if (voiceLibrary.isEmpty)
          const Padding(padding: EdgeInsets.all(10), child: Text('ÙØ§ÛŒÙ„ Ù†Ø±ÛŒØ´Ù† Ø¯Ø± Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡ Ø§ÛŒÙ† ÙØ¶Ø§ Ù¾ÛŒØ¯Ø§ Ù†Ø´Ø¯. Ø§Ø¨ØªØ¯Ø§ Ø§Ø² Ø¨Ø®Ø´ ØªØ¨Ø¯ÛŒÙ„ Ù…ØªÙ† Ø¨Ù‡ ØµØ¯Ø§ØŒ ÛŒÚ© ÙØ§ÛŒÙ„ Ø¨Ø³Ø§Ø².', style: TextStyle(color: Colors.white60, fontSize: 11)))
        else
          ...voiceLibrary.map((file) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(voiceTrackFile?.path == file.path ? Icons.radio_button_checked : Icons.radio_button_off, color: gold),
            title: Text(file.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            subtitle: Text(voiceTrackFile?.path == file.path ? 'Ø§Ù†ØªØ®Ø§Ø¨â€ŒØ´Ø¯Ù‡ Ø¨Ø±Ø§ÛŒ ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ†' : 'Ø¨Ø±Ø§ÛŒ Ø§ÙØ²ÙˆØ¯Ù† Ø¨Ù‡ ÙˆÛŒØ¯Ø¦Ùˆ Ù„Ù…Ø³ Ú©Ù†', style: const TextStyle(fontSize: 10, color: Colors.white54)),
            onTap: () => setState(() { voiceTrackFile = file; }),
          )),
        if (voiceTrackFile != null)
          _editorToolSlider(label: 'Ø¨Ù„Ù†Ø¯ÛŒ Ù†Ø±ÛŒØ´Ù†', value: voiceTrackVolume, min: 0, max: 1,
              onChanged: (v) => setState(() => voiceTrackVolume = v), suffix: 'Ùª'),
        if (voiceTrackFile != null)
          TextButton.icon(onPressed: removeVoiceTrack, icon: const Icon(Icons.delete_outline, color: Colors.redAccent), label: const Text('Ø­Ø°Ù Ù†Ø±ÛŒØ´Ù† Ø§Ù†ØªØ®Ø§Ø¨â€ŒØ´Ø¯Ù‡')),
      ]);

  Widget _inlineTimelineToolPanel(double duration) {
    final safeStart = duration > 0 ? trimStartSeconds.clamp(0.0, duration).toDouble() : 0.0;
    final safeEnd = duration > .2 ? trimEndSeconds.clamp(safeStart + .1, duration).toDouble() : .1;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('ØªÙ†Ø¸ÛŒÙ… Ù…Ø­Ø¯ÙˆØ¯Ù‡ Ùˆ Ù†Ù‚Ø§Ø· ØªØ¯ÙˆÛŒÙ†', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
      if (duration > .2) ...[
        RangeSlider(
          values: RangeValues(safeStart, safeEnd), min: 0, max: duration,
          activeColor: gold, inactiveColor: Colors.white24,
          onChanged: (v) => setState(() { trimStartSeconds = v.start; trimEndSeconds = v.end; }),
        ),
        Text('Ø§Ø² ${safeStart.toStringAsFixed(1)} ØªØ§ ${safeEnd.toStringAsFixed(1)} Ø«Ø§Ù†ÛŒÙ‡', style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
      Wrap(spacing: 8, runSpacing: 5, children: [
        OutlinedButton.icon(onPressed: addSplitPoint, icon: const Icon(Icons.content_cut, color: gold), label: const Text('ØªÙ‚Ø³ÛŒÙ… Ø¯Ø± Ù…Ø­Ù„ Ù¾Ø®Ø´')),
        OutlinedButton.icon(onPressed: splitPoints.isEmpty ? null : deleteSelectedSegment, icon: const Icon(Icons.delete_sweep), label: const Text('Ø­Ø°Ù Ù‚Ø·Ø¹Ù‡')),
        OutlinedButton.icon(onPressed: () => setState(() { trimStartSeconds = 0; trimEndSeconds = duration; splitPoints.clear(); removedRanges.clear(); }), icon: const Icon(Icons.restart_alt), label: const Text('Ø¨Ø§Ø²Ù†Ø´Ø§Ù†ÛŒ ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ†')),
      ]),
    ]);
  }

  Widget _inlineExportToolPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        dropdownSetting('Ú©ÛŒÙÛŒØª Ø®Ø±ÙˆØ¬ÛŒ', outputQuality, ['720p', '1080p', '2K', '4K'],
            (v) => setState(() => outputQuality = v)),
        dropdownSetting('Ø§Ø¨Ø¹Ø§Ø¯ Ø®Ø±ÙˆØ¬ÛŒ', aspectRatio, editorRatioPresets.values.toSet().toList(),
            (v) => setState(() { aspectRatio = v; canvasPresetLabel = _defaultCanvasPresetForRatio(v); })),
        const SizedBox(height: 6),
        goldButton('Ø³Ø§Ø®Øª Ø®Ø±ÙˆØ¬ÛŒ Ù†Ù‡Ø§ÛŒÛŒ MP4', exportFinalVideo, icon: Icons.file_download_outlined),
      ]);

  Future<void> _saveAndCloseInlineTool() async {
    await _persistEditorToolChanges();
    if (mounted) setState(() => activeEditorTool = '');
  }

  Widget _editorToolPanel() {
    if (activeEditorTool.isEmpty) return const SizedBox.shrink();
    final heading = switch (activeEditorTool) {
      'canvas' => 'Ø¨ÙˆÙ… Ùˆ Ù†Ø³Ø¨Øª ØªØµÙˆÛŒØ±',
      'filter' => 'Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡ ÙÛŒÙ„ØªØ±Ù‡Ø§',
      'adjust' => 'ØªÙ†Ø¸ÛŒÙ… Ø­Ø±ÙÙ‡â€ŒØ§ÛŒ ØªØµÙˆÛŒØ±',
      'crop' => 'Ø¨Ø±Ø´ Ø¯Ø³ØªÛŒ ØªØµÙˆÛŒØ±',
      'text' => 'Ù„Ø§ÛŒÙ‡â€ŒÙ‡Ø§ÛŒ Ù…ØªÙ† Ø±ÙˆÛŒ ØªØµÙˆÛŒØ±',
      'subtitle' => 'Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ùˆ Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ',
      'music' => 'Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ùˆ ØµØ¯Ø§ÛŒ Ø§ØµÙ„ÛŒ',
      'voice' => 'Ù†Ø±ÛŒØ´Ù† Ùˆ ØµØ¯Ø§Ú¯Ø°Ø§Ø±ÛŒ',
      'timeline' => 'ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ† Ùˆ Ø¨Ø±Ø´ Ø²Ù…Ø§Ù†ÛŒ',
      'export' => 'Ø®Ø±ÙˆØ¬ÛŒ Ù†Ù‡Ø§ÛŒÛŒ',
      _ => 'Ø§Ø¨Ø²Ø§Ø± ØªØ¯ÙˆÛŒÙ†',
    };
    final icon = switch (activeEditorTool) {
      'canvas' => Icons.aspect_ratio,
      'filter' => Icons.filter_vintage,
      'adjust' => Icons.tune,
      'crop' => Icons.crop,
      'text' => Icons.text_fields,
      'subtitle' => Icons.subtitles,
      'music' => Icons.music_note,
      'voice' => Icons.record_voice_over,
      'timeline' => Icons.timeline,
      'export' => Icons.file_upload_outlined,
      _ => Icons.movie_outlined,
    };
    Widget content = switch (activeEditorTool) {
      'canvas' => _canvasToolPanel(),
      'filter' => _filterToolPanel(),
      'adjust' => _adjustToolPanel(),
      'crop' => _cropToolPanel(),
      'text' => _textOverlayEditor((videoController?.value.duration.inMilliseconds ?? 0).toDouble()),
      'subtitle' => _inlineSubtitleToolPanel(),
      'music' => _inlineMusicToolPanel(),
      'voice' => _inlineVoiceToolPanel(),
      'timeline' => _inlineTimelineToolPanel(videoController?.value.duration.inMilliseconds.toDouble() ?? 0),
      'export' => _inlineExportToolPanel(),
      _ => const SizedBox.shrink(),
    };
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      child: card(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon, color: gold), const SizedBox(width: 8), Expanded(child: Text(heading, style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 15))),
            IconButton(tooltip: 'Ø¨Ø³ØªÙ† Ù¾Ù†Ù„', onPressed: () => _cancelActiveEditorTool(), icon: const Icon(Icons.close, size: 19)),
          ]),
          const Divider(color: Colors.white12),
          content,
          if (['canvas', 'filter', 'adjust', 'crop'].contains(activeEditorTool))
            _editorPanelActions()
          else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => activeEditorTool = ''), icon: const Icon(Icons.close), label: const Text('Ø¨Ø³ØªÙ†'))),
                const SizedBox(width: 10),
                Expanded(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: _saveAndCloseInlineTool, icon: const Icon(Icons.save_outlined), label: const Text('Ø°Ø®ÛŒØ±Ù‡ Ùˆ Ø¨Ø³ØªÙ†'))),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _editorToolbar() => Container(
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 5),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _editorToolButton(Icons.aspect_ratio, 'Ø¨ÙˆÙ…', aspectRatio, 'canvas', _openCanvasTool),
            _editorToolButton(Icons.filter_vintage, 'ÙÛŒÙ„ØªØ±', videoFilterPreset, 'filter', _openFilterTool),
            _editorToolButton(Icons.tune, 'ØªÙ†Ø¸ÛŒÙ…', 'Ù†ÙˆØ± Ùˆ Ø±Ù†Ú¯', 'adjust', _openAdjustTool),
            _editorToolButton(Icons.crop, 'Ø¨Ø±Ø´', '${(cropWidth * cropHeight * 100).round()}Ùª', 'crop', _openCropTool),
            _editorToolButton(Icons.text_fields, 'Ù…ØªÙ†', '${textOverlayLayers.length} Ù„Ø§ÛŒÙ‡', 'text', () => _activateEditorTool('text')),
            _editorToolButton(Icons.subtitles, 'Ø²ÛŒØ±Ù†ÙˆÛŒØ³', transcriptApproved ? 'ØªØ£ÛŒÛŒØ¯Ø´Ø¯Ù‡' : 'Ù…ØªÙ†', 'subtitle', () => _activateEditorTool('subtitle')),
            _editorToolButton(Icons.music_note, 'Ù…ÙˆØ³ÛŒÙ‚ÛŒ', musicFile == null ? 'Ø§ÙØ²ÙˆØ¯Ù†' : 'Ø§ÙØ²ÙˆØ¯Ù‡â€ŒØ´Ø¯Ù‡', 'music', () => _activateEditorTool('music')),
            _editorToolButton(Icons.record_voice_over, 'Ù†Ø±ÛŒØ´Ù†', voiceTrackFile == null ? 'Ø§ÙØ²ÙˆØ¯Ù†' : 'Ø§ÙØ²ÙˆØ¯Ù‡â€ŒØ´Ø¯Ù‡', 'voice', () => _activateEditorTool('voice')),
            _editorToolButton(Icons.timeline, 'ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ†', 'Ù„Ø§ÛŒÙ‡â€ŒÙ‡Ø§', 'timeline', () => _activateEditorTool('timeline')),
            _editorToolButton(Icons.file_upload_outlined, 'Ø®Ø±ÙˆØ¬ÛŒ', outputQuality, 'export', () => _activateEditorTool('export')),
          ]),
        ),
      );

  Widget _editorToolButton(IconData icon, String title, String detail, String tool, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 78,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: activeEditorTool == tool ? gold.withOpacity(.17) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: activeEditorTool == tool ? gold : Colors.white12),
            ),
            child: Column(children: [
              Icon(icon, color: activeEditorTool == tool ? gold : Colors.white70, size: 22),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: activeEditorTool == tool ? gold : Colors.white70)),
              const SizedBox(height: 2),
              Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: Colors.white38)),
            ]),
          ),
        ),
      );

  Widget _cropSelectionOverlay(Size previewSize, Size sourceSize) {
    final sourceRatio = sourceSize.width / sourceSize.height;
    final viewRatio = previewSize.width / previewSize.height;
    final displayWidth = sourceRatio > viewRatio ? previewSize.width : previewSize.height * sourceRatio;
    final displayHeight = sourceRatio > viewRatio ? previewSize.width / sourceRatio : previewSize.height;
    final displayLeft = (previewSize.width - displayWidth) / 2;
    final displayTop = (previewSize.height - displayHeight) / 2;
    final cropRect = Rect.fromLTWH(
      displayLeft + cropLeft * displayWidth,
      displayTop + cropTop * displayHeight,
      cropWidth * displayWidth,
      cropHeight * displayHeight,
    );
    void dragStart(DragStartDetails details) {
      final point = details.localPosition;
      String target = 'move';
      const threshold = 26.0;
      final handles = <String, Offset>{
        'tl': cropRect.topLeft, 'tr': cropRect.topRight,
        'bl': cropRect.bottomLeft, 'br': cropRect.bottomRight,
        't': Offset(cropRect.center.dx, cropRect.top),
        'b': Offset(cropRect.center.dx, cropRect.bottom),
        'l': Offset(cropRect.left, cropRect.center.dy),
        'r': Offset(cropRect.right, cropRect.center.dy),
      };
      for (final entry in handles.entries) {
        if ((point - entry.value).distance <= threshold) { target = entry.key; break; }
      }
      _activeCropDrag = target;
    }
    void dragUpdate(DragUpdateDetails details) {
      final dx = details.delta.dx / displayWidth;
      final dy = details.delta.dy / displayHeight;
      setState(() {
        if (_activeCropDrag != 'move') cropRatioLock = 'Ø¢Ø²Ø§Ø¯';
        switch (_activeCropDrag) {
          case 't':
            cropTop = (cropTop + dy).clamp(0.0, cropTop + cropHeight - .10).toDouble();
            cropHeight = (cropHeight - dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          case 'b':
            cropHeight = (cropHeight + dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          case 'l':
            cropLeft = (cropLeft + dx).clamp(0.0, cropLeft + cropWidth - .10).toDouble();
            cropWidth = (cropWidth - dx).clamp(.10, 1.0 - cropLeft).toDouble();
            break;
          case 'r':
            cropWidth = (cropWidth + dx).clamp(.10, 1.0 - cropLeft).toDouble();
            break;
          case 'tl':
            cropLeft = (cropLeft + dx).clamp(0.0, cropLeft + cropWidth - .10).toDouble();
            cropTop = (cropTop + dy).clamp(0.0, cropTop + cropHeight - .10).toDouble();
            cropWidth = (cropWidth - dx).clamp(.10, 1.0 - cropLeft).toDouble();
            cropHeight = (cropHeight - dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          case 'tr':
            cropTop = (cropTop + dy).clamp(0.0, cropTop + cropHeight - .10).toDouble();
            cropWidth = (cropWidth + dx).clamp(.10, 1.0 - cropLeft).toDouble();
            cropHeight = (cropHeight - dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          case 'bl':
            cropLeft = (cropLeft + dx).clamp(0.0, cropLeft + cropWidth - .10).toDouble();
            cropWidth = (cropWidth - dx).clamp(.10, 1.0 - cropLeft).toDouble();
            cropHeight = (cropHeight + dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          case 'br':
            cropWidth = (cropWidth + dx).clamp(.10, 1.0 - cropLeft).toDouble();
            cropHeight = (cropHeight + dy).clamp(.10, 1.0 - cropTop).toDouble();
            break;
          default:
            cropLeft = (cropLeft + dx).clamp(0.0, 1.0 - cropWidth).toDouble();
            cropTop = (cropTop + dy).clamp(0.0, 1.0 - cropHeight).toDouble();
        }
      });
    }
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: dragStart,
        onPanUpdate: dragUpdate,
        child: CustomPaint(painter: _CropSelectionPainter(cropRect)),
      ),
    );
  }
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
            Text('Ù¾ÛŒØ´â€ŒÙ†Ù…Ø§ÛŒØ´ ÙˆÛŒØ¯Ø¦Ùˆ', style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }

    final ratioParts = aspectRatio.split(':');
    final canvasRatio = ratioParts.length == 2
        ? (double.tryParse(ratioParts[0]) ?? 9) / (double.tryParse(ratioParts[1]) ?? 16)
        : 9 / 16;
    final cropEditing = activeEditorTool == 'crop';
    final canvasColor = switch (canvasBackground) {
      'Ø³ÙÛŒØ¯' => Colors.white,
      'Ø®Ø§Ú©Ø³ØªØ±ÛŒ' => Colors.grey.shade700,
      _ => Colors.black,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: canvasRatio,
        child: LayoutBuilder(builder: (previewContext, constraints) {
          final previewSize = Size(constraints.maxWidth, constraints.maxHeight);
          final sourceWidth = c.value.size.width;
          final sourceHeight = c.value.size.height;
          final croppedSource = cropEditing
              ? SizedBox(
                  width: sourceWidth,
                  height: sourceHeight,
                  child: Transform.scale(
                    scaleX: cropFlipHorizontal ? -1.0 : 1.0,
                    scaleY: cropFlipVertical ? -1.0 : 1.0,
                    child: Transform.rotate(
                      angle: cropRotation * math.pi / 180.0,
                      child: ColorFiltered(
                        colorFilter: _editorHueColorFilter,
                        child: ColorFiltered(colorFilter: _editorPreviewColorFilter, child: VideoPlayer(c)),
                      ),
                    ),
                  ),
                )
              : ClipRect(
                  child: SizedBox(
                    width: sourceWidth * cropWidth,
                    height: sourceHeight * cropHeight,
                    child: Transform.translate(
                      offset: Offset(-sourceWidth * cropLeft, -sourceHeight * cropTop),
                      child: SizedBox(
                        width: sourceWidth,
                        height: sourceHeight,
                        child: Transform.scale(
                          scaleX: cropFlipHorizontal ? -1.0 : 1.0,
                          scaleY: cropFlipVertical ? -1.0 : 1.0,
                          child: Transform.rotate(
                            angle: cropRotation * math.pi / 180.0,
                            child: ColorFiltered(colorFilter: _editorHueColorFilter,
                              child: ColorFiltered(colorFilter: _editorPreviewColorFilter, child: VideoPlayer(c))),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
          final sourceVideo = FittedBox(
            fit: cropEditing ? BoxFit.contain : (canvasMode == 'Ø¬Ø§ÛŒâ€ŒØ¯Ø§Ø¯Ù†' ? BoxFit.contain : BoxFit.cover),
            child: croppedSource,
          );

          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned.fill(child: Container(color: canvasColor)),
              Positioned.fill(child: sourceVideo),
              if (cropEditing) _cropSelectionOverlay(previewSize, c.value.size),
              if (editVignette && !cropEditing)
                Positioned.fill(child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(colors: [Colors.transparent, Colors.black.withOpacity(.35)]))))),
              if (!cropEditing) ...textOverlayLayers.asMap().entries
                  .where((entry) => entry.value.text.trim().isNotEmpty &&
                      currentPositionSeconds >= entry.value.start &&
                      currentPositionSeconds <= entry.value.end)
                  .map((entry) => _textOverlayPreview(
                        entry.value,
                        entry.key,
                        previewSize,
                      )),
              if (!cropEditing && transcript.trim().isNotEmpty && subtitleSample.isNotEmpty)
                Align(
                  alignment: Alignment(subtitleHorizontalPosition, subtitleVerticalPosition),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanUpdate: (details) => _nudgeSubtitlePosition(
                      details.delta.dx / 180,
                      details.delta.dy / 180,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: _subtitleTransition,
                      child: Container(
                        key: ValueKey<String>('$subtitleEffect|$subtitleSample'),
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: _subtitlePreviewDecoration(),
                        child: Text.rich(
                          subtitlePreviewSpan(),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: subtitleFontSize,
                            fontFamily: subtitleFontFamily == 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶' ? null : subtitleFontFamily,
                            shadows: _subtitlePreviewShadows(),
                          ),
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
          );
        }),
      ),
    );
  }

  Widget modeCard(String title, String subtitle, IconData icon, Color color) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          if (busy) return;
          setState(() {
            workspace = title == 'ÙØ¶Ø§ÛŒ Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ';
            workspaceSelected = true;
            tab = 0;
            _tabHistory.clear();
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
                Text('ÙˆØ±ÙˆØ¯ Ø¨Ù‡ ÙØ¶Ø§', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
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
      _tabHistory.clear();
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
      textOverlayLayers.clear();
      selectedTextOverlayIndex = -1;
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
      status = 'ÙØ¶Ø§ÛŒ Ø¬Ø¯ÛŒØ¯ Ø±Ø§ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†ÛŒØ¯.';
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
                const Center(child: Text('Ø®Ù„Ù‚ Ú©Ù†ØŒ Ù…ØªÙØ§ÙˆØª Ø¨Ø§Ø´.', style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w600,
                ))),
                const SizedBox(height: 10),
                const Center(child: Text('Ø¨Ø±Ø§ÛŒ Ø´Ø±ÙˆØ¹ØŒ Ù†ÙˆØ¹ Ù¾Ø±ÙˆÚ˜Ù‡ Ø®ÙˆØ¯ Ø±Ø§ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†ÛŒØ¯.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white60))),
                const SizedBox(height: 30),
                modeCard('ÙØ¶Ø§ÛŒ Ø´Ø®ØµÛŒ', 'Ø¨Ø±Ø§ÛŒ ÙˆÙ„Ø§Ú¯ØŒ Ø³ÙØ± Ùˆ Ù…Ø­ØªÙˆØ§ÛŒ Ø´Ø¨Ú©Ù‡â€ŒÙ‡Ø§ÛŒ Ø§Ø¬ØªÙ…Ø§Ø¹ÛŒ',
                    Icons.person_outline, blue),
                const SizedBox(height: 14),
                modeCard('ÙØ¶Ø§ÛŒ Ú©Ø§Ø±ÛŒ', 'Ø¨Ø±Ø§ÛŒ Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ØŒ Ø¨Ø±Ù†Ø¯ Ùˆ Ù…Ø­ØªÙˆØ§ÛŒ Ú©Ø³Ø¨â€ŒÙˆÚ©Ø§Ø±',
                    Icons.business_center_outlined, gold),
                const SizedBox(height: 22),
                const Center(child: Text('ÙØ¶Ø§Ù‡Ø§ Ùˆ ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ÛŒ Ø°Ø®ÛŒØ±Ù‡â€ŒØ´Ø¯Ù‡ Ø§Ø² ÛŒÚ©Ø¯ÛŒÚ¯Ø± Ø¬Ø¯Ø§ Ù‡Ø³ØªÙ†Ø¯.',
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
                decoration: BoxDecoration(color: workspace == 'Ú©Ø§Ø±ÛŒ' ? gold.withOpacity(.14) : blue.withOpacity(.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: workspace == 'Ú©Ø§Ø±ÛŒ' ? gold : blue)),
                child: Text(workspace == 'Ú©Ø§Ø±ÛŒ' ? 'ÙØ¶Ø§ÛŒ Ú©Ø§Ø±ÛŒ' : 'ÙØ¶Ø§ÛŒ Ø´Ø®ØµÛŒ',
                  style: TextStyle(color: workspace == 'Ú©Ø§Ø±ÛŒ' ? gold : blue, fontSize: 11)),
              ),
              IconButton(
                tooltip: 'ØªØºÛŒÛŒØ± ÙØ¶Ø§',
                onPressed: changeWorkspace,
                icon: const Icon(Icons.swap_horiz, color: gold, size: 27),
              ),
              IconButton(
                tooltip: 'ØªÙ†Ø¸ÛŒÙ…Ø§Øª',
                onPressed: () => go(4),
                icon: const Icon(Icons.settings_outlined, color: gold, size: 27),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Ø³Ù„Ø§Ù…ØŒ Ú©Ø§Ø±Ø¨Ø± Ø¹Ø²ÛŒØ² ðŸ‘‹', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text('Ø¨Ù‡ AVHA Ø®ÙˆØ´ Ø¢Ù…Ø¯ÛŒØ› Ø¢Ù…Ø§Ø¯Ù‡â€ŒØ§ÛŒ Ú†ÛŒØ²ÛŒ Ù…ØªÙØ§ÙˆØª Ø®Ù„Ù‚ Ú©Ù†ÛŒØŸ',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => go(6),
            icon: const Icon(Icons.folder_open, color: gold),
            label: const Text('Ú©Ù„ÛŒÙ¾â€ŒÙ‡Ø§ÛŒ Ù…Ù†'),
          ),
          const SizedBox(height: 22),
          const Text('Ø´Ø±ÙˆØ¹ Ø³Ø±ÛŒØ¹', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          card(child: Column(children: [
            Row(children: [
              const Icon(Icons.video_library_outlined, color: gold, size: 30),
              const SizedBox(width: 10),
              const Expanded(child: Text('ÙˆÛŒØ¯Ø¦ÙˆÛŒ Ø®ÙˆØ¯ Ø±Ø§ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†')),
              TextButton(onPressed: busy ? null : pickVideo, child: const Text('Ø§Ù†ØªØ®Ø§Ø¨ ÙˆÛŒØ¯Ø¦Ùˆ')),
            ]),
            if (videoFile != null) ...[
              const SizedBox(height: 10),
              videoPreview(),
              const SizedBox(height: 7),
              Text(videoFile!.path.split(Platform.pathSeparator).last,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
              const SizedBox(height: 10),
              goldButton('Ø±ÙØªÙ† Ø¨Ù‡ Ù…Ø­ÛŒØ· ØªØ¯ÙˆÛŒÙ†', () => go(5), icon: Icons.movie_outlined),
            ],
          ])),
          const SizedBox(height: 18),
          const Text('Ø§Ø¨Ø²Ø§Ø±Ù‡Ø§ÛŒ Ù‡ÙˆØ´Ù…Ù†Ø¯', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          featureRow(Icons.subtitles, 'Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ù‡ÙˆØ´Ù…Ù†Ø¯', 'ØªØ¨Ø¯ÛŒÙ„ Ú¯ÙØªØ§Ø± ÙˆÛŒØ¯Ø¦Ùˆ Ø¨Ù‡ Ù…ØªÙ†', () => go(1), blue),
          featureRow(Icons.graphic_eq, 'Ù…ØªÙ† Ø¨Ù‡ Ú¯ÙØªØ§Ø±', 'ØªÙˆÙ„ÛŒØ¯ ØµØ¯Ø§ÛŒ ÙØ§Ø±Ø³ÛŒ', () => go(2), purple),
          featureRow(Icons.lightbulb_outline, 'Ø§ÛŒØ¯Ù‡ Ùˆ Ú©Ù¾Ø´Ù†', 'Ø¹Ù†ÙˆØ§Ù†ØŒ Ø³Ù†Ø§Ø±ÛŒÙˆØŒ Ú©Ù¾Ø´Ù† Ùˆ Ù‡Ø´ØªÚ¯', () => go(3), gold),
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
          Row(children: [
            IconButton(
              tooltip: 'Ø¨Ø§Ø²Ú¯Ø´Øª Ø¨Ù‡ ØµÙØ­Ù‡ Ù‚Ø¨Ù„',
              onPressed: () => unawaited(_navigateBack()),
              icon: const Icon(Icons.arrow_forward, color: gold),
            ),
            const Expanded(
              child: Text('Ø§Ø³ØªÙˆØ¯ÛŒÙˆÛŒ Ø²ÛŒØ±Ù†ÙˆÛŒØ³',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Ø§ÙˆÙ„ Ù…ØªÙ† Ø±Ø§ Ø§ØµÙ„Ø§Ø­ Ùˆ ØªØ£ÛŒÛŒØ¯ Ú©Ù†Ø› Ø³Ù¾Ø³ Ø¸Ø§Ù‡Ø± Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø±Ø§ ØªÙ†Ø¸ÛŒÙ… Ú©Ù†.',
                style: TextStyle(color: Colors.white60)),
          ),
          card(child: Column(children: [
            goldButton('Ø§Ø³ØªØ®Ø±Ø§Ø¬ Ù…ØªÙ† Ø§Ø² ÙˆÛŒØ¯Ø¦Ùˆ', videoFile == null ? null : transcribe, icon: Icons.subtitles),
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
                hintText: 'Ù…ØªÙ† ØªØ´Ø®ÛŒØµâ€ŒØ¯Ø§Ø¯Ù‡â€ŒØ´Ø¯Ù‡ Ø±Ø§ Ø§ÛŒÙ†Ø¬Ø§ Ø§ØµÙ„Ø§Ø­ Ú©Ù†Ø› Ù…Ø«Ù„Ø§Ù‹ Ú©Ù†Ø§ÙØŒ ØªØ±Ø§Ø² Ø³Ø§Ù†Øª Ùˆ Ø§Ù…â€ŒØ¯ÛŒâ€ŒØ§Ù...',
                labelText: 'Ù…ØªÙ† Ù‚Ø§Ø¨Ù„ ÙˆÛŒØ±Ø§ÛŒØ´ Ø²ÛŒØ±Ù†ÙˆÛŒØ³',
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Icon(transcriptApproved ? Icons.verified : Icons.edit_note,
                  color: transcriptApproved ? Colors.greenAccent : gold),
              const SizedBox(width: 8),
              Expanded(child: Text(
                transcriptApproved ? 'Ù…ØªÙ† ØªØ£ÛŒÛŒØ¯ Ø´Ø¯Ù‡Ø› Ù‡ÙˆØ´ Ù…ØµÙ†ÙˆØ¹ÛŒ Ø§Ø² Ù‡Ù…ÛŒÙ† Ù…ØªÙ† Ø§Ø³ØªÙØ§Ø¯Ù‡ Ù…ÛŒâ€ŒÚ©Ù†Ø¯.'
                    : 'Ù‚Ø¨Ù„ Ø§Ø² Ø³Ø§Ø®Øª Ú©Ù¾Ø´Ù† Ùˆ Ø§ÛŒØ¯Ù‡ØŒ Ù…ØªÙ† Ø±Ø§ Ø¨Ø±Ø±Ø³ÛŒ Ùˆ ØªØ£ÛŒÛŒØ¯ Ú©Ù†.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              )),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: busy || transcript.trim().isEmpty ? null : correctTranscript,
                icon: const Icon(Icons.spellcheck, color: gold),
                label: const Text('Ø§ØµÙ„Ø§Ø­ Ù‡ÙˆØ´Ù…Ù†Ø¯ Ù…ØªÙ†'),
              )),
              const SizedBox(width: 8),
              Expanded(child: goldButton(
                transcriptApproved ? 'Ù…ØªÙ† ØªØ£ÛŒÛŒØ¯ Ø´Ø¯' : 'ØªØ£ÛŒÛŒØ¯ Ù…ØªÙ†',
                transcript.trim().isEmpty ? null : approveTranscript,
                icon: Icons.check_circle_outline,
              )),
            ]),
          ])),
          const SizedBox(height: 16),
          sectionTitle('Ø·Ø±Ø§Ø­ÛŒ Ùˆ Ø¬Ø§ÛŒÚ¯Ø§Ù‡ Ø²ÛŒØ±Ù†ÙˆÛŒØ³'),
          if (videoFile != null) ...[
            videoPreview(height: 230),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Ø¨Ø±Ø§ÛŒ Ø¬Ø§Ø¨Ù‡â€ŒØ¬Ø§ÛŒÛŒØŒ Ù…ØªÙ† Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø±Ø§ Ø±ÙˆÛŒ ØªØµÙˆÛŒØ± Ø¨Ù‡ Ù‡Ø± Ø¬Ù‡Øª Ø¨Ú©Ø´.',
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
            ),
          ] else
            card(child: const Text('Ø¨Ø±Ø§ÛŒ Ø¯ÛŒØ¯Ù† Ù¾ÛŒØ´â€ŒÙ†Ù…Ø§ÛŒØ´ØŒ Ø§Ø¨ØªØ¯Ø§ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†.')),
          const SizedBox(height: 12),
          _subtitlePositionControls(),
          const SizedBox(height: 12),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ø§Ù†Ø¯Ø§Ø²Ù‡ ÙÙˆÙ†Øª: ${subtitleFontSize.round()}',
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
              decoration: const InputDecoration(labelText: 'Ù†ÙˆØ¹ ÙÙˆÙ†Øª'),
              items: const [
                DropdownMenuItem(value: 'Ù¾ÛŒØ´â€ŒÙØ±Ø¶', child: Text('Ù¾ÛŒØ´â€ŒÙØ±Ø¶')),
                DropdownMenuItem(value: 'serif', child: Text('Ø³Ø±ÛŒÙ')),
                DropdownMenuItem(value: 'monospace', child: Text('ØªÚ©â€ŒÙØ§ØµÙ„Ù‡')),
              ],
              onChanged: (v) { if (v != null) setState(() { subtitleFontFamily = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleColorChoice,
              decoration: const InputDecoration(labelText: 'Ø±Ù†Ú¯ Ù†ÙˆØ´ØªÙ‡'),
              items: ['Ø³ÙÛŒØ¯', 'Ø·Ù„Ø§ÛŒÛŒ', 'Ø²Ø±Ø¯', 'Ø¢Ø¨ÛŒ', 'Ù…Ø´Ú©ÛŒ']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleColorChoice = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleBackgroundChoice,
              decoration: const InputDecoration(labelText: 'Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡ Ø²ÛŒØ±Ù†ÙˆÛŒØ³'),
              items: ['Ù†ÛŒÙ…Ù‡â€ŒØ´ÙØ§Ù', 'Ù¾Ø±Ø±Ù†Ú¯', 'Ø¨Ø¯ÙˆÙ† Ù¾Ø³â€ŒØ²Ù…ÛŒÙ†Ù‡']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleBackgroundChoice = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleAnimation,
              decoration: const InputDecoration(labelText: 'Ø±ÙˆØ´ Ù†Ù…Ø§ÛŒØ´ Ú©Ù„Ù…Ø§Øª'),
              items: ['ÛŒÚ©â€ŒØ¬Ø§', 'Ø­Ø±Ùâ€ŒØ¨Ù‡â€ŒØ­Ø±Ù', 'Ú©Ù„Ù…Ù‡â€ŒØ¨Ù‡â€ŒÚ©Ù„Ù…Ù‡', 'Ø¨Ø±Ø¬Ø³ØªÙ‡â€ŒØ³Ø§Ø²ÛŒ Ú©Ù„Ù…Ù‡ ÙØ¹Ø§Ù„']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() { subtitleAnimation = v; scheduleProjectAutosave(); }); },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: subtitleEffect,
              decoration: const InputDecoration(labelText: 'Ø§ÙÚ©Øª ÙˆØ±ÙˆØ¯ Ùˆ Ù†Ù…Ø§ÛŒØ´ Ø²ÛŒØ±Ù†ÙˆÛŒØ³'),
              items: subtitleEffectOptions
                  .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) {
                if (v != null) setState(() {
                  subtitleEffect = v;
                  scheduleProjectAutosave();
                });
              },
            ),
          ])),
          const SizedBox(height: 12),
          card(child: Text(
            subtitleCues.isNotEmpty
                ? 'Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø§Ø² ØªØ´Ø®ÛŒØµ Ú¯ÙØªØ§Ø± Ø¯Ø±ÛŒØ§ÙØª Ø´Ø¯Ù‡ Ø§Ø³Øª. Ù¾Ø³ Ø§Ø² ØªØ£ÛŒÛŒØ¯ Ù…ØªÙ†ØŒ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø¯Ø± Ø®Ø±ÙˆØ¬ÛŒ MP4 Ú†Ø³Ø¨Ø§Ù†Ø¯Ù‡ Ù…ÛŒâ€ŒØ´ÙˆØ¯.'
                : 'Ø§Ú¯Ø± Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ Ú©Ù„Ù…Ù‡â€ŒØ§ÛŒ Ø§Ø² Ø³Ø±ÙˆÛŒØ³ Ø¯Ø±ÛŒØ§ÙØª Ù†Ø´ÙˆØ¯ØŒ Ù¾Ø³ Ø§Ø² ØªØ£ÛŒÛŒØ¯ Ù…ØªÙ† Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒ ØªÙ‚Ø±ÛŒØ¨ÛŒ Ø³Ø§Ø®ØªÙ‡ Ù…ÛŒâ€ŒØ´ÙˆØ¯.',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          )),
        ],
      );

  Widget voicePage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('ØªØ¨Ø¯ÛŒÙ„ Ù…ØªÙ† Ø¨Ù‡ ØµØ¯Ø§', subtitle: 'Ù…ØªÙ† Ø®ÙˆØ¯ Ø±Ø§ Ø¨Ø§ ØµØ¯Ø§ÛŒ ÙØ§Ø±Ø³ÛŒ Ø¨Ù‡ ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ ØªØ¨Ø¯ÛŒÙ„ Ú©Ù†.'),
          TextField(
            controller: voiceController,
            maxLines: 7,
            decoration: const InputDecoration(hintText: 'Ù…ØªÙ† Ù…ÙˆØ±Ø¯Ù†Ø¸Ø± Ø¨Ø±Ø§ÛŒ ØªØ¨Ø¯ÛŒÙ„ Ø¨Ù‡ ØµØ¯Ø§...'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: selectedVoice,
            decoration: const InputDecoration(labelText: 'ØµØ¯Ø§ÛŒ Ù¾Ø§ÛŒÙ‡ Ú¯ÙˆÛŒÙ†Ø¯Ù‡'),
            items: const [
              DropdownMenuItem(value: 'fa-IR-FaridNeural', child: Text('ÙØ±ÛŒØ¯Ø› ØµØ¯Ø§ÛŒ Ù…Ø±Ø¯ ÙØ§Ø±Ø³ÛŒ Ø§ÛŒØ±Ø§Ù†')),
              DropdownMenuItem(value: 'fa-IR-DilaraNeural', child: Text('Ø¯ÛŒÙ„Ø§Ø±Ø§Ø› ØµØ¯Ø§ÛŒ Ø²Ù† ÙØ§Ø±Ø³ÛŒ Ø§ÛŒØ±Ø§Ù†')),
            ],
            onChanged: (v) {
              if (v != null) setState(() {
                selectedVoice = v;
                scheduleProjectAutosave();
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedVoiceTone,
            decoration: const InputDecoration(labelText: 'Ø±Ù†Ú¯ Ùˆ ØªÙ† ØµØ¯Ø§'),
            items: const [
              DropdownMenuItem(value: 'natural', child: Text('Ø·Ø¨ÛŒØ¹ÛŒ')),
              DropdownMenuItem(value: 'warm', child: Text('Ú¯Ø±Ù… Ùˆ Ø¯Ù„Ù†Ø´ÛŒÙ†')),
              DropdownMenuItem(value: 'deep', child: Text('Ø¨Ù… Ùˆ Ù‚Ø¯Ø±ØªÙ…Ù†Ø¯')),
              DropdownMenuItem(value: 'bright', child: Text('Ø´ÙØ§Ù Ùˆ Ø±ÙˆØ´Ù†')),
              DropdownMenuItem(value: 'soft', child: Text('Ù†Ø±Ù… Ùˆ Ù„Ø·ÛŒÙ')),
            ],
            onChanged: (v) {
              if (v != null) setState(() {
                selectedVoiceTone = v;
                scheduleProjectAutosave();
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedSpeechStyle,
            decoration: const InputDecoration(labelText: 'Ù„Ø­Ù† Ú¯ÙØªØ§Ø±'),
            items: const [
              DropdownMenuItem(value: 'neutral', child: Text('Ø·Ø¨ÛŒØ¹ÛŒ Ùˆ Ù…Ø¹Ù…ÙˆÙ„ÛŒ')),
              DropdownMenuItem(value: 'friendly', child: Text('Ø¯ÙˆØ³ØªØ§Ù†Ù‡ Ùˆ ØµÙ…ÛŒÙ…ÛŒ')),
              DropdownMenuItem(value: 'formal', child: Text('Ø±Ø³Ù…ÛŒ Ùˆ Ø®Ø¨Ø±ÛŒ')),
              DropdownMenuItem(value: 'advertising', child: Text('ØªØ¨Ù„ÛŒØºØ§ØªÛŒ Ùˆ Ù¾Ø±Ø§Ù†Ø±Ú˜ÛŒ')),
              DropdownMenuItem(value: 'storytelling', child: Text('Ù‚ØµÙ‡â€ŒÚ¯ÙˆÛŒÛŒ Ùˆ Ø±ÙˆØ§ÛŒØª')),
              DropdownMenuItem(value: 'calm', child: Text('Ø¢Ø±Ø§Ù… Ùˆ Ø§Ø­Ø³Ø§Ø³ÛŒ')),
              DropdownMenuItem(value: 'energetic', child: Text('Ù‡ÛŒØ¬Ø§Ù†ÛŒ Ùˆ Ù¾Ø±ØªØ­Ø±Ú©')),
            ],
            onChanged: (v) {
              if (v != null) setState(() {
                selectedSpeechStyle = v;
                scheduleProjectAutosave();
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedPersianAccent,
            decoration: const InputDecoration(labelText: 'Ø´ÛŒÙˆÙ‡ Ø¨ÛŒØ§Ù† ÙØ§Ø±Ø³ÛŒ'),
            items: const [
              DropdownMenuItem(value: 'standard', child: Text('ÙØ§Ø±Ø³ÛŒ Ù…Ø¹ÛŒØ§Ø± Ø§ÛŒØ±Ø§Ù†')),
              DropdownMenuItem(value: 'tehrani', child: Text('ØªÙ‡Ø±Ø§Ù†ÛŒ Ù…Ø­Ø§ÙˆØ±Ù‡â€ŒØ§ÛŒ')),
            ],
            onChanged: (v) {
              if (v != null) setState(() {
                selectedPersianAccent = v;
                scheduleProjectAutosave();
              });
            },
          ),
          const SizedBox(height: 6),
          card(child: const Text(
            'Ø­Ø§Ù„Øª ØªÙ‡Ø±Ø§Ù†ÛŒØŒ Ø¹Ø¨Ø§Ø±Øªâ€ŒÙ‡Ø§ÛŒ Ø±Ø§ÛŒØ¬ Ø±Ø§ Ø¨Ù‡ Ø´Ú©Ù„ Ù…Ø­Ø§ÙˆØ±Ù‡â€ŒØ§ÛŒâ€ŒØªØ± Ø¨Ø±Ø§ÛŒ ØªÙ„ÙØ¸ ØªØ¨Ø¯ÛŒÙ„ Ù…ÛŒâ€ŒÚ©Ù†Ø¯. ØµØ¯Ø§ÛŒ Ù¾Ø§ÛŒÙ‡ Ù‡Ù…Ú†Ù†Ø§Ù† Ø§Ø² ØµØ¯Ø§Ù‡Ø§ÛŒ ÙØ§Ø±Ø³ÛŒ Ø§ÛŒØ±Ø§Ù† Ø§Ø³Øª Ùˆ Ù„Ù‡Ø¬Ù‡ Ø¢Ú©ÙˆØ³ØªÛŒÚ©ÛŒ Ù…Ø³ØªÙ‚Ù„ ØªÙ‡Ø±Ø§Ù†ÛŒ Ø¯Ø± Ø³Ø±ÙˆÛŒØ³ ÙØ¹Ù„ÛŒ ØªØ¶Ù…ÛŒÙ† Ù†Ù…ÛŒâ€ŒØ´ÙˆØ¯.',
            style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5),
          )),
          const SizedBox(height: 12),
          Text('Ø³Ø±Ø¹Øª Ú¯ÙØªØ§Ø±: ${voiceRateAdjustment.round()}Ùª', style: const TextStyle(fontSize: 12)),
          Slider(
            value: voiceRateAdjustment,
            min: -15,
            max: 15,
            divisions: 30,
            activeColor: gold,
            label: '${voiceRateAdjustment.round()}Ùª',
            onChanged: (v) => setState(() => voiceRateAdjustment = v),
            onChangeEnd: (_) => scheduleProjectAutosave(),
          ),
          Text('ØªÙ†Ø¸ÛŒÙ… Ø¸Ø±ÛŒÙ Ø²ÛŒØ± Ùˆ Ø¨Ù…ÛŒ ØµØ¯Ø§: ${voicePitchAdjustment.round()} Ù‡Ø±ØªØ²', style: const TextStyle(fontSize: 12)),
          Slider(
            value: voicePitchAdjustment,
            min: -10,
            max: 10,
            divisions: 20,
            activeColor: purple,
            label: '${voicePitchAdjustment.round()} Hz',
            onChanged: (v) => setState(() => voicePitchAdjustment = v),
            onChangeEnd: (_) => scheduleProjectAutosave(),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: busy ? null : previewVoiceSettings,
            icon: const Icon(Icons.headphones, color: gold),
            label: const Text('Ù¾Ø®Ø´ Ù†Ù…ÙˆÙ†Ù‡ ØµØ¯Ø§ÛŒ Ø§Ù†ØªØ®Ø§Ø¨â€ŒØ´Ø¯Ù‡'),
          ),
          const SizedBox(height: 12),
          goldButton('ØªÙˆÙ„ÛŒØ¯ ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ', createVoice, icon: Icons.graphic_eq),
          if (voiceResult.isNotEmpty) ...[
            const SizedBox(height: 14),
            card(child: SelectableText(voiceResult, style: const TextStyle(color: gold))),
          ],
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: Text('ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ÛŒ ØµÙˆØªÛŒ Ù…Ù†', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: loadVoiceLibrary, tooltip: 'Ø¨Ù‡â€ŒØ±ÙˆØ²Ø±Ø³Ø§Ù†ÛŒ', icon: const Icon(Icons.refresh, color: gold)),
          ]),
          Text('ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ÛŒ Ø³Ø§Ø®ØªÙ‡â€ŒØ´Ø¯Ù‡ Ø¯Ø± Ù¾ÙˆØ´Ù‡ Ø§Ø®ØªØµØ§ØµÛŒ AVHA Ù†Ú¯Ù‡Ø¯Ø§Ø±ÛŒ Ù…ÛŒâ€ŒØ´ÙˆÙ†Ø¯.', style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 10),
          if (voiceLibrary.isEmpty)
            card(child: const Row(children: [
              Icon(Icons.audio_file_outlined, color: gold, size: 30),
              SizedBox(width: 10),
              Expanded(child: Text('Ù‡Ù†ÙˆØ² ÙØ§ÛŒÙ„ ØµÙˆØªÛŒ Ø°Ø®ÛŒØ±Ù‡â€ŒØ´Ø¯Ù‡â€ŒØ§ÛŒ Ù†Ø¯Ø§Ø±ÛŒ.')),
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
                    tooltip: currentlyPlayingVoice == file.path ? 'ØªÙˆÙ‚Ù Ù¾Ø®Ø´' : 'Ù¾Ø®Ø´ ÙØ§ÛŒÙ„',
                    onPressed: () => playVoiceFile(file),
                    icon: Icon(currentlyPlayingVoice == file.path ? Icons.stop_circle_outlined : Icons.play_circle_outline, color: gold),
                  ),
                  IconButton(tooltip: 'Ø°Ø®ÛŒØ±Ù‡ Ø¯Ø± Ø¯Ø³ØªÚ¯Ø§Ù‡', onPressed: () => saveVoiceFile(file), icon: const Icon(Icons.save_alt, color: blue)),
                  IconButton(tooltip: 'Ø­Ø°Ù ÙØ§ÛŒÙ„', onPressed: () => deleteVoiceFile(file), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
                ])),
              );
            }),
        ],
      );

  Widget aiPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('Ø§Ø³ØªÙˆØ¯ÛŒÙˆÛŒ Ù‡ÙˆØ´Ù…Ù†Ø¯ AI', subtitle: 'Ø¨Ø±Ø§ÛŒ ÙØ¶Ø§ÛŒ ${workspace == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'} Ù…Ø­ØªÙˆØ§ÛŒ Ù…Ù†Ø§Ø³Ø¨ Ø¨Ø³Ø§Ø².'),
          card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.psychology_alt, color: purple, size: 48),
            const SizedBox(height: 8),
            const Text('ØªÙˆÙ„ÛŒØ¯ Ø§ÛŒØ¯Ù‡ØŒ Ø³Ù†Ø§Ø±ÛŒÙˆØŒ Ú©Ù¾Ø´Ù† Ùˆ Ù‡Ø´ØªÚ¯', textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            goldButton('Ø³Ø§Ø®Øª Ù…Ø­ØªÙˆØ§ÛŒ Ù¾ÛŒØ´Ù†Ù‡Ø§Ø¯ÛŒ', (transcript.trim().isEmpty || !transcriptApproved) ? null : createIdeas),
          ])),
          const SizedBox(height: 14),
          if (topic.isNotEmpty) resultCard('Ø¹Ù†ÙˆØ§Ù† Ù¾ÛŒØ´Ù†Ù‡Ø§Ø¯ÛŒ', topic),
          if (ideas.isNotEmpty) resultCard('Ø§ÛŒØ¯Ù‡ Ùˆ Ø³Ù†Ø§Ø±ÛŒÙˆ', ideas),
          if (caption.isNotEmpty) resultCard('Ú©Ù¾Ø´Ù†', caption),
          if (hashtags.isNotEmpty) resultCard('Ù‡Ø´ØªÚ¯â€ŒÙ‡Ø§', hashtags),
          if (transcript.trim().isEmpty || !transcriptApproved)
            const Padding(
              padding: EdgeInsets.only(top: 15),
              child: Text('Ø§Ø¨ØªØ¯Ø§ Ø¯Ø± Ø¨Ø®Ø´ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ØŒ Ù…ØªÙ† Ø±Ø§ Ø§ØµÙ„Ø§Ø­ Ùˆ ØªØ£ÛŒÛŒØ¯ Ú©Ù†.',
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
            const Expanded(child: Text('Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ÛŒ Ù…Ù†', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          ]),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              showAllProjects ? 'Ù†Ù…Ø§ÛŒØ´ Ù‡Ù…Ù‡ Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ÛŒ Ø´Ø®ØµÛŒ Ùˆ Ú©Ø§Ø±ÛŒ.' : 'ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ÛŒ Ø°Ø®ÛŒØ±Ù‡â€ŒØ´Ø¯Ù‡ Ø¯Ø± ÙØ¶Ø§ÛŒ ${workspace == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'}.',
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('ÙØ¶Ø§ÛŒ Ø¬Ø§Ø±ÛŒ'), selected: !showAllProjects,
                onSelected: (_) => setState(() => showAllProjects = false), selectedColor: gold.withOpacity(.22)),
            ChoiceChip(label: const Text('Ù‡Ù…Ù‡ Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§'), selected: showAllProjects,
                onSelected: (_) => setState(() => showAllProjects = true), selectedColor: gold.withOpacity(.22)),
          ]),
          const SizedBox(height: 10),
          if (clipsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).isEmpty)
            card(child: const Column(children: [
              Icon(Icons.video_library_outlined, color: gold, size: 42),
              SizedBox(height: 8),
              Text('Ù‡Ù†ÙˆØ² Ú©Ù„ÛŒÙ¾ÛŒ Ø¯Ø± Ø§ÛŒÙ† ÙØ¶Ø§ Ø°Ø®ÛŒØ±Ù‡ Ù†Ø´Ø¯Ù‡ Ø§Ø³Øª.'),
              SizedBox(height: 6),
              Text('Ø§Ø² Ù…Ø­ÛŒØ· ØªØ¯ÙˆÛŒÙ†ØŒ Ú¯Ø²ÛŒÙ†Ù‡ Â«Ø°Ø®ÛŒØ±Ù‡ Ø¯Ø± Ú©Ù„ÛŒÙ¾â€ŒÙ‡Ø§ÛŒ Ù…Ù†Â» Ø±Ø§ Ø¨Ø²Ù†.',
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
                  Text('${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(1)} Ù…Ú¯Ø§Ø¨Ø§ÛŒØª â€¢ ${clipWorkspace(file) == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                IconButton(tooltip: 'Ù¾Ø®Ø´ Ùˆ ØªØ¯ÙˆÛŒÙ†', onPressed: () => openClip(file),
                  icon: const Icon(Icons.play_circle_outline, color: gold)),
                PopupMenuButton<String>(
                  onSelected: (v) { if (v == 'rename') renameClip(file); if (v == 'delete') deleteClip(file); },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('ØªØºÛŒÛŒØ± Ù†Ø§Ù…')),
                    PopupMenuItem(value: 'delete', child: Text('Ø­Ø°Ù')),
                  ],
                ),
              ])),
            )),
          const SizedBox(height: 16),
          const Text('Ø®Ø±ÙˆØ¬ÛŒâ€ŒÙ‡Ø§ÛŒ Ù†Ù‡Ø§ÛŒÛŒ MP4', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (exportsLibrary.where((f) => showAllProjects || clipWorkspace(f) == workspace).isEmpty)
            card(child: const Text('Ù‡Ù†ÙˆØ² Ø®Ø±ÙˆØ¬ÛŒ Ù†Ù‡Ø§ÛŒÛŒ Ø¯Ø± Ø§ÛŒÙ† ÙØ¶Ø§ Ø³Ø§Ø®ØªÙ‡ Ù†Ø´Ø¯Ù‡ Ø§Ø³Øª.',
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
                  Text('${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(1)} Ù…Ú¯Ø§Ø¨Ø§ÛŒØª â€¢ ${clipWorkspace(file) == 'Ú©Ø§Ø±ÛŒ' ? 'Ú©Ø§Ø±ÛŒ' : 'Ø´Ø®ØµÛŒ'}',
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                IconButton(tooltip: 'Ø§Ø´ØªØ±Ø§Ú©â€ŒÚ¯Ø°Ø§Ø±ÛŒ', onPressed: () => shareVideoFile(file),
                    icon: const Icon(Icons.share_outlined, color: gold)),
                IconButton(tooltip: 'Ø­Ø°Ù Ø®Ø±ÙˆØ¬ÛŒ', onPressed: () => deleteExportFile(file),
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ])),
            )),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () async {
            await loadClipsLibrary();
            await loadExportsLibrary();
          }, icon: const Icon(Icons.refresh), label: const Text('Ø¨Ù‡â€ŒØ±ÙˆØ²Ø±Ø³Ø§Ù†ÛŒ Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡')),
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
          const Expanded(child: Text('Ø§Ø³ØªÙˆØ¯ÛŒÙˆÛŒ ØªØ¯ÙˆÛŒÙ† AVHA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          IconButton(tooltip: 'Ø°Ø®ÛŒØ±Ù‡ Ù¾Ø±ÙˆÚ˜Ù‡', onPressed: saveCurrentClipToLibrary,
              icon: const Icon(Icons.save_outlined, color: gold)),
        ]),
        if (!canEdit) ...[
          card(child: const Column(children: [
            Icon(Icons.movie_creation_outlined, color: gold, size: 44),
            SizedBox(height: 8),
            Text('Ø¨Ø±Ø§ÛŒ Ø´Ø±ÙˆØ¹ØŒ ÛŒÚ© ÙˆÛŒØ¯Ø¦Ùˆ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†.'),
          ])),
          const SizedBox(height: 10),
          goldButton('Ø§Ù†ØªØ®Ø§Ø¨ ÙˆÛŒØ¯Ø¦Ùˆ', pickVideo, icon: Icons.video_library),
        ] else ...[
          card(padding: const EdgeInsets.all(9), child: Column(children: [
            videoPreview(height: 245),
            const SizedBox(height: 8),
            Row(children: [
              Text(timeLabel(playhead), style: const TextStyle(color: gold)),
              const Spacer(),
              IconButton(
                tooltip: controller.value.isPlaying ? 'ØªÙˆÙ‚Ù' : 'Ù¾Ø®Ø´',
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
          const SizedBox(height: 10),
          _editorToolbar(),
          if (activeEditorTool.isNotEmpty && activeEditorTool != 'timeline') ...[
            const SizedBox(height: 8),
            _editorToolPanel(),
          ],
          if (activeEditorTool == 'timeline') ...[
            const SizedBox(height: 8),
            card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ† Ú†Ù†Ø¯Ù„Ø§ÛŒÙ‡', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Ù†ÙˆØ§Ø± Ø²Ù…Ø§Ù† Ø±Ø§ Ø¬Ø§Ø¨Ù‡â€ŒØ¬Ø§ Ú©Ù†ØŒ Ø§Ø¨ØªØ¯Ø§ Ùˆ Ø§Ù†ØªÙ‡Ø§ÛŒ Ø®Ø±ÙˆØ¬ÛŒ Ø±Ø§ Ù…Ø´Ø®Øµ Ú©Ù† Ùˆ Ù„Ø§ÛŒÙ‡â€ŒÙ‡Ø§ÛŒ ØµØ¯Ø§ØŒ Ù…ØªÙ† Ùˆ Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ø±Ø§ Ù…Ø¯ÛŒØ±ÛŒØª Ú©Ù†.',
                style: TextStyle(color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 12),
            Row(children: [
              Text('Ø¨Ø²Ø±Ú¯â€ŒÙ†Ù…Ø§ÛŒÛŒ ØªØ§ÛŒÙ…â€ŒÙ„Ø§ÛŒÙ† ${timelineZoom.toStringAsFixed(1)}Ã—', style: const TextStyle(fontSize: 11)),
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
                        _timelineTrack('ÙˆÛŒØ¯Ø¦Ùˆ', '${videoFile!.uri.pathSegments.last} â€¢ ${removedRanges.length} Ø­Ø°Ù', gold, Icons.video_file, duration),
                        _timelineTrack('Ù…ÙˆØ³ÛŒÙ‚ÛŒ', musicFile?.uri.pathSegments.last ?? 'Ø¨Ø±Ø§ÛŒ Ø§ÙØ²ÙˆØ¯Ù† Ù…ÙˆØ³ÛŒÙ‚ÛŒ Ù„Ù…Ø³ Ú©Ù†', blue, Icons.music_note, duration),
                        _timelineTrack('Ù†Ø±ÛŒØ´Ù†', voiceTrackFile?.uri.pathSegments.last ?? 'Ø§Ø² Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡ ØµØ¯Ø§ Ø§Ù†ØªØ®Ø§Ø¨ Ú©Ù†', purple, Icons.record_voice_over, duration),
                        _timelineTrack('Ø²ÛŒØ±Ù†ÙˆÛŒØ³', transcriptApproved ? '${subtitleCues.length} Ù‚Ø·Ø¹Ù‡ Ø²Ù…Ø§Ù†â€ŒØ¨Ù†Ø¯ÛŒâ€ŒØ´Ø¯Ù‡' : 'Ù…ØªÙ† ØªØ£ÛŒÛŒØ¯ Ù†Ø´Ø¯Ù‡', purple, Icons.subtitles, duration),
                        _timelineTrack('Ù…ØªÙ†', textOverlayLayers.isEmpty ? 'Ø¨Ø¯ÙˆÙ† Ù†ÙˆØ´ØªÙ‡ Ø§Ø¶Ø§ÙÙ‡' : '${textOverlayLayers.length} Ù„Ø§ÛŒÙ‡ Ù…ØªÙ†', Colors.tealAccent, Icons.text_fields, duration),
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
            Text('Ù…Ø­Ø¯ÙˆØ¯Ù‡ Ø¨Ø±Ø´: ${timeLabel(safeStart)} ØªØ§ ${timeLabel(safeEnd)}',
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
                icon: const Icon(Icons.restart_alt), label: const Text('Ø¨Ø§Ø²Ù†Ø´Ø§Ù†ÛŒ Ø¨Ø±Ø´â€ŒÙ‡Ø§'),
              ),
              OutlinedButton.icon(
                onPressed: addSplitPoint,
                icon: const Icon(Icons.content_cut, color: gold), label: const Text('ØªÙ‚Ø³ÛŒÙ… Ø¯Ø± Ù…Ø­Ù„ Ù¾Ø®Ø´'),
              ),
              OutlinedButton.icon(
                onPressed: splitPoints.isEmpty ? null : deleteSelectedSegment,
                icon: const Icon(Icons.delete_sweep, color: Colors.redAccent), label: const Text('Ø­Ø°Ù Ù‚Ø·Ø¹Ù‡ Ø¨ÛŒÙ† Ø¯Ùˆ Ù…Ø±Ø²'),
              ),
              OutlinedButton.icon(
                onPressed: addMusicTrack,
                icon: const Icon(Icons.library_music, color: blue), label: const Text('Ø§ÙØ²ÙˆØ¯Ù† Ù…ÙˆØ³ÛŒÙ‚ÛŒ'),
              ),
              OutlinedButton.icon(
                onPressed: addVoiceTrack,
                icon: const Icon(Icons.record_voice_over, color: purple), label: const Text('Ø§ÙØ²ÙˆØ¯Ù† Ù†Ø±ÛŒØ´Ù†'),
              ),
            ]),
            if (splitPoints.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Ù†Ù‚Ø§Ø· ØªÙ‚Ø³ÛŒÙ… (Ø¨Ø±Ø§ÛŒ Ø¬Ø§Ø¨Ù‡â€ŒØ¬Ø§ÛŒÛŒ Ù†Ø´Ø§Ù†Ú¯Ø± Ù„Ù…Ø³ Ú©Ù†):', style: TextStyle(color: Colors.white60, fontSize: 11)),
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
                Expanded(child: Text('${removedRanges.length} Ù‚Ø·Ø¹Ù‡ Ø¨Ø±Ø§ÛŒ Ø­Ø°Ù Ø¹Ù„Ø§Ù…Øªâ€ŒÚ¯Ø°Ø§Ø±ÛŒ Ø´Ø¯Ù‡', style: const TextStyle(color: Colors.redAccent, fontSize: 11))),
                TextButton.icon(onPressed: undoLastDeletedSegment, icon: const Icon(Icons.undo), label: const Text('Ø¨Ø±Ú¯Ø±Ø¯Ø§Ù†Ø¯Ù† Ø¢Ø®Ø±ÛŒÙ† Ø­Ø°Ù')),
              ]),
            ],
            if (musicFile != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(musicFile!.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: blue, fontSize: 11))),
                IconButton(onPressed: removeMusicTrack, tooltip: 'Ø­Ø°Ù Ù…ÙˆØ³ÛŒÙ‚ÛŒ', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ]),
              Text('Ø¨Ù„Ù†Ø¯ÛŒ Ù…ÙˆØ³ÛŒÙ‚ÛŒ: ${(musicVolume * 100).round()}Ùª', style: const TextStyle(fontSize: 11)),
              Slider(value: musicVolume, min: 0, max: 1, activeColor: blue,
                  onChanged: (v) => setState(() { musicVolume = v; scheduleProjectAutosave(); })),
            ],
            Text('ØµØ¯Ø§ÛŒ Ø§ØµÙ„ÛŒ ÙˆÛŒØ¯Ø¦Ùˆ: ${(originalVolume * 100).round()}Ùª', style: const TextStyle(fontSize: 11)),
            Slider(value: originalVolume, min: 0, max: 1, activeColor: gold,
                onChanged: (v) => setState(() { originalVolume = v; scheduleProjectAutosave(); })),
            if (voiceTrackFile != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(voiceTrackFile!.uri.pathSegments.last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: purple, fontSize: 11))),
                IconButton(onPressed: removeVoiceTrack, tooltip: 'Ø­Ø°Ù Ù†Ø±ÛŒØ´Ù†', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
              ]),
              Text('Ø¨Ù„Ù†Ø¯ÛŒ Ù†Ø±ÛŒØ´Ù†: ${(voiceTrackVolume * 100).round()}Ùª', style: const TextStyle(fontSize: 11)),
              Slider(value: voiceTrackVolume, min: 0, max: 1, activeColor: purple,
                  onChanged: (v) => setState(() { voiceTrackVolume = v; scheduleProjectAutosave(); })),
            ],
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => setState(() => activeEditorTool = ''),
                icon: const Icon(Icons.arrow_back), label: const Text('Ø¨Ø§Ø²Ú¯Ø´Øª'),
              )),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                onPressed: () async { await _persistEditorToolChanges(); if (mounted) setState(() => activeEditorTool = ''); },
                icon: const Icon(Icons.save_outlined), label: const Text('Ø°Ø®ÛŒØ±Ù‡ ØªØºÛŒÛŒØ±Ø§Øª'),
              )),
            ]),
          ])),
          ],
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
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ù…ØªÙˆØ¬Ù‡ Ø´Ø¯Ù…'))],
      ),
    );
  }

  Widget settingsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          sectionTitle('ØªÙ†Ø¸ÛŒÙ…Ø§Øª', subtitle: 'Ø´Ø®ØµÛŒâ€ŒØ³Ø§Ø²ÛŒ ØªØ¬Ø±Ø¨Ù‡ Ø§Ø³ØªÙØ§Ø¯Ù‡ Ø§Ø² AVHA'),
          card(child: Row(children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(color: gold.withOpacity(.15), shape: BoxShape.circle),
              child: const Icon(Icons.person_outline, color: gold, size: 30),
            ),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ú©Ø§Ø±Ø¨Ø± AVHA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              Text('Ø¨Ø¯ÙˆÙ† Ù†ÛŒØ§Ø² Ø¨Ù‡ Ø­Ø³Ø§Ø¨ Ú©Ø§Ø±Ø¨Ø±ÛŒ', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ])),
            const Icon(Icons.check_circle, color: Colors.green),
          ])),
          const SizedBox(height: 12),
          settingsGroup('ØªÙ†Ø¸ÛŒÙ…Ø§Øª ØªØ¯ÙˆÛŒÙ†', Icons.movie_outlined, [
            dropdownSetting('Ú©ÛŒÙÛŒØª Ù¾ÛŒØ´â€ŒÙØ±Ø¶ Ø®Ø±ÙˆØ¬ÛŒ', outputQuality, ['720p', '1080p', '2K', '4K'],
                (v) => setState(() { outputQuality = v; scheduleProjectAutosave(); })),
            dropdownSetting('Ù†Ø³Ø¨Øª ØªØµÙˆÛŒØ± Ù¾ÛŒØ´â€ŒÙØ±Ø¶', aspectRatio, editorRatioPresets.values.toSet().toList(),
                (v) => setState(() { aspectRatio = v; canvasPresetLabel = _defaultCanvasPresetForRatio(v); scheduleProjectAutosave(); })),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ø°Ø®ÛŒØ±Ù‡ Ø®ÙˆØ¯Ú©Ø§Ø± Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§'),
              subtitle: const Text('Ø°Ø®ÛŒØ±Ù‡ Ø®ÙˆØ¯Ú©Ø§Ø± ØªØºÛŒÛŒØ±Ø§Øª Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ÛŒÛŒ Ú©Ù‡ Ø¯Ø± Ú©ØªØ§Ø¨Ø®Ø§Ù†Ù‡ Ø°Ø®ÛŒØ±Ù‡ Ø´Ø¯Ù‡â€ŒØ§Ù†Ø¯'),
              value: autoSave,
              activeColor: gold,
              onChanged: (v) => setState(() => autoSave = v),
            ),
          ]),
          settingsGroup('Ù‡ÙˆØ´ Ù…ØµÙ†ÙˆØ¹ÛŒ', Icons.psychology_outlined, [
            dropdownSetting('Ù„Ø­Ù† Ù…ØªÙ†', aiTone, ['Ø¯ÙˆØ³ØªØ§Ù†Ù‡', 'Ø±Ø³Ù…ÛŒ', 'ØªØ¨Ù„ÛŒØºØ§ØªÛŒ', 'ØµÙ…ÛŒÙ…ÛŒ'],
                (v) => setState(() { aiTone = v; scheduleProjectAutosave(); })),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ØµØ¯Ø§ÛŒ Ú¯ÙˆÛŒÙ†Ø¯Ù‡'),
              subtitle: Text(selectedVoice == 'fa-IR-FaridNeural' ? 'ØµØ¯Ø§ÛŒ Ù…Ø±Ø¯' : 'ØµØ¯Ø§ÛŒ Ø²Ù†'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => setState(() {
                selectedVoice = selectedVoice == 'fa-IR-FaridNeural'
                    ? 'fa-IR-DilaraNeural' : 'fa-IR-FaridNeural';
                scheduleProjectAutosave();
              }),
            ),
          ]),
          settingsGroup('ÙØ¶Ø§ÛŒ Ø°Ø®ÛŒØ±Ù‡â€ŒØ³Ø§Ø²ÛŒ', Icons.storage_outlined, [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Ù…Ø¬Ù„Ø¯ Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ Ùˆ Ø®Ø±ÙˆØ¬ÛŒâ€ŒÙ‡Ø§'),
              subtitle: Text('ÙØ§ÛŒÙ„â€ŒÙ‡Ø§ Ø¯Ø± Ù¾ÙˆØ´Ù‡ AVHA Ùˆ Ø¬Ø¯Ø§Ú¯Ø§Ù†Ù‡ Ø¨Ø±Ø§ÛŒ Ù‡Ø± ÙØ¶Ø§ Ø°Ø®ÛŒØ±Ù‡ Ù…ÛŒâ€ŒØ´ÙˆÙ†Ø¯.'),
            ),
          ]),
          settingsGroup('Ø¯Ø±Ø¨Ø§Ø±Ù‡ AVHA', Icons.info_outline, [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('AVHA â€“ AI Content Studio'),
              subtitle: Text('Ø®Ù„Ù‚ Ú©Ù†ØŒ Ù…ØªÙØ§ÙˆØª Ø¨Ø§Ø´.'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Ø§Ø¨ÙˆØ§Ù„ÙØ¶Ù„ Ù‡Ø§Ø´Ù…ÛŒ'),
              subtitle: Text('Founder & Creator | Ø§ÛŒØ¯Ù‡â€ŒÙ¾Ø±Ø¯Ø§Ø² Ùˆ Ø³Ø§Ø²Ù†Ø¯Ù‡ AVHA'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.camera_alt_outlined, color: gold),
              title: const Text('Ø§ÛŒÙ†Ø³ØªØ§Ú¯Ø±Ø§Ù… Ø³Ø§Ø²Ù†Ø¯Ù‡'),
              subtitle: const Text('@aboalfazl7852'),
              onTap: () => showInfo('Ø§ÛŒÙ†Ø³ØªØ§Ú¯Ø±Ø§Ù… Ø³Ø§Ø²Ù†Ø¯Ù‡', 'https://www.instagram.com/aboalfazl7852/'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Ù†Ø³Ø®Ù‡ Ø¨Ø±Ù†Ø§Ù…Ù‡'),
              subtitle: Text('Ù†Ø³Ø®Ù‡ Ø¢Ø²Ù…Ø§ÛŒØ´ÛŒ ØªÙˆØ³Ø¹Ù‡'),
            ),
          ]),
          const SizedBox(height: 12),
          const Center(child: Text('Ø­Ø³Ø§Ø¨ Ú©Ø§Ø±Ø¨Ø±ÛŒØŒ Ú©Ø¯ ÙˆØ±ÙˆØ¯ Ùˆ Ø±Ù…Ø² Ø¹Ø¨ÙˆØ± ÙØ¹Ù„Ø§Ù‹ Ø¯Ø± Ø¨Ø±Ù†Ø§Ù…Ù‡ ÙˆØ¬ÙˆØ¯ Ù†Ø¯Ø§Ø±Ø¯.',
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

  Widget _buildBottomToolbar(int selectedTab) {
    const destinations = <({int index, IconData icon, String label, String tooltip})>[
      (index: 0, icon: Icons.home_outlined, label: 'Ø®Ø§Ù†Ù‡', tooltip: 'Ø±ÙØªÙ† Ø¨Ù‡ Ø®Ø§Ù†Ù‡'),
      (index: 6, icon: Icons.folder_open, label: 'Ù¾Ø±ÙˆÚ˜Ù‡', tooltip: 'Ù¾Ø±ÙˆÚ˜Ù‡â€ŒÙ‡Ø§ÛŒ Ù…Ù†'),
      (index: 5, icon: Icons.movie_outlined, label: 'ØªØ¯ÙˆÛŒÙ†', tooltip: 'Ù…Ø­ÛŒØ· ØªØ¯ÙˆÛŒÙ† ÙˆÛŒØ¯Ø¦Ùˆ'),
      (index: 1, icon: Icons.subtitles_outlined, label: 'Ø²ÛŒØ±Ù†ÙˆÛŒØ³', tooltip: 'Ø²ÛŒØ±Ù†ÙˆÛŒØ³ Ù‡ÙˆØ´Ù…Ù†Ø¯'),
      (index: 2, icon: Icons.graphic_eq, label: 'ØµØ¯Ø§', tooltip: 'ØªØ¨Ø¯ÛŒÙ„ Ù…ØªÙ† Ø¨Ù‡ ØµØ¯Ø§'),
      (index: 3, icon: Icons.auto_awesome_outlined, label: 'Ù‡ÙˆØ´', tooltip: 'Ø§Ø³ØªÙˆØ¯ÛŒÙˆÛŒ Ù‡ÙˆØ´Ù…Ù†Ø¯'),
      (index: 4, icon: Icons.settings_outlined, label: 'ØªÙ†Ø¸ÛŒÙ…Ø§Øª', tooltip: 'ØªÙ†Ø¸ÛŒÙ…Ø§Øª Ø¨Ø±Ù†Ø§Ù…Ù‡'),
    ];

    return Material(
      color: panel,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: destinations.map((destination) {
              final isSelected = selectedTab == destination.index;
              return Expanded(
                child: Tooltip(
                  message: destination.tooltip,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => go(destination.index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? gold.withOpacity(.16) : Colors.transparent,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            destination.icon,
                            size: 21,
                            color: isSelected ? gold : Colors.white60,
                          ),
                          const SizedBox(height: 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                destination.label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? gold : Colors.white60,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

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
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_navigateBack());
      },
      child: Directionality(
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
        bottomNavigationBar: _buildBottomToolbar(safeTab),
        ),
      ),
    );
  }
}
