import 'dart:io';

const defaultServerPort = 8080;

/// Reads an address such as 192.168.1.5:8080 or wss://race.example.com.
Uri? parseServerAddress(String text) {
  var address = text.trim();
  if (address.isEmpty) return null;
  address = address
      .replaceFirst('https://', 'wss://')
      .replaceFirst('http://', 'ws://');
  final isPlain = !address.contains('://');
  final uri = Uri.tryParse(isPlain ? 'ws://$address' : address);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'ws' && uri.scheme != 'wss') return null;
  return isPlain && !uri.hasPort ? uri.replace(port: defaultServerPort) : uri;
}

/// Address of this phone on the local network, or null without a network.
Future<String?> findLocalAddress() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  );
  // Wi-Fi and hotspot come before mobile data and VPN.
  bool isWifi(NetworkInterface i) =>
      i.name.contains('wlan') || i.name.startsWith('ap');
  final sorted = [
    ...interfaces.where(isWifi),
    ...interfaces.where((i) => !isWifi(i)),
  ];
  return sorted.isEmpty ? null : sorted.first.addresses.first.address;
}
