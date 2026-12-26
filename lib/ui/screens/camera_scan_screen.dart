import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/omr/homography.dart';
import '../../core/omr/live_detector.dart';
import '../../data/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// What the live camera screen returns.
class CameraScanResult {
  const CameraScanResult.photo(Uint8List this.bytes) : useSystemCamera = false;
  const CameraScanResult.fallback() : bytes = null, useSystemCamera = true;

  final Uint8List? bytes;

  /// The live camera couldn't start; use the phone's camera app instead.
  final bool useSystemCamera;
}

/// What to tell the teacher about the sheet just photographed in batch mode.
class CameraFeedback {
  const CameraFeedback(this.text, {required this.counter, this.problem = false}) : read = true;

  /// The photo couldn't be read; the camera tries the same sheet again.
  const CameraFeedback.unread(this.text, {required this.counter}) : read = false, problem = true;
  final String text;

  /// The running counter, e.g. "12 marked · 2 to check".
  final String counter;

  /// Worth a look: unread, or saved for checking.
  final bool problem;
  final bool read;
}

/// Live scan (FEATURES.md §3.2): finds the four corner squares in the camera
/// feed, outlines the sheet, and takes the photo by itself once the sheet has
/// been held steady. The shutter button still works at any time.
///
/// Without [onPhoto] the screen closes with the photo. With it (batch mode) the
/// camera stays open and waits for the next sheet.
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key, this.onPhoto, this.wholePage = false});

  final Future<CameraFeedback> Function(Uint8List bytes)? onPhoto;

  /// Look for the page itself: the sheet has no corner squares.
  final bool wholePage;

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _failed = false;
  List<Vec2>? _quad;
  final _tracker = SteadyTracker();
  final _gate = SheetChangeGate();
  bool _detecting = false;
  bool _capturing = false;
  bool _starting = false;
  CameraFeedback? _feedback;
  DateTime _lastDetect = DateTime.fromMillisecondsSinceEpoch(0);

  /// No automatic photo before this time.
  DateTime _notBefore = DateTime.fromMillisecondsSinceEpoch(0);

  /// Pause between detections, to keep older phones responsive.
  late final Duration _detectEvery;
  late final ResolutionPreset _resolution;

  bool get _batch => widget.onPhoto != null;

  @override
  void initState() {
    super.initState();
    final lowEnd = context.read<AppSettings>().lowEndMode;
    _detectEvery = Duration(milliseconds: lowEnd ? 450 : 200);
    _resolution = lowEnd ? ResolutionPreset.high : ResolutionPreset.veryHigh;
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
    if (state == AppLifecycleState.inactive && c != null) {
      setState(() {
        _controller = null;
        _quad = null;
        _tracker.reset();
      });
      c.dispose();
    } else if (state == AppLifecycleState.resumed && c == null && !_failed) {
      _start();
    }
  }

  Future<void> _start() async {
    // The permission dialog itself pauses and resumes the app.
    if (_starting) return;
    _starting = true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera found.');
      final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final c = CameraController(
        back,
        _resolution,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
      await c.startImageStream(_onFrame);
    } catch (e) {
      debugPrint('OMRCheck: live camera failed: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      _starting = false;
    }
  }

  void _onFrame(CameraImage image) {
    if (_detecting || _capturing) return;
    final now = DateTime.now();
    if (now.difference(_lastDetect) < _detectEvery) return;
    _lastDetect = now;
    // The Y plane (Android) is already grayscale. BGRA (iOS) isn't, so skip
    // live detection there and rely on the shutter button.
    if (image.format.group != ImageFormatGroup.yuv420) return;
    _detecting = true;
    final p = image.planes.first;
    final frame = LiveFrame(Uint8List.fromList(p.bytes), image.width, image.height, p.bytesPerRow);
    compute(
      widget.wholePage ? detectPageInFrame : detectSheetInFrame,
      frame,
    ).then(_onDetected).whenComplete(() => _detecting = false);
  }

  void _onDetected(List<Vec2>? quad) {
    if (!mounted || _capturing) return;
    final ready = _gate.allows(quad) && !DateTime.now().isBefore(_notBefore);
    if (!ready) _tracker.reset();
    final steady = ready && _tracker.add(quad);
    setState(() => _quad = quad);
    if (steady) _capture();
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
      final file = await c.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (!_batch) {
        Navigator.of(context).pop(CameraScanResult.photo(bytes));
        return;
      }
      final feedback = await widget.onPhoto!(bytes);
      // Felt without looking up from the pile of paper.
      feedback.problem ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
      if (!feedback.read) {
        // Time to read the message and move the phone before the next try.
        _notBefore = DateTime.now().add(const Duration(seconds: 2));
      } else {
        _gate.sheetCaptured(_quad);
      }
      if (mounted) setState(() => _feedback = feedback);
    } catch (e) {
      debugPrint('OMRCheck: photo failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _capturing = false;
      _tracker.reset();
    });
    try {
      if (_controller == c && !c.value.isStreamingImages) await c.startImageStream(_onFrame);
    } catch (e) {
      debugPrint('OMRCheck: could not resume the camera feed: $e');
    }
  }

  String _status(BuildContext context) {
    final l = context.l;
    if (_capturing) return _batch ? l.readingSheet : l.takingPhoto;
    if (_gate.waiting) return l.nextSheet;
    if (_quad == null) return widget.wholePage ? l.fitPage : l.fitCorners;
    return l.holdSteady;
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    const fg = AppColors.cameraForeground;
    final t = context.text;
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: AppColors.cameraBackground,
        appBar: AppBar(
          backgroundColor: AppColors.cameraBackground,
          foregroundColor: fg,
          title: Text(context.l.markSheets),
          actions: [
            if (_batch)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l.done)),
              ),
          ],
        ),
        body: _failed
            ? Padding(
                padding: const EdgeInsets.all(AppTheme.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l.cameraFailed, style: t.bodyLarge?.copyWith(color: fg)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(const CameraScanResult.fallback()),
                      child: Text(context.l.usePhoneCamera),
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
                                color: _gate.waiting ? AppColors.dark.graphite : AppColors.dark.correct,
                                progress: _tracker.progress.clamp(0, 1).toDouble(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 12, AppTheme.gutter, 16),
                      child: Column(
                        children: [
                          if (_feedback != null) ...[
                            Text(
                              _feedback!.counter,
                              textAlign: TextAlign.center,
                              style: t.titleMedium?.copyWith(color: fg),
                            ),
                            Text(
                              _feedback!.text,
                              textAlign: TextAlign.center,
                              style: t.bodyMedium?.copyWith(
                                color: _feedback!.problem ? AppColors.dark.ochre : AppColors.dark.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _status(context),
                              textAlign: TextAlign.center,
                              style: t.bodyLarge?.copyWith(color: fg),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _Shutter(enabled: !_capturing, onTap: _capture),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled, required this.onTap});
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: context.l.takePhotoNow,
    child: GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.cameraForeground, width: 3),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cameraForeground.withValues(alpha: enabled ? 1 : 0.4),
          ),
        ),
      ),
    ),
  );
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
    canvas.drawPath(
      Path()..addPolygon(pts, true),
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
