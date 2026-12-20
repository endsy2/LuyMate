import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Scripted fake server: records every request and answers via [handle].
class FakeServer implements HttpClientAdapter {
  FakeServer(this.handle);
  final (int, Object) Function(RequestOptions o) handle;
  final requests = <RequestOptions>[];
  int count(String path) => requests.where((r) => r.path == path).length;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(o);
    await Future<void>.delayed(Duration.zero);
    final (status, json) = handle(o);
    return ResponseBody.fromString(
      jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) => closedByForce = closedByForce || force;
  bool closedByForce = false;
}
