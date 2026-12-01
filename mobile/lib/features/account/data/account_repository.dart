import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';

/// Password and email changes of the signed-in customer (website
/// `changeProcurementPassword`, `requestProcurementEmailChange`, ...). Every
/// method throws only `ApiFailure`s. Never log what is passed in.
class AccountRepository {
  const AccountRepository({required this._dio, required this._api});

  final Dio _dio;
  final Api _api;

  /// `POST /api/auth/change-password` (Better Auth, native response shape,
  /// so the raw call like `AuthRepository`). Other sessions stay valid, as on
  /// the website.
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await guardApi(
      () => _dio.post<Object?>(
        '/api/auth/change-password',
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
      ),
    );
  }

  /// `POST /api/me/email/challenge`: mails a code to the current address
  /// (accounts without a password).
  Future<void> sendEmailChallenge() async {
    await guardApi(() => _api.account.sendEmailChallenge());
  }

  /// `POST /api/me/email`: [password] for password accounts, otherwise the
  /// emailed [code]. Returns the pending new address.
  Future<String> requestEmailChange({
    required String email,
    String? password,
    String? code,
  }) async {
    final response = await guardApi(
      () => _api.account.requestEmailChange(
        body: RequestEmailChangeRequest(
          email: email,
          password: password ?? '',
          code: code ?? '',
        ),
      ),
    );
    return response.data.pendingEmail;
  }

  /// `POST /api/me/email/resend`.
  Future<void> resendEmailChange() async {
    await guardApi(() => _api.account.resendEmailChange());
  }

  /// `POST /api/me/email/cancel`.
  Future<void> cancelEmailChange() async {
    await guardApi(() => _api.account.cancelEmailChange());
  }

  /// `POST /api/me/close/challenge`: mails a close-account code to the
  /// current address (accounts without a password).
  Future<void> sendCloseAccountChallenge() async {
    await guardApi(() => _api.account.sendCloseAccountChallenge());
  }

  /// `POST /api/me/close`: closes the account (data is kept on the server,
  /// sign-in is blocked). [password] for password accounts, otherwise the
  /// emailed [code].
  Future<void> closeAccount({String? password, String? code}) async {
    await guardApi(
      () => _api.account.closeAccount(
        body: CloseAccountRequest(password: password, code: code),
      ),
    );
  }
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(
    dio: ref.watch(dioProvider),
    api: ref.watch(apiProvider),
  ),
);
