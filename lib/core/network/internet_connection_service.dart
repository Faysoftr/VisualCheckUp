import 'dart:io';

class InternetConnectionService {
  const InternetConnectionService._();

  static Future<bool> hasInternet() async {
    try {
      final addresses = await InternetAddress.lookup('example.com');
      return addresses.any((address) => !address.isLoopback);
    } on SocketException {
      return false;
    }
  }
}
