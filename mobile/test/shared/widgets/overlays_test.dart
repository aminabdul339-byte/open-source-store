import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/shared/widgets/app_bottom_sheet.dart';
import 'package:jiyun_app_client/shared/widgets/app_confirm_dialog.dart';

import '../../support/test_app.dart';

Widget _host(void Function(BuildContext) onPressed) => testApp(
  Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => onPressed(context),
        child: const Text('open'),
      ),
    ),
  ),
);

void main() {
  group('showAppConfirmDialog', () {
    Future<bool?> open(WidgetTester tester) async {
      bool? result;
      await tester.pumpWidget(
        _host((context) async {
          result = await showAppConfirmDialog(
            context,
            title: 'Are you sure you want to delete this address?',
            message: 'This action cannot be undone',
            confirmLabel: 'Delete',
          );
        }),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('renders title, message and both actions', (tester) async {
      await open(tester);
      expect(
        find.text('Are you sure you want to delete this address?'),
        findsOneWidget,
      );
      expect(find.text('This action cannot be undone'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('confirm returns true', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host((context) async {
          result = await showAppConfirmDialog(
            context,
            title: 'T',
            confirmLabel: 'Delete',
          );
        }),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('cancel and scrim tap return false', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host((context) async {
          result = await showAppConfirmDialog(
            context,
            title: 'T',
            confirmLabel: 'Delete',
          );
        }),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      result = null;
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  group('showAppBottomSheet', () {
    testWidgets('returns the popped value and null when dismissed', (
      tester,
    ) async {
      String? result = 'unset';
      await tester.pumpWidget(
        _host((context) async {
          result = await showAppBottomSheet<String>(
            context,
            builder: (context) => ListTile(
              title: const Text('pick'),
              onTap: () => Navigator.of(context).pop('picked'),
            ),
          );
        }),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('pick'));
      await tester.pumpAndSettle();
      expect(result, 'picked');

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });

    testWidgets('is capped at 85% of the screen height', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host((context) {
          showAppBottomSheet<void>(
            context,
            builder: (context) => ListView(
              shrinkWrap: true,
              children: [
                for (var i = 0; i < 60; i++)
                  SizedBox(height: 48, child: Text('row $i')),
              ],
            ),
          );
        }),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final sheet = tester.getRect(find.byType(BottomSheet));
      expect(sheet.height, lessThanOrEqualTo(800 * 0.85 + 0.01));
      expect(sheet.height, greaterThan(800 * 0.8));
      expect(sheet.bottom, 800);
    });
  });
}
