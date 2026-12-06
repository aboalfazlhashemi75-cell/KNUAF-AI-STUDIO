import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knuaf_ai_studio/main.dart';

void main() {
  testWidgets('AVHA starts with workspace selection only', (tester) async {
    await tester.pumpWidget(const AvhaApp());

    expect(find.text('AVHA'), findsOneWidget);
    expect(find.text('فضای شخصی'), findsOneWidget);
    expect(find.text('فضای کاری'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('استودیوی هوشمند AI'), findsNothing);
  });

  testWidgets('workspace tools appear only after a workspace is selected',
      (tester) async {
    await tester.pumpWidget(const AvhaApp());
    await tester.tap(find.text('فضای شخصی'));
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('زیرنویس'), findsOneWidget);
  });
}
