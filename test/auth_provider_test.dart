import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/api_client.dart';
import 'package:spend_wise/features/authentication/auth_provider.dart';

void main() {
  test('failed sign-in leaves startup state settled and clears submit state',
      () async {
    final controller = AuthController(_FailingApiClient());
    await Future<void>.delayed(const Duration(milliseconds: 900));

    expect(controller.state.isLoading, isFalse);
    await expectLater(
      controller.signIn('person@example.com', 'incorrect'),
      throwsA(isA<DioException>()),
    );

    expect(controller.state.isLoading, isFalse);
    expect(controller.state.isSigningIn, isFalse);
    expect(controller.state.isAuthenticated, isFalse);
    controller.dispose();
  });
}

class _FailingApiClient extends ApiClient {
  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    final request = RequestOptions(path: '/auth/login');
    throw DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 401,
        data: {'message': 'Invalid credentials'},
      ),
    );
  }
}
