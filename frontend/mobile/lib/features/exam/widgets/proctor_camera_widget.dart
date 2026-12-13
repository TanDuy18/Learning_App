import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class ProctorCameraWidget extends StatefulWidget {
  final void Function(int seconds) onViolation; 
  
  const ProctorCameraWidget({super.key, required this.onViolation});

  @override
  State<ProctorCameraWidget> createState() => _ProctorCameraWidgetState();
}

class _ProctorCameraWidgetState extends State<ProctorCameraWidget> {
  CameraController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      // Ưu tiên bật camera trước (selfie)
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        frontCamera, 
        ResolutionPreset.low, // Để low cho nhẹ máy, không lag app
        enableAudio: false,   // Chỉ cần hình, không cần tiếng
      );
      
      await _controller!.initialize();
      
      if (mounted) {
        setState(() => _isInitialized = true);
      }

      // TODO: TẠI ĐÂY BẠN CÓ THỂ GẮN AI (Ví dụ: Google ML Kit)
      // Đoạn code dưới đây giả lập việc AI phát hiện vi phạm sau 10 giây:
      /*
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted) {
          widget.onViolation(5); // Gọi callback báo vi phạm 5 giây
        }
      });
      */

    } catch (e) {
      debugPrint("Lỗi khởi tạo camera: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose(); // Tắt camera khi thoát màn hình để đỡ tốn pin
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Nếu camera chưa bật xong -> Hiện vòng xoay loading
    if (!_isInitialized || _controller == null) {
      return Container(
        width: 90,
        height: 110,
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: SizedBox(
            width: 20, height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
        ),
      );
    }

    // 2. Nếu camera đã bật -> Hiện khung hình camera
    return Container(
      width: 90,
      height: 110,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green, width: 2), // Viền xanh lá báo hiệu đang ghi hình
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CameraPreview(_controller!),
      ),
    );
  }
}
