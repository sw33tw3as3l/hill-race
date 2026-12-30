import 'dart:io';

import 'package:race_server/race_server.dart';

Future<void> main() async {
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await RaceServer.start(InternetAddress.anyIPv4, port);
  stdout.writeln('Race server is listening on port ${server.port}');
}
