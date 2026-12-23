import '../l10n/app_localizations.dart';

/// Why a call to the server failed, as far as the patient can do something
/// about it.
enum ApiErrorKind { noConnection, server, notFound, tooManyRequests }

class ApiException implements Exception {
  const ApiException(this.kind, {this.statusCode});

  final ApiErrorKind kind;
  final int? statusCode;

  /// For the debug log only: screens show [apiErrorText].
  @override
  String toString() => 'ApiException(${kind.name}, $statusCode)';
}

/// The short message for the patient. Never the exception itself: it can hold
/// the server's address.
String apiErrorText(AppLocalizations l10n, Object error) {
  final kind = error is ApiException ? error.kind : ApiErrorKind.server;
  return switch (kind) {
    ApiErrorKind.noConnection => l10n.errorNoConnection,
    ApiErrorKind.server => l10n.errorServer,
    ApiErrorKind.notFound => l10n.errorCodeNotFound,
    ApiErrorKind.tooManyRequests => l10n.errorTooManyRequests,
  };
}
