/// 纯 Dart 的网易云加密实现（weapi / eapi）。
///
/// 不依赖服务器：客户端直接用用户网络请求 music.163.com / interface3。
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

const _weapiKey = '0CoJUm6Qyw8W8jud';
const _weapiIv = '0102030405060708';
const _eapiKey = 'e82ckenh8dichen8';
const _rsaModulusHex =
    'e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7';
const _rsaExponent = 0x10001;

String _md5Hex(String input) =>
    crypto.md5.convert(utf8.encode(input)).toString();

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

List<int> _fromHex(String hex) {
  final out = <int>[];
  for (var i = 0; i + 1 < hex.length; i += 2) {
    out.add(int.parse(hex.substring(i, i + 2), radix: 16));
  }
  return out;
}

/// weapi：AES-CBC 两层 + RSA 加密随机密钥。
Map<String, String> weapiEncrypt(Map<String, dynamic> payload) {
  final secret = _randomBase62(16);
  final json = jsonEncode(payload);
  final first = _aesCbcEncrypt(
    utf8.encode(_weapiKey),
    utf8.encode(_weapiIv),
    utf8.encode(json),
  );
  final outer = _aesCbcEncrypt(
    utf8.encode(secret),
    utf8.encode(_weapiIv),
    utf8.encode(base64Encode(first)),
  );
  final reversed = utf8.encode(secret).reversed.toList();
  final big = BigInt.parse(_hex(reversed), radix: 16);
  final modulus = BigInt.parse(_rsaModulusHex, radix: 16);
  final enc = big.modPow(BigInt.from(_rsaExponent), modulus);
  final encHex = enc.toRadixString(16).padLeft(256, '0');
  return {
    'params': base64Encode(outer),
    'encSecKey': encHex,
  };
}

/// eapi：AES-128-ECB，明文为 `path-36cd479b6b5-json-36cd479b6b5-md5`。
String eapiEncrypt(String path, Map<String, dynamic> payload) {
  final text = jsonEncode(payload);
  final digest = _md5Hex('nobody${path}use${text}md5forencrypt');
  final plain = '$path-36cd479b6b5-$text-36cd479b6b5-$digest';
  final cipher = _aesEcbEncrypt(utf8.encode(_eapiKey), utf8.encode(plain));
  return _hex(cipher).toUpperCase();
}

String _randomBase62(int length) {
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final rnd = Random.secure();
  return List.generate(length, (_) => chars[rnd.nextInt(chars.length)]).join();
}

// ---------------------------------------------------------------------------
// AES-128（只做加密，PKCS#7 填充）
// ---------------------------------------------------------------------------

final List<int> _sbox = _buildSBox();

List<int> _buildSBox() {
  final box = List<int>.filled(256, 0);
  for (var x = 0; x < 256; x++) {
    final inv = x == 0 ? 0 : _gfPow(x, 254);
    var s = inv;
    for (var i = 1; i <= 4; i++) {
      s ^= _rotl8(inv, i);
    }
    box[x] = (s ^ 0x63) & 0xFF;
  }
  return box;
}

int _rotl8(int x, int shift) => ((x << shift) | (x >> (8 - shift))) & 0xFF;

int _gfMul(int a, int b) {
  var p = 0;
  var aa = a;
  var bb = b;
  for (var i = 0; i < 8; i++) {
    if (bb & 1 != 0) p ^= aa;
    final hi = aa & 0x80;
    aa = (aa << 1) & 0xFF;
    if (hi != 0) aa ^= 0x1B;
    bb >>= 1;
  }
  return p;
}

int _gfPow(int a, int e) {
  var result = 1;
  var base = a;
  var exp = e;
  while (exp > 0) {
    if (exp & 1 != 0) result = _gfMul(result, base);
    base = _gfMul(base, base);
    exp >>= 1;
  }
  return result;
}

List<int> _expandKey(List<int> key) {
  final w = List<int>.filled(176, 0);
  for (var i = 0; i < 16; i++) {
    w[i] = key[i];
  }
  var rcon = 1;
  for (var i = 4; i < 44; i++) {
    var temp = w.sublist((i - 1) * 4, i * 4);
    if (i % 4 == 0) {
      final t0 = temp[0];
      temp = [temp[1], temp[2], temp[3], t0];
      for (var j = 0; j < 4; j++) {
        temp[j] = _sbox[temp[j]];
      }
      temp[0] ^= rcon;
      rcon = _gfMul(rcon, 2);
    }
    for (var j = 0; j < 4; j++) {
      w[i * 4 + j] = w[(i - 4) * 4 + j] ^ temp[j];
    }
  }
  return w;
}

List<int> _encryptBlock(List<int> roundKeys, List<int> input) {
  final s = List<int>.from(input);
  void addRoundKey(int round) {
    for (var i = 0; i < 16; i++) {
      s[i] ^= roundKeys[round * 16 + i];
    }
  }

  void subBytes() {
    for (var i = 0; i < 16; i++) {
      s[i] = _sbox[s[i]];
    }
  }

  void shiftRows() {
    final copy = List<int>.from(s);
    for (var r = 1; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        s[r + 4 * c] = copy[r + 4 * ((c + r) % 4)];
      }
    }
  }

  void mixColumns() {
    for (var c = 0; c < 4; c++) {
      final a0 = s[4 * c];
      final a1 = s[4 * c + 1];
      final a2 = s[4 * c + 2];
      final a3 = s[4 * c + 3];
      s[4 * c] = _gfMul(a0, 2) ^ _gfMul(a1, 3) ^ a2 ^ a3;
      s[4 * c + 1] = a0 ^ _gfMul(a1, 2) ^ _gfMul(a2, 3) ^ a3;
      s[4 * c + 2] = a0 ^ a1 ^ _gfMul(a2, 2) ^ _gfMul(a3, 3);
      s[4 * c + 3] = _gfMul(a0, 3) ^ a1 ^ a2 ^ _gfMul(a3, 2);
    }
  }

  addRoundKey(0);
  for (var round = 1; round <= 9; round++) {
    subBytes();
    shiftRows();
    mixColumns();
    addRoundKey(round);
  }
  subBytes();
  shiftRows();
  addRoundKey(10);
  return s;
}

List<int> _pkcs7(List<int> data) {
  final pad = 16 - (data.length % 16);
  return [...data, ...List<int>.filled(pad, pad)];
}

List<int> _aesEcbEncrypt(List<int> key, List<int> data) {
  final roundKeys = _expandKey(key);
  final padded = _pkcs7(data);
  final out = <int>[];
  for (var i = 0; i < padded.length; i += 16) {
    out.addAll(_encryptBlock(roundKeys, padded.sublist(i, i + 16)));
  }
  return out;
}

List<int> _aesCbcEncrypt(List<int> key, List<int> iv, List<int> data) {
  final roundKeys = _expandKey(key);
  final padded = _pkcs7(data);
  final out = <int>[];
  var prev = iv;
  for (var i = 0; i < padded.length; i += 16) {
    final block = <int>[];
    for (var j = 0; j < 16; j++) {
      block.add(padded[i + j] ^ prev[j]);
    }
    final encrypted = _encryptBlock(roundKeys, block);
    out.addAll(encrypted);
    prev = encrypted;
  }
  return out;
}

/// 供本地自检使用：AES-128-ECB 标准向量。
String aesSelfTestHex() {
  final key = _fromHex('000102030405060708090a0b0c0d0e0f');
  final plain = _fromHex('00112233445566778899aabbccddeeff');
  return _hex(_aesEcbEncrypt(key, plain).sublist(0, 16));
}
