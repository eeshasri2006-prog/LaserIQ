import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'patient_search_widget.dart';
import 'patient_storage.dart';

const String geminiApiKey = 'AIzaSyBlYBK30NO4JMywGxhfZfzNoFsMAp8-dvg';

class ImageCaptureScreen extends StatefulWidget {
  const ImageCaptureScreen({super.key});

  @override
  State<ImageCaptureScreen> createState() => _ImageCaptureScreenState();
}

class _ImageCaptureScreenState extends State<ImageCaptureScreen> {
  Map<String, dynamic>? selectedPatient;
  File? capturedImage;
  bool isAnalysing = false;
  String? analysisResult;
  bool imageNotClear = false;

  CameraController? cameraController;
  List<CameraDescription> cameras = [];
  int selectedCameraIndex = 0;
  bool flashOn = false;
  bool showCamera = false;

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera(int index) async {
    if (cameras.isEmpty) {
      cameras = await availableCameras();
    }
    if (cameras.isEmpty) return;

    final controller = CameraController(
      cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );

    await controller.initialize();

    if (mounted) {
      setState(() {
        cameraController = controller;
        showCamera = true;
      });
    }
  }

  Future<void> _toggleCamera() async {
    if (cameras.length < 2) return;
    selectedCameraIndex = selectedCameraIndex == 0 ? 1 : 0;
    await cameraController?.dispose();
    await _initCamera(selectedCameraIndex);
  }

  Future<void> _toggleFlash() async {
    flashOn = !flashOn;
    await cameraController?.setFlashMode(
      flashOn ? FlashMode.torch : FlashMode.off,
    );
    setState(() {});
  }

  Future<void> _capturePhoto() async {
    if (cameraController == null ||
        !cameraController!.value.isInitialized) return;
    final photo = await cameraController!.takePicture();
    await cameraController?.dispose();
    setState(() {
      capturedImage = File(photo.path);
      showCamera = false;
      analysisResult = null;
      imageNotClear = false;
    });
    _analyseImage();
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        capturedImage = File(picked.path);
        analysisResult = null;
        imageNotClear = false;
      });
      _analyseImage();
    }
  }

  Future<void> _analyseImage() async {
    if (capturedImage == null || selectedPatient == null) return;

    setState(() {
      isAnalysing = true;
      imageNotClear = false;
      analysisResult = null;
    });

    try {
      final imageBytes = await capturedImage!.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$geminiApiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                      '''You are a dental AI assistant specializing in periodontal analysis.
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
                    'mime_type': 'image/jpeg',
                    'data': base64Image,
                  }
                }
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text =
            data['candidates'][0]['content']['parts'][0]['text'];

        if (text.trim() == 'IMAGE_NOT_CLEAR') {
          setState(() {
            imageNotClear = true;
            isAnalysing = false;
          });
        } else {
          PatientStorage.updatePatient(selectedPatient!['name'], {
            'imageAnalysis': text,
            'imageAnalysisDate': _formattedDate(),
          });

          setState(() {
            analysisResult = text;
            isAnalysing = false;
          });
        }
      } else {
        setState(() {
          analysisResult =
              'Analysis failed. Please try again.';
          isAnalysing = false;
        });
      }
    } catch (e) {
      setState(() {
        analysisResult =
            'Error: Could not analyse image. Check your internet connection.';
        isAnalysing = false;
      });
    }
  }

  String _formattedDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
          'Image Capture',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            sectionTitle('Select Patient'),
            PatientSearchWidget(
              onPatientSelected: (p) =>
                  setState(() => selectedPatient = p),
            ),

            const SizedBox(height: 24),

            if (selectedPatient != null &&
                selectedPatient!.isNotEmpty &&
                !showCamera &&
                capturedImage == null) ...[
              sectionTitle('Choose Option'),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        cameras = await availableCameras();
                        await _initCamera(0);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.blue.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.camera_alt,
                                color: Colors.white, size: 40),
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
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: _pickFromGallery,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.blue),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.photo_library,
                                color: Colors.blue, size: 40),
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
                ],
              ),
            ],

            if (showCamera && cameraController != null) ...[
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
                        flashOn
                            ? Icons.flash_on
                            : Icons.flash_off,
                        color:
                            flashOn ? Colors.orange : Colors.grey,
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
                            color:
                                Colors.blue.withValues(alpha: 0.4),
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
            ],

            if (capturedImage != null) ...[
              sectionTitle('Captured Image'),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  capturedImage!,
                  width: double.infinity,
                  height: 250,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    capturedImage = null;
                    analysisResult = null;
                    imageNotClear = false;
                  });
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
                      'AI is analysing the image...',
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
                  border:
                      Border.all(color: Colors.orange.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber,
                        color: Colors.orange, size: 36),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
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
                            style:
                                TextStyle(color: Colors.orange),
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
                        const Icon(Icons.auto_awesome,
                            color: Colors.blue),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius:
                                BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.green.shade200),
                          ),
                          child: const Text(
                            'Saved',
                            style: TextStyle(
                                color: Colors.green,
                                fontSize: 12),
                          ),
                        ),
                      ],
                    ),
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
                        const Icon(Icons.auto_awesome,
                            size: 12, color: Colors.grey),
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
        ),
      ),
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