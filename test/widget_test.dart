import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:on_the_go/main.dart';
import 'package:on_the_go/providers/contact_provider.dart';
import 'package:on_the_go/providers/followup_provider.dart';
import 'package:on_the_go/providers/prayer_provider.dart';

void main() {
  setUp(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App renders with bottom navigation', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ContactProvider()),
          ChangeNotifierProvider(create: (_) => FollowUpProvider()),
          ChangeNotifierProvider(create: (_) => PrayerProvider()),
        ],
        child: const OnTheGoApp(),
      ),
    );

    expect(find.byType(IndexedStack), findsOneWidget);
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_outlined), findsOneWidget);
    expect(find.byIcon(Icons.favorite_outline), findsOneWidget);
  });
}
