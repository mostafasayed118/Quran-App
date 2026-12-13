import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'canonical_json.dart';

/// Verifies an Ed25519 [signature] (base64) over the canonical JSON of
/// [document] without its `signature` field, against [publicKeyB64].
///
/// Shared by every signed document the app consumes (version policy, audio
/// integrity manifest, reciter catalog). Any malformed input is simply not
/// authentic; the caller decides what rejection means (ignore, fail open).
Future<bool> verifySignedDocument({
  required String publicKeyB64,
  required String signature,
  required Map<String, Object?> document,
}) async {
  try {
    final publicKey = SimplePublicKey(
      base64Decode(publicKeyB64),
      type: KeyPairType.ed25519,
    );
    final unsigned = Map<String, Object?>.from(document)..remove('signature');
    return await Ed25519().verify(
      utf8.encode(canonicalJson(unsigned)),
      signature: Signature(base64Decode(signature), publicKey: publicKey),
    );
  } on Object {
    return false;
  }
}
