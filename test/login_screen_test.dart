import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/app.dart';
import 'package:spend_wise/core/network/api_client.dart';
import 'package:spend_wise/features/authentication/auth_provider.dart';
import 'package:spend_wise/features/authentication/app_loading_screen.dart';
import 'package:spend_wise/features/authentication/login_screen.dart';

void main() {
  testWidgets('failed login keeps form values and displays server error',
      (tester) async {
    final api = _PendingApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const SpendWiseApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();

    final emailField = find.widgetWithText(TextFormField, 'Email address');
    final passwordField = find.widgetWithText(TextFormField, 'Password');
    await tester.enterText(emailField, 'person@example.com');
    await tester.enterText(passwordField, 'wrong-password');
    await tester.tap(find.text('Sign in securely'));
    await tester.pump();

    expect(tester.widget<TextFormField>(emailField).controller!.text,
        'person@example.com');
    expect(tester.widget<TextFormField>(passwordField).controller!.text,
        'wrong-password');

    api.loginCompleter.completeError(
      DioException(
        requestOptions: RequestOptions(path: '/auth/login'),
        response: Response(
          requestOptions: RequestOptions(path: '/auth/login'),
          statusCode: 401,
          data: {'message': 'Invalid credentials'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(tester.widget<TextFormField>(emailField).controller!.text,
        'person@example.com');
    expect(tester.widget<TextFormField>(passwordField).controller!.text,
        'wrong-password');
  });

  testWidgets('opening screen animates with the full SpendWise logo',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppLoadingScreen()));
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'SpendWise Logo.png',
      ),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the redesigned sign-in layout and inline errors',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _RejectedSignInController()),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A clearer view of your money'), findsOneWidget);
    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Sign in securely'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'SpendWise Symbol Logo.png',
      ),
      findsNWidgets(2),
    );

    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'),
        'user@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'incorrect');
    await tester.tap(find.text('Sign in securely'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(find.text('Sign in securely'), findsOneWidget);
  });
}

class _RejectedSignInController extends AuthController {
  _RejectedSignInController() : super(_EmptyApiClient());

  @override
  Future<void> signIn(String email, String password) async {
    state = state.copyWith(isSigningIn: true);
    final request = RequestOptions(path: '/auth/login');
    try {
      throw DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 401,
          data: {'message': 'Invalid credentials'},
        ),
      );
    } finally {
      state = state.copyWith(isSigningIn: false);
    }
  }
}

class _EmptyApiClient extends ApiClient {
  @override
  Future<String?> readAccessToken() async => null;
}

class _PendingApiClient extends ApiClient {
  final loginCompleter = Completer<Map<String, dynamic>>();

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<Map<String, dynamic>> login(String email, String password) =>
      loginCompleter.future;
}
