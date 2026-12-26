import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

import '../core/omr/mark_classifier.dart';
import '../core/omr/omr_engine.dart';
import '../core/omr/scan_result.dart';

/// The bundled mark classifier (FEATURES.md §4), trained by
/// tool/train_mark_model.py and run on the device with LiteRT (TFLite).
class TfliteMarkClassifier implements MarkClassifier {
  TfliteMarkClassifier(Uint8List model) : _interpreter = Interpreter.fromBuffer(model);

  static const asset = 'assets/models/mark_classifier.tflite';

  final Interpreter _interpreter;

  @override
  List<MarkProbabilities> classify(Float32List crops, int count) {
    if (count == 0) return const [];
    _interpreter
      ..resizeInputTensor(0, [count, MarkCrop.size, MarkCrop.size, 1])
      ..allocateTensors();
    _interpreter.getInputTensor(0).data = crops.buffer.asUint8List(crops.offsetInBytes, crops.lengthInBytes);
    _interpreter.invoke();
    // Copied, because the tensor's memory goes away with the interpreter.
    final out = Uint8List.fromList(_interpreter.getOutputTensor(0).data).buffer.asFloat32List();
    return [for (var i = 0; i < count; i++) MarkProbabilities(out[i * 3], out[i * 3 + 1], out[i * 3 + 2])];
  }

  void close() => _interpreter.close();
}

/// Reads a sheet off the UI thread, with the mark classifier.
Future<ScanResult> readSheet(ScanRequest request) async =>
    compute(_read, (request: request, model: await _loadModel()));

Future<Uint8List> _loadModel() async => (await rootBundle.load(TfliteMarkClassifier.asset)).buffer.asUint8List();

ScanResult _read(({ScanRequest request, Uint8List model}) job) {
  TfliteMarkClassifier? classifier;
  try {
    classifier = TfliteMarkClassifier(job.model);
  } catch (e) {
    // A phone that can't run the model still reads sheets by darkness alone.
    debugPrint('OMRCheck: mark classifier unavailable: $e');
  }
  try {
    return OmrEngine.processRequest(job.request, markClassifier: classifier);
  } finally {
    classifier?.close();
  }
}
