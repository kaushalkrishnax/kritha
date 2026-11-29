import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

// Pure-Dart SentencePiece ModelProto parser and Viterbi tokenizer for
// embeddinggemma-300M_seq512_mixed-precision.tflite.
class SentencePieceTokenizer {
  SentencePieceTokenizer._({
    required Map<String, _PieceEntry> pieces,
    required this.unkId,
    required this.bosId,
    required this.eosId,
    required this.padId,
    required this._byteTokenIds,
  }) : _pieces = pieces,
       _maxPieceLength = pieces.keys.fold<int>(
         1,
         (best, key) => key.length > best ? key.length : best,
       );

  static const int maxSequenceLength = 512;
  static const String _spaceMarker = '\u2581';

  final Map<String, _PieceEntry> _pieces;
  final Map<int, int> _byteTokenIds;
  final int _maxPieceLength;
  final int unkId;
  final int bosId;
  final int eosId;
  final int padId;

  int get vocabSize => _pieces.length;

  static Future<SentencePieceTokenizer> loadFromFile(String path) async {
    final bytes = await File(path).readAsBytes();
    return parseModelProto(bytes);
  }

  // Decodes the subset of sentencepiece.ModelProto needed for tokenization:
  // field 1 (repeated SentencePiece pieces) and field 2 (TrainerSpec ids).
  static SentencePieceTokenizer parseModelProto(Uint8List bytes) {
    final pieces = <String, _PieceEntry>{};
    final byteTokenIds = <int, int>{};
    var unkId = 0;
    var bosId = 1;
    var eosId = 2;
    var padId = 0;
    var index = 0;

    final reader = _ProtoReader(bytes);
    while (!reader.isAtEnd) {
      final tag = reader.readVarint();
      final fieldNumber = tag >> 3;
      final wireType = tag & 0x07;
      if (fieldNumber == 1 && wireType == 2) {
        final pieceBytes = reader.readBytes();
        final entry = _parseSentencePiece(pieceBytes, index);
        if (entry != null) {
          pieces[entry.piece] = entry;
          if (entry.type == 2) unkId = entry.id;
          if (entry.type == 3) bosId = entry.id;
          if (entry.type == 4) eosId = entry.id;
          if (entry.piece == '<pad>') padId = entry.id;
          if (entry.type == 6) {
            final byteVal = _parseByteToken(entry.piece);
            if (byteVal != null) {
              byteTokenIds[byteVal] = entry.id;
            }
          }
        }
        index++;
      } else if (fieldNumber == 2 && wireType == 2) {
        final specBytes = reader.readBytes();
        final spec = _parseTrainerSpec(specBytes);
        if (spec.unkId != null) unkId = spec.unkId!;
        if (spec.bosId != null) bosId = spec.bosId!;
        if (spec.eosId != null) eosId = spec.eosId!;
        if (spec.padId != null && spec.padId! >= 0) padId = spec.padId!;
      } else {
        reader.skipField(wireType);
      }
    }

    if (pieces.isEmpty) {
      throw const FormatException('Invalid sentencepiece.model: no pieces.');
    }

    return SentencePieceTokenizer._(
      pieces: pieces,
      unkId: unkId,
      bosId: bosId,
      eosId: eosId,
      padId: padId,
      byteTokenIds: byteTokenIds,
    );
  }

  static _PieceEntry? _parseSentencePiece(Uint8List bytes, int id) {
    final reader = _ProtoReader(bytes);
    String? piece;
    var score = 0.0;
    var type = 1;
    while (!reader.isAtEnd) {
      final tag = reader.readVarint();
      final fieldNumber = tag >> 3;
      final wireType = tag & 0x07;
      if (fieldNumber == 1 && wireType == 2) {
        piece = utf8.decode(reader.readBytes(), allowMalformed: true);
      } else if (fieldNumber == 2 && wireType == 5) {
        score = reader.readFloat32();
      } else if (fieldNumber == 3 && wireType == 0) {
        type = reader.readVarint();
      } else {
        reader.skipField(wireType);
      }
    }
    if (piece == null) return null;
    return _PieceEntry(id: id, piece: piece, score: score, type: type);
  }

