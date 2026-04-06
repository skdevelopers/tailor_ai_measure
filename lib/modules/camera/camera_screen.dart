import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../measurement/services/measurement_service.dart';
import '../measurement/services/pose_service.dart';
import '../tilt/services/tilt_service.dart';
import 'widgets/pose_painter.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;

  final TiltService tiltService = TiltService();
  final PoseService poseService = PoseService();

  bool isTiltAligned = false;
  bool isProcessing = false;
  bool isFullBodyVisible = false;
  bool isSafeDistance = false;

  String bodyMessage = 'Waiting for capture';
  String distanceMessage = 'Waiting for capture';
  String measurementSummary = '';

  Pose? detectedPose;

  final double userHeightCm = 173.0;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _initTilt();
  }

  Future<void> _initCamera() async {
    try {
      final List<CameraDescription> cameras = await availableCameras();

      final CameraDescription backCamera = cameras.firstWhere(
            (CameraDescription cam) =>
        cam.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      if (!mounted) return;
      setState(() {});
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  void _initTilt() {
    tiltService.onTiltChanged = (bool aligned) {
      if (!mounted) return;

      setState(() {
        isTiltAligned = aligned;
      });
    };

    tiltService.start();
  }

  @override
  void dispose() {
    _controller?.dispose();
    tiltService.stop();
    poseService.dispose();
    super.dispose();
  }

  bool _validateFullBody(Pose pose) {
    final Map<PoseLandmarkType, PoseLandmark> landmarks = pose.landmarks;

    final PoseLandmark? nose = landmarks[PoseLandmarkType.nose];
    final PoseLandmark? leftAnkle = landmarks[PoseLandmarkType.leftAnkle];
    final PoseLandmark? rightAnkle = landmarks[PoseLandmarkType.rightAnkle];
    final PoseLandmark? leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final PoseLandmark? rightShoulder =
    landmarks[PoseLandmarkType.rightShoulder];
    final PoseLandmark? leftHip = landmarks[PoseLandmarkType.leftHip];
    final PoseLandmark? rightHip = landmarks[PoseLandmarkType.rightHip];

    return nose != null &&
        leftAnkle != null &&
        rightAnkle != null &&
        leftShoulder != null &&
        rightShoulder != null &&
        leftHip != null &&
        rightHip != null;
  }

  bool _validateSafeDistance(Pose pose) {
    final Map<PoseLandmarkType, PoseLandmark> landmarks = pose.landmarks;

    final PoseLandmark? nose = landmarks[PoseLandmarkType.nose];
    final PoseLandmark? leftAnkle = landmarks[PoseLandmarkType.leftAnkle];
    final PoseLandmark? rightAnkle = landmarks[PoseLandmarkType.rightAnkle];

    if (nose == null || leftAnkle == null || rightAnkle == null) {
      distanceMessage = 'Cannot estimate distance';
      return false;
    }

    final double bottomY = (leftAnkle.y + rightAnkle.y) / 2.0;
    final double topY = nose.y;
    final double bodyPixelHeight = (bottomY - topY).abs();

    final double previewHeight = MediaQuery.of(context).size.height;
    if (previewHeight <= 0) {
      distanceMessage = 'Cannot estimate distance';
      return false;
    }

    final double ratio = bodyPixelHeight / previewHeight;

    if (ratio < 0.45) {
      distanceMessage = 'Move closer';
      return false;
    }

    if (ratio > 0.80) {
      distanceMessage = 'Move back';
      return false;
    }

    distanceMessage = 'Safe distance';
    return true;
  }

  Future<void> _capture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      debugPrint('Camera not ready');
      return;
    }

    if (isProcessing) return;

    setState(() {
      isProcessing = true;
      measurementSummary = '';
    });

    try {
      final XFile image = await _controller!.takePicture();
      final File file = File(image.path);

      final Pose? pose = await poseService.detectPose(file);

      if (pose == null) {
        if (!mounted) return;
        setState(() {
          detectedPose = null;
          isFullBodyVisible = false;
          isSafeDistance = false;
          bodyMessage = 'No human pose detected';
          distanceMessage = 'Cannot estimate distance';
          isProcessing = false;
        });
        return;
      }

      final bool fullBodyOk = _validateFullBody(pose);
      final bool safeDistanceOk = _validateSafeDistance(pose);

      final String newBodyMessage =
      fullBodyOk ? 'Full body detected' : 'Keep full body in frame';

      if (!fullBodyOk) {
        if (!mounted) return;
        setState(() {
          detectedPose = pose;
          isFullBodyVisible = false;
          isSafeDistance = safeDistanceOk;
          bodyMessage = newBodyMessage;
          isProcessing = false;
        });
        return;
      }

      final MeasurementService measurementService = MeasurementService(
        userHeightCm: userHeightCm,
      );

      final result = measurementService.calculate(pose);

      final String summary = '''
Height: ${result.heightCm.toStringAsFixed(1)} cm
Shoulder: ${result.shoulderCm.toStringAsFixed(2)} cm
Arm Length: ${result.armLengthCm.toStringAsFixed(2)} cm
Scale: ${result.scale.toStringAsFixed(4)} cm/px
Pixel Height: ${result.bodyPixelHeight.toStringAsFixed(2)}
''';

      if (!mounted) return;
      setState(() {
        detectedPose = pose;
        isFullBodyVisible = fullBodyOk;
        isSafeDistance = safeDistanceOk;
        bodyMessage = newBodyMessage;
        measurementSummary = summary;
        isProcessing = false;
      });
    } catch (e) {
      debugPrint('Capture error: $e');

      if (!mounted) return;
      setState(() {
        isProcessing = false;
      });
    }
  }

  Widget _buildStatusChip({
    required String label,
    required bool ok,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: ok
            ? Colors.green.withOpacity(0.85)
            : Colors.red.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.72),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _buildStatusChip(
                  label: isTiltAligned ? 'Phone straight' : 'Tilt phone',
                  ok: isTiltAligned,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatusChip(
                  label:
                  isFullBodyVisible ? 'Full body visible' : 'Body not complete',
                  ok: isFullBodyVisible,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildStatusChip(
            label: isSafeDistance ? 'Safe distance' : distanceMessage,
            ok: isSafeDistance,
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              measurementSummary.isEmpty
                  ? 'Instructions:\n1) Hold phone straight\n2) Keep full body from head to foot\n3) Stand about 2 to 3 meters away\n4) Capture when indicators look correct'
                  : measurementSummary,
              style: const TextStyle(
                color: Colors.white,
                height: 1.4,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isProcessing ? null : _capture,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                isProcessing ? 'Processing...' : 'Capture',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('TailorAI Capture'),
        centerTitle: true,
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CameraPreview(_controller!),
          ),
          if (detectedPose != null)
            Positioned.fill(
              child: CustomPaint(
                painter: PosePainter(detectedPose!),
              ),
            ),
          Positioned(
            top: 90,
            left: 24,
            right: 24,
            child: Container(
              height: 2,
              color: Colors.orangeAccent,
            ),
          ),
          Positioned(
            bottom: 240,
            left: 24,
            right: 24,
            child: Container(
              height: 2,
              color: Colors.greenAccent,
            ),
          ),
          Positioned(
            top: 110,
            bottom: 260,
            left: 24,
            child: Container(
              width: 2,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          Positioned(
            top: 110,
            bottom: 260,
            right: 24,
            child: Container(
              width: 2,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildStatusChip(
                  label: isTiltAligned ? 'Phone straight' : 'Tilt phone',
                  ok: isTiltAligned,
                ),
                const SizedBox(height: 8),
                _buildStatusChip(
                  label: bodyMessage,
                  ok: isFullBodyVisible,
                ),
              ],
            ),
          ),
          if (isProcessing)
            const Center(
              child: CircularProgressIndicator(),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomPanel(),
          ),
        ],
      ),
    );
  }
}