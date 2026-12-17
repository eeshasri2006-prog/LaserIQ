import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'camera_cleanup_stub.dart'
    if (dart.library.js_interop) 'camera_cleanup_web.dart';
import 'patient_search_widget.dart';
import 'patient_storage.dart';
import 'responsive_shell.dart';

// Provided at build/run time via: --dart-define=GEMINI_API_KEY=your_key
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

class ImageCaptureScreen extends StatefulWidget {
  const ImageCaptureScreen({super.key});

  @override
  State<ImageCaptureScreen> createState() => _ImageCaptureScreenState();
}

class _ImageCaptureScreenState extends State<ImageCaptureScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? selectedPatient;
  Uint8List? capturedImageBytes;
  String capturedMimeType = 'image/jpeg';
  bool isAnalysing = false;
  String? analysisResult;
  bool savedToFirestore = false;
  String? saveWarning;
  bool imageNotClear = false;

  CameraController? cameraController;
  List<CameraDescription> cameras = [];
  int selectedCameraIndex = 0;
  bool flashOn = false;
  bool showCamera = false;
  bool _resumeCameraOnLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (showCamera && cameraController != null) {
        _resumeCameraOnLifecycle = true;
        final controller = cameraController;
        setState(() {
          cameraController = null;
          flashOn = false;
        });
        _turnOffFlashAndDispose(controller);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_resumeCameraOnLifecycle &&
          showCamera &&
          capturedImageBytes == null) {
        _resumeCameraOnLifecycle = false;
        _initCamera(selectedCameraIndex);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = cameraController;
    cameraController = null;
    _turnOffFlashAndDispose(controller);
    super.dispose();
  }

  Future<void> _turnOffFlashAndDispose(CameraController? controller) async {
    if (controller == null) {
      stopAllWebMediaTracks();
      return;
    }
    try {
      if (flashOn && controller.value.isInitialized) {
        await controller.setFlashMode(FlashMode.off);
      }
    } catch (_) {}
    try {
      await controller.dispose();
    } catch (_) {}
    stopAllWebMediaTracks();
  }

  Future<void> _closeCamera() async {
    final controller = cameraController;
    _resumeCameraOnLifecycle = false;
    setState(() {
      cameraController = null;
      showCamera = false;
      flashOn = false;
    });
    await _turnOffFlashAndDispose(controller);
  }

  Future<void> _initCamera(int index) async {
    try {
      final existing = cameraController;
      if (existing != null) {
        if (mounted) {
          setState(() {
            cameraController = null;
            flashOn = false;
          });
        } else {
          cameraController = null;
        }
        await _turnOffFlashAndDispose(existing);
      }

      if (cameras.isEmpty) {
        cameras = await availableCameras();
      }
      if (cameras.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No camera detected. Please use Gallery to upload an image.',
            ),
          ),
        );
        return;
      }

      final safeIndex = index.clamp(0, cameras.length - 1);
      final controller = CameraController(
        cameras[safeIndex],
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await _turnOffFlashAndDispose(controller);
        return;
      }

      setState(() {
        cameraController = controller;
        selectedCameraIndex = safeIndex;
        flashOn = false;
        showCamera = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Camera unavailable ($e). Please use Gallery to upload an image.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleCamera() async {
    if (cameras.length < 2) return;
    final previous = cameraController;
    setState(() {
      cameraController = null;
      flashOn = false;
    });
    await _turnOffFlashAndDispose(previous);
    selectedCameraIndex = selectedCameraIndex == 0 ? 1 : 0;
    await _initCamera(selectedCameraIndex);
  }

  Future<void> _toggleFlash() async {
    final controller = cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    final nextFlash = !flashOn;
    try {
      await controller.setFlashMode(
        nextFlash ? FlashMode.torch : FlashMode.off,
      );
      if (!mounted) return;
      setState(() {
        flashOn = nextFlash;
      });
    } catch (_) {}
  }

  Future<void> _capturePhoto() async {
    final controller = cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    final photo = await controller.takePicture();
    final bytes = await photo.readAsBytes();

    try {
      if (flashOn && controller.value.isInitialized) {
        await controller.setFlashMode(FlashMode.off);
      }
    } catch (_) {}
    await controller.dispose();
    stopAllWebMediaTracks();

    if (!mounted) return;
    setState(() {
      cameraController = null;
      flashOn = false;
      showCamera = false;
      _resumeCameraOnLifecycle = false;
      capturedImageBytes = bytes;
      capturedMimeType = _detectMimeType(bytes, name: photo.name);
      analysisResult = null;
      savedToFirestore = false;
      saveWarning = null;
      imageNotClear = false;
    });
    await _analyseImage();
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        capturedImageBytes = bytes;
        capturedMimeType = _detectMimeType(
          bytes,
          declaredMimeType: picked.mimeType,
          name: picked.name,
        );
        analysisResult = null;
        savedToFirestore = false;
        saveWarning = null;
        imageNotClear = false;
      });
      await _analyseImage();
    }
  }

  String _detectMimeType(
    Uint8List bytes, {
    String? declaredMimeType,
    String? name,
  }) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (declaredMimeType == 'image/png' || declaredMimeType == 'image/jpeg') {
      return declaredMimeType!;
    }
    final lowerName = (name ?? '').toLowerCase();
    if (lowerName.endsWith('.png')) {
      return 'image/png';
    }
    return 'image/jpeg';
  }

  Future<void> _analyseImage() async {
    if (capturedImageBytes == null ||
        selectedPatient == null ||
        selectedPatient!.isEmpty) {
      return;
    }

    final patientKey =
        (selectedPatient!['id'] ?? selectedPatient!['name']).toString();

    setState(() {
      isAnalysing = true;
      imageNotClear = false;
      analysisResult = null;
      savedToFirestore = false;
      saveWarning = null;
    });

    if (geminiApiKey.isEmpty) {
      setState(() {
        analysisResult =
            'Gemini API key missing. Run the app with --dart-define=GEMINI_API_KEY=...';
        isAnalysing = false;
      });
      return;
    }

    String? reportText;
    try {
      final base64Image = base64Encode(capturedImageBytes!);

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent',
        ),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': geminiApiKey,
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': '''You are a dental AI assistant specializing in periodontal analysis.
Analyse this dental/oral image carefully.

First check: Is this a clear dental/oral image? If the image is blurry, too dark, not a dental image, or unclear, respond with exactly: "IMAGE_NOT_CLEAR"

If the image is clear and shows dental/oral structures, provide a periodontal analysis in this exact format:

PERIODONTAL ANALYSIS REPORT

Image Quality: [Good/Fair]
Gum Condition: [Healthy/Mild Inflammation/Moderate Inflammation/Severe Inflammation]
Pocket Depth Estimate: [Shallow <3mm / Moderate 3-5mm / Deep >5mm]
Bone Loss Signs: [None/Mild/Moderate/Severe]
Plaque/Calculus: [None/Mild/Moderate/Heavy]
Gingival Bleeding Signs: [Yes/No]
Risk Level: [Low/Medium/High]
Recommended Action: [brief recommendation]
AI Confidence: [percentage]%

Note: This is an AI-assisted analysis and should be confirmed by a qualified dental professional.'''
                },
                {
                  'inline_data': {
                    'mime_type': capturedMimeType,
                    'data': base64Image,
                  },
                },
              ],
            },
          ],
        }),
      );

      if (response.statusCode != 200) {
        String errorMessage = response.body;
        try {
          final decodedError = jsonDecode(response.body);
          if (decodedError is Map<String, dynamic> &&
              decodedError['error'] is Map<String, dynamic>) {
            errorMessage =
                decodedError['error']['message']?.toString() ?? response.body;
          }
        } catch (_) {}

        final message =
            'Gemini API error (${response.statusCode}): $errorMessage';
        debugPrint(message);
        if (!mounted) return;
        setState(() {
          analysisResult = message;
          isAnalysing = false;
        });
        return;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        if (!mounted) return;
        setState(() {
          analysisResult = 'Unexpected response format from Gemini API.';
          isAnalysing = false;
        });
        return;
      }

      final promptFeedback = decoded['promptFeedback'];
      final blockReason = promptFeedback is Map<String, dynamic>
          ? promptFeedback['blockReason']?.toString()
          : null;
      final candidates = decoded['candidates'];

      if (candidates is! List || candidates.isEmpty) {
        final reason = blockReason ?? 'No candidates returned by Gemini API.';
        debugPrint('Gemini API blocked/empty response: $reason');
        if (!mounted) return;
        setState(() {
          analysisResult = 'Analysis blocked or empty: $reason';
          isAnalysing = false;
        });
        return;
      }

      final firstCandidate = candidates.first;
      final finishReason = firstCandidate is Map<String, dynamic>
          ? firstCandidate['finishReason']?.toString()
          : null;
      final content = firstCandidate is Map<String, dynamic>
          ? firstCandidate['content']
          : null;
      final parts = content is Map<String, dynamic> ? content['parts'] : null;

      final textBuffer = StringBuffer();
      if (parts is List) {
        for (final part in parts) {
          if (part is Map<String, dynamic> && part['text'] != null) {
            textBuffer.write(part['text'].toString());
          }
        }
      }
      final text = textBuffer.toString().trim();

      if (text.isEmpty) {
        final reason = finishReason ?? blockReason ?? 'Empty response text';
        debugPrint('Gemini API returned empty content: $reason');
        if (!mounted) return;
        setState(() {
          analysisResult = 'Analysis returned no text ($reason).';
          isAnalysing = false;
        });
        return;
      }

      if (text == 'IMAGE_NOT_CLEAR') {
        if (!mounted) return;
        setState(() {
          imageNotClear = true;
          isAnalysing = false;
        });
        return;
      }

      reportText = text;
      if (!mounted) return;
      setState(() {
        analysisResult = reportText;
        isAnalysing = false;
      });
    } catch (e) {
      debugPrint('Gemini analysis request failed: $e');
      if (!mounted) return;
      setState(() {
        analysisResult = 'Gemini request error: $e';
        isAnalysing = false;
      });
      return;
    }

    // Compress optional thumbnail (< 700 KB) and save report to Firestore
    // without blocking or hiding the Gemini analysis already shown above.
    String? thumbnailBase64;
    try {
      final decodedImg = img.decodeImage(capturedImageBytes!);
      if (decodedImg != null) {
        final resized = decodedImg.width > 800
            ? img.copyResize(decodedImg, width: 800)
            : decodedImg;
        final jpegBytes = Uint8List.fromList(
          img.encodeJpg(resized, quality: 70),
        );
        if (jpegBytes.lengthInBytes < 700 * 1024) {
          thumbnailBase64 = base64Encode(jpegBytes);
        }
      }
    } catch (e) {
      debugPrint('Thumbnail compression skipped: $e');
    }

    try {
      await PatientStorage.addAnalysis(
        patientKey,
        {
          'type': 'image_analysis',
          'report': reportText,
          'date': _formattedDate(),
          'imageBase64': ?thumbnailBase64,
        },
        patientUpdates: {
          'imageAnalysis': reportText,
          'imageAnalysisDate': _formattedDate(),
          'lastImageBase64': ?thumbnailBase64,
        },
      );
      if (!mounted) return;
      setState(() {
        savedToFirestore = true;
      });
    } catch (e) {
      debugPrint('Firestore analysis save failed: $e');
      if (!mounted) return;
      setState(() {
        saveWarning = 'Could not save analysis to Firestore: $e';
      });
    }
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
  }

  Widget _buildBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Select Patient'),
        PatientSearchWidget(
          onPatientSelected: (p) =>
              setState(() => selectedPatient = p.isEmpty ? null : p),
        ),
        const SizedBox(height: 24),
        if (selectedPatient != null &&
            selectedPatient!.isNotEmpty &&
            !showCamera &&
            capturedImageBytes == null) ...[
          sectionTitle('Choose Option'),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 2,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _initCamera(0),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.camera_alt, color: Colors.white, size: 40),
                          SizedBox(height: 10),
                          Text(
                            'Camera',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pickFromGallery,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.photo_library,
                            color: Colors.blue,
                            size: 40,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Gallery',
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (showCamera &&
            cameraController != null &&
            cameraController!.value.isInitialized) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CameraPreview(cameraController!),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: Icon(
                    flashOn ? Icons.flash_on : Icons.flash_off,
                    color: flashOn ? Colors.orange : Colors.grey,
                  ),
                  onPressed: _toggleFlash,
                ),
              ),
              GestureDetector(
                onTap: _capturePhoto,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(
                    Icons.flip_camera_ios,
                    color: Colors.blue,
                  ),
                  onPressed: _toggleCamera,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: _closeCamera,
              icon: const Icon(Icons.close),
              label: const Text('Close camera'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: BorderSide(color: Colors.red.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
        if (capturedImageBytes != null) ...[
          sectionTitle('Captured Image'),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              capturedImageBytes!,
              width: double.infinity,
              height: 280,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              setState(() {
                capturedImageBytes = null;
                analysisResult = null;
                savedToFirestore = false;
                saveWarning = null;
                imageNotClear = false;
              });
              await _initCamera(selectedCameraIndex);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retake'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.blue,
              side: const BorderSide(color: Colors.blue),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
        if (isAnalysing) ...[
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                CircularProgressIndicator(color: Colors.blue),
                SizedBox(height: 16),
                Text(
                  'Analysing image with Gemini AI...',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'This may take a few seconds',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
        if (imageNotClear) ...[
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange, size: 36),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Image Not Clear',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Please retake the photo in better lighting or closer to the teeth.',
                        style: TextStyle(color: Colors.orange),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (analysisResult != null && !imageNotClear) ...[
          const SizedBox(height: 24),
          sectionTitle('AI Analysis Report'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text(
                      'Gemini AI Analysis',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Spacer(),
                    if (savedToFirestore)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: const Text(
                          'Saved',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                if (saveWarning != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Text(
                      saveWarning!,
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  analysisResult!,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 12,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Generated by LaserIQ AI  •  ${_formattedDate()}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 30),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobileScaffold = Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'Image Capture',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _buildBody(),
      ),
    );

    return WebAppShell(
      title: 'Image Capture',
      activeSection: WebNavSection.reports,
      maxWidth: 880,
      showBackButton: true,
      mobileScaffold: mobileScaffold,
      webBody: _buildBody(),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}