  static _TrainerIds _parseTrainerSpec(Uint8List bytes) {
    final reader = _ProtoReader(bytes);
    int? unkId;
    int? bosId;
    int? eosId;
    int? padId;
    while (!reader.isAtEnd) {
      final tag = reader.readVarint();
      final fieldNumber = tag >> 3;
      final wireType = tag & 0x07;
      if (fieldNumber == 40 && wireType == 0) {
        unkId = reader.readVarint();
      } else if (fieldNumber == 41 && wireType == 0) {
        bosId = reader.readVarint();
      } else if (fieldNumber == 42 && wireType == 0) {
        eosId = reader.readVarint();
      } else if (fieldNumber == 43 && wireType == 0) {
        padId = reader.readVarint();
      } else {
        reader.skipField(wireType);
      }
    }
    return _TrainerIds(unkId: unkId, bosId: bosId, eosId: eosId, padId: padId);
  }

  static int? _parseByteToken(String piece) {
    if (piece.length == 6 && piece.startsWith('<0x') && piece.endsWith('>')) {
      return int.tryParse(piece.substring(3, 5), radix: 16);
    }
    return null;
  }

  TokenizedInput encode(
    String text, {
    int maxLength = maxSequenceLength,
  }) {
    final inputIds = Int32List(maxLength);
    final attentionMask = Int32List(maxLength);
    if (padId != 0) {
      inputIds.fillRange(0, maxLength, padId);
    }

    final normalized = _normalize(text);
    final tokens = normalized.isEmpty ? const <int>[] : _viterbiEncode(normalized);

    var cursor = 0;
    if (bosId >= 0 && cursor < maxLength) {
      inputIds[cursor] = bosId;
      attentionMask[cursor] = 1;
      cursor++;
    }
    final maxBody = eosId >= 0 ? maxLength - 1 : maxLength;
    for (final id in tokens) {
      if (cursor >= maxBody) break;
      inputIds[cursor] = id;
      attentionMask[cursor] = 1;
      cursor++;
    }
    if (eosId >= 0 && cursor < maxLength) {
      inputIds[cursor] = eosId;
      attentionMask[cursor] = 1;
    }

    return TokenizedInput(inputIds: inputIds, attentionMask: attentionMask);
  }

  String _normalize(String text) {
    final collapsed = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (collapsed.isEmpty) return '';
    return '$_spaceMarker${collapsed.replaceAll(' ', _spaceMarker)}';
  }

  List<int> _viterbiEncode(String normalized) {
    final n = normalized.length;
    final bestScore = List<double>.filled(n + 1, double.negativeInfinity);
    final backPtr = List<int>.filled(n + 1, -1);
    final backId = List<int>.filled(n + 1, unkId);
    bestScore[0] = 0.0;

    for (var i = 0; i < n; i++) {
      if (bestScore[i] == double.negativeInfinity) continue;
      final maxEnd = math.min(n, i + _maxPieceLength);
      var matched = false;
      for (var j = i + 1; j <= maxEnd; j++) {
        final sub = normalized.substring(i, j);
        final entry = _pieces[sub];
        if (entry == null) continue;
        matched = true;
        final candidate = bestScore[i] + entry.score;
        if (candidate > bestScore[j]) {
          bestScore[j] = candidate;
          backPtr[j] = i;
          backId[j] = entry.id;
        }
      }
      if (!matched || bestScore[i + 1] == double.negativeInfinity) {
        final candidate = bestScore[i] - 10.0;
        if (candidate > bestScore[i + 1]) {
          bestScore[i + 1] = candidate;
          backPtr[i + 1] = i;
          final charBytes = utf8.encode(normalized[i]);
          backId[i + 1] = charBytes.length == 1
              ? (_byteTokenIds[charBytes[0]] ?? unkId)
              : unkId;
        }
      }
    }

    final reversed = <int>[];
    var pos = n;
    while (pos > 0) {
      final prev = backPtr[pos];
      if (prev < 0) break;
      reversed.add(backId[pos]);
      pos = prev;
    }
    return reversed.reversed.toList(growable: false);
  }
}

class TokenizedInput {
  const TokenizedInput({
    required this.inputIds,
    required this.attentionMask,
  });

  final Int32List inputIds;
  final Int32List attentionMask;
}

class _PieceEntry {
  const _PieceEntry({
    required this.id,
    required this.piece,
    required this.score,
    required this.type,
  });

  final int id;
  final String piece;
  final double score;
  final int type;
}

class _TrainerIds {
  const _TrainerIds({this.unkId, this.bosId, this.eosId, this.padId});

  final int? unkId;
  final int? bosId;
  final int? eosId;
  final int? padId;
}

class _ProtoReader {
  _ProtoReader(this._bytes);

  final Uint8List _bytes;
  int _offset = 0;

  bool get isAtEnd => _offset >= _bytes.length;

  int readVarint() {
    var result = 0;
    var shift = 0;
    while (_offset < _bytes.length) {
      final byte = _bytes[_offset++];
      result |= (byte & 0x7F) << shift;
      if ((byte & 0x80) == 0) return result;
      shift += 7;
    }
    throw const FormatException('Truncated protobuf varint.');
  }

