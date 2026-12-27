import 'dart:io';

import 'package:enough_mail/src/private/util/discover_helper.dart';
import 'package:test/test.dart';

void main() {
  test('a failed https autoconfig request is not repeated over http', () async {
    final log = <String>[];
    // A proxy on this computer sees every request; it refuses https.
    final proxy = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => proxy.close(force: true));
    proxy.listen((request) async {
      log.add('${request.method} ${request.uri}');
      request.response.statusCode = request.method == 'CONNECT' ? 502 : 200;
      await request.response.close();
    });

    final config = await HttpOverrides.runZoned(
      () => DiscoverHelper.discoverFromAutoConfigSubdomain('qa@example.test'),
      findProxyFromEnvironment: (_, _) => 'PROXY 127.0.0.1:${proxy.port}',
    );

    expect(config, isNull);
    expect(log, hasLength(1));
    expect(log.single, startsWith('CONNECT '));
    expect(log.single, contains('autoconfig.example.test:443'));
    expect(log.single, isNot(contains('qa')));
  });
}
