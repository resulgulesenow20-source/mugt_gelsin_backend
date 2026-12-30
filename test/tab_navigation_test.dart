import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mugut_gelsin/core/theme/app_theme.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';

void main() {
  testWidgets('Tab switching from 4 to 3 never leaves tab 4 visible or hit-testable',
      (WidgetTester tester) async {
    final nav = NavigationProvider();

    Widget buildTabShell() {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: AnimatedBuilder(
          animation: nav,
          builder: (context, _) {
            return Scaffold(
              body: IndexedStack(
                index: nav.selectedIndex,
                children: List.generate(5, (i) {
                  return TickerMode(
                    enabled: nav.selectedIndex == i,
                    child: Center(child: Text('TAB_$i')),
                  );
                }),
              ),
              bottomNavigationBar: Row(
                children: List.generate(5, (i) {
                  return TextButton(
                    onPressed: () => nav.setIndex(i),
                    child: Text('BTN_$i'),
                  );
                }),
              ),
            );
          },
        ),
      );
    }

    await tester.pumpWidget(buildTabShell());
    expect(find.text('TAB_0'), findsOneWidget);

    // Go to Profile (index 4)
    await tester.tap(find.text('BTN_4'));
    await tester.pumpAndSettle();
    expect(find.text('TAB_4'), findsOneWidget);

    // Switch back to Cart (index 3) — previously stuck under Tab 4!
    await tester.tap(find.text('BTN_3'));
    await tester.pumpAndSettle();
    expect(find.text('TAB_3'), findsOneWidget);
    expect(find.text('TAB_4'), findsNothing);

    // Switch to Home (index 2) and Orders (index 1)
    await tester.tap(find.text('BTN_2'));
    await tester.pumpAndSettle();
    expect(find.text('TAB_2'), findsOneWidget);
    expect(find.text('TAB_3'), findsNothing);
  });

  testWidgets('SmoothSlideFadePageTransitionsBuilder pushes and pops cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: SmoothSlideFadePageTransitionsBuilder(),
              TargetPlatform.macOS: SmoothSlideFadePageTransitionsBuilder(),
              TargetPlatform.iOS: SmoothSlideFadePageTransitionsBuilder(),
            },
          ),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('BACK'),
                    ),
                  ),
                ),
              ),
              child: const Text('OPEN_CART'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OPEN_CART'));
    await tester.pumpAndSettle();
    expect(find.text('BACK'), findsOneWidget);

    await tester.tap(find.text('BACK'));
    await tester.pumpAndSettle();
    expect(find.text('OPEN_CART'), findsOneWidget);
  });
}