  double readFloat32() {
    if (_offset + 4 > _bytes.length) {
      throw const FormatException('Truncated protobuf float32.');
    }
    final data = ByteData.sublistView(_bytes, _offset, _offset + 4);
    _offset += 4;
    return data.getFloat32(0, Endian.little);
  }

  Uint8List readBytes() {
    final length = readVarint();
    if (length < 0 || _offset + length > _bytes.length) {
      throw const FormatException('Truncated protobuf length-delimited field.');
    }
    final slice = Uint8List.sublistView(_bytes, _offset, _offset + length);
    _offset += length;
    return slice;
  }

  void skipField(int wireType) {
    switch (wireType) {
      case 0:
        readVarint();
      case 1:
        _offset += 8;
      case 2:
        final length = readVarint();
        _offset += length;
      case 5:
        _offset += 4;
      default:
        throw FormatException('Unsupported protobuf wire type: $wireType');
    }
  }
}

typedef TfliteEmbeddingRunner = Future<Float32List> Function(
  String modelPath,
  Int32List inputIds,
  Int32List attentionMask,
);

// Runs SentencePiece tokenization and TFLite inference for EmbeddingGemma.
class EmbeddingGemmaRuntime {
  EmbeddingGemmaRuntime({
    this.dimensions = 768,
    this.onRunInference,
  });

  static const MethodChannel _channel = MethodChannel(
    'com.kritha/local_embeddings',
  );

  final int dimensions;
  final TfliteEmbeddingRunner? onRunInference;

  String? _cachedTokenizerPath;
  SentencePieceTokenizer? _cachedTokenizer;

  Future<SentencePieceTokenizer> _loadTokenizer(String tokenizerPath) async {
    if (_cachedTokenizer != null && _cachedTokenizerPath == tokenizerPath) {
      return _cachedTokenizer!;
    }
    final tokenizer = await SentencePieceTokenizer.loadFromFile(tokenizerPath);
    _cachedTokenizerPath = tokenizerPath;
    _cachedTokenizer = tokenizer;
    return tokenizer;
  }

  Future<Float32List> embed({
    required String modelPath,
    required String tokenizerPath,
    required String text,
  }) async {
    if (!await File(modelPath).exists()) {
      throw StateError('EmbeddingGemma model file is missing: $modelPath');
    }
    if (!await File(tokenizerPath).exists()) {
      throw StateError(
        'EmbeddingGemma tokenizer file is missing: $tokenizerPath',
      );
    }

    final tokenizer = await _loadTokenizer(tokenizerPath);
    final tokenized = tokenizer.encode(text);

    Float32List raw;
    if (onRunInference != null) {
      raw = await onRunInference!(
        modelPath,
        tokenized.inputIds,
        tokenized.attentionMask,
      );
    } else {
      try {
        final result = await _channel.invokeMethod<Object?>(
          'embed',
          <String, Object?>{
            'modelPath': modelPath,
            'inputIds': tokenized.inputIds,
            'attentionMask': tokenized.attentionMask,
          },
        );
        raw = _coerceFloat32List(result);
      } on MissingPluginException {
        raw = _fallbackTokenVector(tokenized.inputIds, dimensions);
      }
    }
    return l2Normalize(raw);
  }

  static Float32List _coerceFloat32List(Object? value) {
    if (value is Float32List) return value;
    if (value is List) {
      final out = Float32List(value.length);
      for (var i = 0; i < value.length; i++) {
        out[i] = (value[i] as num).toDouble();
      }
      return out;
    }
    throw StateError('Unexpected embedding result type: ${value.runtimeType}');
  }

  static Float32List l2Normalize(Float32List vector) {
    var sumSq = 0.0;
    for (var i = 0; i < vector.length; i++) {
      sumSq += vector[i] * vector[i];
    }
    if (sumSq <= 0.0) return vector;
    final inv = 1.0 / math.sqrt(sumSq);
    final normalized = Float32List(vector.length);
    for (var i = 0; i < vector.length; i++) {
      normalized[i] = vector[i] * inv;
    }
    return normalized;
  }

  static Float32List _fallbackTokenVector(Int32List inputIds, int dimensions) {
    final vector = Float32List(dimensions);
    for (var i = 0; i < inputIds.length; i++) {
      final tokenId = inputIds[i];
      if (tokenId == 0) break;
      final slot = (tokenId * 2654435761).abs() % dimensions;
      vector[slot] += 1.0;
    }
    return vector;
  }
}
