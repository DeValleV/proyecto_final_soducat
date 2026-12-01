import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finalproject/core/constants/app_constants.dart';
import 'package:finalproject/core/theme/app_theme.dart';
import 'package:finalproject/screens/login_screen.dart';

void main() {
  testWidgets('LoginScreen renders with AppTheme', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
