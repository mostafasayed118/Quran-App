import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One scripted CDN reply: the status and the JSON body.
typedef FakeReply = ({int status, String body});

/// A scriptable [HttpClientAdapter] shared by the pack/download tests.
///
/// [handler] answers per request; when it is null, [body] is served with 200.
/// [requested] records every dispatched URI, so a test can assert on the
/// sequence without opting in.
///
/// Five test files used to carry their own copy of this class with slightly
/// different fields; a CDN contract change silently left four of them behind.
class FakeCdn implements HttpClientAdapter {
  FakeCdn({this.handler, this.body = ''});

  Future<FakeReply> Function(RequestOptions request)? handler;
  String body;
  final List<String> requested = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requested.add(options.uri.toString());
    final scripted = handler;
    final FakeReply reply;
    if (scripted != null) {
      reply = await scripted(options);
    } else if (body.isNotEmpty) {
      reply = (status: 200, body: body);
    } else {
      throw StateError('unexpected request: ${options.uri}');
    }
    final bytes = Uint8List.fromList(utf8.encode(reply.body));
    return ResponseBody(
      Stream<Uint8List>.value(bytes),
      reply.status,
      headers: <String, List<String>>{
        Headers.contentLengthHeader: ['${bytes.length}'],
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
