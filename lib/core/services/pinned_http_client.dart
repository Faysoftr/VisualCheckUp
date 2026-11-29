import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class ConfiguredPinnedHttpClient extends http.BaseClient {
  ConfiguredPinnedHttpClient({required Set<String> sha256Pins})
    : _sha256Pins = sha256Pins
          .map((pin) => pin.trim())
          .where((pin) => pin.isNotEmpty)
          .toSet() {
    _inner = HttpClient();
    if (_sha256Pins.isNotEmpty) {
      _inner.badCertificateCallback = (certificate, host, port) {
        final fingerprint =
            'sha256/${base64Encode(sha256.convert(certificate.der).bytes)}';
        return _sha256Pins.contains(fingerprint);
      };
    }
  }

  final Set<String> _sha256Pins;
  late final HttpClient _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final ioRequest = await _inner.openUrl(request.method, request.url);
    ioRequest.headers.set(
      HttpHeaders.acceptHeader,
      request.headers[HttpHeaders.acceptHeader] ?? '*/*',
    );
    request.headers.forEach(ioRequest.headers.set);

    if (request is http.Request) {
      ioRequest.add(request.bodyBytes);
    }
    final ioResponse = await ioRequest.close();
    final responseHeaders = <String, String>{};
    ioResponse.headers.forEach((name, values) {
      responseHeaders[name] = values.join(',');
    });
    return http.StreamedResponse(
      ioResponse,
      ioResponse.statusCode,
      headers: responseHeaders,
      reasonPhrase: ioResponse.reasonPhrase,
      isRedirect: ioResponse.isRedirect,
      persistentConnection: ioResponse.persistentConnection,
      contentLength: ioResponse.contentLength,
    );
  }

  @override
  void close() => _inner.close(force: true);

  Set<String> get pins => Set.unmodifiable(_sha256Pins);
}
