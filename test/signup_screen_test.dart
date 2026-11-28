import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/api_client.dart';
import 'package:spend_wise/features/authentication/auth_provider.dart';
import 'package:spend_wise/features/authentication/signup_screen.dart';

void main() {
  testWidgets('shows field errors and does not submit an invalid form',
      (tester) async {
    final controller = _RecordingSignUpController();
    await _pumpSignUp(tester, controller);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(controller.submissions, isEmpty);
  });

  testWidgets('rejects a confirmation that does not match the password',
      (tester) async {
    final controller = _RecordingSignUpController();
    await _pumpSignUp(tester, controller);

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'),
        'Asha Rao');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'), 'asha@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'Strong-pass1!');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm password'), 'Different1!');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(controller.submissions, isEmpty);
  });

  testWidgets('passes the entered details to the provider and shows the server error inline',
      (tester) async {
    final controller = _RecordingSignUpController(
      failWith: 'An account with this email already exists',
    );
    await _pumpSignUp(tester, controller);

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'),
        '  Asha Rao ');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'), 'asha@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'), 'Strong-pass1!');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm password'), 'Strong-pass1!');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(controller.submissions, ['  Asha Rao |asha@example.com']);
    expect(find.text('An account with this email already exists'),
        findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}

Future<void> _pumpSignUp(
    WidgetTester tester, _RecordingSignUpController controller) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith((ref) => controller)],
      child: const MaterialApp(home: SignUpScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

class _RecordingSignUpController extends AuthController {
  _RecordingSignUpController({this.failWith}) : super(_EmptyApiClient());

  final String? failWith;
  final List<String> submissions = [];

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    submissions.add('$fullName|$email');
    final failure = failWith;
    if (failure == null) return;
    final request = RequestOptions(path: '/auth/signup');
    throw DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 409,
        data: {'message': failure},
      ),
    );
  }
}

class _EmptyApiClient extends ApiClient {
  @override
  Future<String?> readAccessToken() async => null;
}

