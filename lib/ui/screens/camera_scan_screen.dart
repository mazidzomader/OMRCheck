import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/omr/homography.dart';
import '../../core/omr/live_detector.dart';
import '../theme/app_theme.dart';

/// What the live camera screen returns.
class CameraScanResult {
  const CameraScanResult.photo(Uint8List this.bytes) : useSystemCamera = false;
  const CameraScanResult.fallback() : bytes = null, useSystemCamera = true;

  final Uint8List? bytes;

  /// The live camera couldn't start; use the phone's camera app instead.
  final bool useSystemCamera;
}

/// Live scan (FEATURES.md §3.2): finds the four corner squares in the camera
/// feed, outlines the sheet, and takes the photo by itself once the sheet has
/// been held steady. The shutter button still works at any time.
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error;
  List<Vec2>? _quad;
  final _tracker = SteadyTracker();
  bool _detecting = false;
  bool _capturing = false;
  DateTime _lastDetect = DateTime.fromMillisecondsSinceEpoch(0);

  /// Pause between detections, to keep older phones responsive.
  static const _detectEvery = Duration(milliseconds: 200);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller = null;
      c.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _start();
    }
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera found.');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final c = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
      await c.startImageStream(_onFrame);
    } catch (e) {
      if (mounted) setState(() => _error = 'The camera could not be started.');
    }
  }

  void _onFrame(CameraImage image) {
    if (_detecting || _capturing) return;
    final now = DateTime.now();
    if (now.difference(_lastDetect) < _detectEvery) return;
    _lastDetect = now;
    _detecting = true;
    final p = image.planes.first;
    // The Y plane (Android) is already grayscale. BGRA (iOS) isn't, so skip
    // live detection there and rely on the shutter button.
    if (image.format.group != ImageFormatGroup.yuv420) {
      _detecting = false;
      return;
    }
    final frame = LiveFrame(Uint8List.fromList(p.bytes), image.width, image.height, p.bytesPerRow);
    compute(_detect, frame).then((quad) {
      _detecting = false;
      if (!mounted || _capturing) return;
      final steady = _tracker.add(quad);
      setState(() => _quad = quad);
      if (steady) _capture();
    });
  }

  static List<Vec2>? _detect(LiveFrame f) => detectSheetInFrame(f);

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
      final file = await c.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) Navigator.of(context).pop(CameraScanResult.photo(bytes));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _tracker.reset();
      });
      try {
        await c.startImageStream(_onFrame);
      } catch (_) {}
    }
  }

  String get _status {
    if (_capturing) return 'Taking photo…';
    if (_quad == null) return 'Fit all four black corner squares in the frame.';
    return 'Hold steady.';
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final t = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Mark sheet'),
      ),
      body: _error != null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_error!, style: t.textTheme.titleMedium?.copyWith(color: Colors.white)),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(const CameraScanResult.fallback()),
                    child: const Text('Use the phone camera app'),
                  ),
                ],
              ),
            )
          : c == null || !c.value.isInitialized
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1 / c.value.aspectRatio,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CameraPreview(c),
                          CustomPaint(
                            painter: _QuadPainter(
                              quad: _quad,
                              sensorOrientation: c.description.sensorOrientation,
                              color: _quad == null ? Colors.white54 : context.status.correct,
                              progress: _tracker.progress.clamp(0, 1).toDouble(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  color: Colors.black,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        Text(
                          _status,
                          textAlign: TextAlign.center,
                          style: t.textTheme.bodyLarge?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          button: true,
                          label: 'Take photo now',
                          child: GestureDetector(
                            onTap: _capturing ? null : _capture,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                              padding: const EdgeInsets.all(5),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _capturing ? Colors.white38 : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Outlines the detected sheet. Frames arrive in the sensor's orientation, so
/// points are rotated to match the upright preview.
class _QuadPainter extends CustomPainter {
  _QuadPainter({required this.quad, required this.sensorOrientation, required this.color, required this.progress});

  final List<Vec2>? quad;
  final int sensorOrientation;
  final Color color;
  final double progress;

  Offset _toPreview(Vec2 p, Size size) {
    final (u, v) = switch (sensorOrientation) {
      90 => (1 - p.y, p.x),
      180 => (1 - p.x, 1 - p.y),
      270 => (p.y, 1 - p.x),
      _ => (p.x, p.y),
    };
    return Offset(u * size.width, v * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final q = quad;
    if (q == null) return;
    final pts = [for (final p in q) _toPreview(p, size)];
    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 2 * progress,
    );
    for (final p in pts) {
      canvas.drawCircle(p, 6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) => true;
}
