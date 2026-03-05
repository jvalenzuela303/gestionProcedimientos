import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/photo_entity.dart';
import '../bloc/photo_bloc.dart';

/// Full photo capture flow:
///
/// Step 1: Zone selector — user picks FRONT / SIDE / BACK with weight input.
/// Step 2: Camera preview — live viewfinder with capture button.
/// Step 3: Preview — shows captured image with Confirm / Retake options.
///
/// Security: photos are never saved to gallery. The encrypted file lives
/// exclusively in the app's private documents directory.
class PhotoCaptureScreen extends StatefulWidget {
  final String patientId;
  final double? currentWeightKg;

  const PhotoCaptureScreen({
    super.key,
    required this.patientId,
    this.currentWeightKg,
  });

  @override
  State<PhotoCaptureScreen> createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = [];
  PhotoType _selectedType = PhotoType.front;
  LifecycleStage _selectedStage = LifecycleStage.oneMonth;
  final TextEditingController _weightController = TextEditingController();
  bool _cameraInitialized = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.currentWeightKg != null) {
      _weightController.text = widget.currentWeightKg!.toStringAsFixed(1);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      _availableCameras = await availableCameras();
      if (_availableCameras.isEmpty) return;

      // Use back camera for body photos.
      final backCamera = _availableCameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _availableCameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() => _cameraInitialized = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al iniciar cámara: $e')),
        );
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_cameraController == null || !_cameraInitialized || _isCapturing) return;

    setState(() => _isCapturing = true);

    try {
      final XFile xFile = await _cameraController!.takePicture();
      final double? weight = double.tryParse(_weightController.text);

      if (mounted) {
        context.read<PhotoBloc>().add(PhotoCapturedFromCamera(
              xFile: xFile,
              patientId: widget.patientId,
              type: _selectedType,
              lifecycleStage: _selectedStage,
              weightKgAtTime: weight,
            ));
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PhotoBloc, PhotoState>(
      listener: (context, state) {
        if (state is PhotoSavedLocally) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto guardada correctamente'),
              backgroundColor: Color(0xFF22C55E),
            ),
          );
          Navigator.of(context).pop(true);
        } else if (state is PhotoError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is PhotoPreviewReady) {
          return _buildPreviewStep(context, state.capturedPhoto);
        }
        if (state is PhotoCameraActive && _cameraInitialized) {
          return _buildCameraStep(context, state);
        }
        if (state is PhotoLoading) {
          return _buildLoadingScreen(state.message);
        }
        return _buildZoneSelectionStep(context);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1: Zone selection
  // ---------------------------------------------------------------------------

  Widget _buildZoneSelectionStep(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Nueva foto de progreso',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selecciona el ángulo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Toma fotos desde los 3 ángulos para un seguimiento completo.',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 14,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: PhotoType.values.map((type) {
                  final isSelected = _selectedType == type;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedType = type),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF6366F1)
                                : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF818CF8)
                                  : const Color(0xFF334155),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                _iconForType(type),
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                type.label,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              const Text(
                'Etapa del tratamiento',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<LifecycleStage>(
                    value: _selectedStage,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1E293B),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Inter',
                    ),
                    items: LifecycleStage.values.map((stage) {
                      return DropdownMenuItem(
                        value: stage,
                        child: Text(stage.label),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedStage = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Peso actual (opcional)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Ej. 95.5',
                  hintStyle: const TextStyle(color: Color(0xFF475569)),
                  suffixText: 'kg',
                  suffixStyle: const TextStyle(
                    color: Color(0xFF6366F1),
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF1E293B),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF334155)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF334155)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF6366F1),
                      width: 2,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    context.read<PhotoBloc>().add(CapturePhotoRequested(
                          patientId: widget.patientId,
                          type: _selectedType,
                          lifecycleStage: _selectedStage,
                          weightKgAtTime:
                              double.tryParse(_weightController.text),
                        ));
                    await _initCamera();
                  },
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text(
                    'Abrir cámara',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Las fotos se guardan de forma segura y encriptada.',
                  style: TextStyle(
                    color: const Color(0xFF64748B),
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2: Camera preview
  // ---------------------------------------------------------------------------

  Widget _buildCameraStep(BuildContext context, PhotoCameraActive state) {
    final controller = _cameraController!;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview.
          CameraPreview(controller),

          // Guide overlay.
          _buildBodyGuideOverlay(state.selectedType),

          // Top bar.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        state.selectedType.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),

          // Bottom capture button.
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Column(
              children: [
                const Text(
                  'Mantente derecho/a y a 1.5 metros de distancia',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _isCapturing ? null : _capturePhoto,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: _isCapturing ? 68 : 72,
                    height: _isCapturing ? 68 : 72,
                    decoration: BoxDecoration(
                      color: _isCapturing
                          ? const Color(0xFF818CF8)
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF6366F1),
                        width: 4,
                      ),
                    ),
                    child: _isCapturing
                        ? const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            color: Color(0xFF6366F1),
                            size: 32,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyGuideOverlay(PhotoType type) {
    return Center(
      child: Container(
        width: 180,
        height: 360,
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFF6366F1).withValues(alpha: 0.7),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(90),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 3: Preview
  // ---------------------------------------------------------------------------

  Widget _buildPreviewStep(BuildContext context, PhotoEntity entity) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(entity.filePath),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white54, size: 64),
            ),
          ),
          // Dark gradient at bottom.
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
            ),
          ),
          // Action buttons.
          Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Row(
                  children: [
                    if (entity.weightKgAtTime != null) ...[
                      const Icon(Icons.monitor_weight_outlined,
                          color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${entity.weightKgAtTime!.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    const Icon(Icons.label_outline,
                        color: Colors.white70, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      entity.lifecycleStage.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          context
                              .read<PhotoBloc>()
                              .add(PhotoDiscarded(entity: entity));
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Repetir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context
                              .read<PhotoBloc>()
                              .add(PhotoConfirmed(entity: entity));
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          'Confirmar',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22C55E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen(String message) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF6366F1)),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Inter',
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(PhotoType type) {
    switch (type) {
      case PhotoType.front:
        return Icons.person_outline_rounded;
      case PhotoType.side:
        return Icons.accessibility_new_rounded;
      case PhotoType.back:
        return Icons.swap_horiz_rounded;
    }
  }
}
