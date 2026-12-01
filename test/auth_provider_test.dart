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

  test('connection error during restore keeps the stored token', () async {
    final api = _RestoreApiClient(DioException(
      requestOptions: RequestOptions(path: '/auth/me'),
      type: DioExceptionType.connectionError,
    ));
    final controller = AuthController(api);
    await Future<void>.delayed(const Duration(milliseconds: 900));

    expect(api.clearCount, 0);
    expect(controller.state.isLoading, isFalse);
    expect(controller.state.isAuthenticated, isFalse);
    controller.dispose();
  });

  test('401 that could not be refreshed clears the stored token', () async {
    final api = _RestoreApiClient(_statusError(401));
    final controller = AuthController(api);
    await Future<void>.delayed(const Duration(milliseconds: 900));

    expect(api.clearCount, 1);
    expect(controller.state.isLoading, isFalse);
    expect(controller.state.isAuthenticated, isFalse);
    controller.dispose();
  });
}

DioException _statusError(int status) {
  final request = RequestOptions(path: '/auth/me');
  return DioException(
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: status),
  );
}

class _RestoreApiClient extends ApiClient {
  _RestoreApiClient(this._error);

  final DioException _error;
  int clearCount = 0;

  @override
  Future<String?> readAccessToken() async => 'stored-token';

  @override
  Future<Map<String, dynamic>> currentUser() async => throw _error;

  @override
  Future<void> clearTokens() async {
    clearCount++;
  }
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
