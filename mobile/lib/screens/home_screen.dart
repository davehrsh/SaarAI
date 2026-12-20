import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../models/analysis_response.dart';
import '../services/api_service.dart';
import '../widgets/arcade_button.dart';
import '../widgets/arcade_panel.dart';
import '../widgets/scanner_console.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final ApiService _apiService = ApiService();

  final List<File> _images = [];

  AnalysisResponse? _result;

  bool _isAnalyzing = false;
  bool _pickerOpen = false;
  String? _errorMessage;

  void _openImageSourcePicker() {
    if (_images.length >= 3) {
      _showMessage('Maximum of 3 images allowed.');
      return;
    }
    setState(() => _pickerOpen = true);
  }

  void _dismissPicker() {
    if (_pickerOpen) setState(() => _pickerOpen = false);
  }

  Widget _console({AnalysisResponse? result}) => ScannerConsole(
    result: result,
    pickerOpen: _pickerOpen && result == null,
    onPrimary: result == null ? _openImageSourcePicker : _reset,
    onDismissPicker: _dismissPicker,
    onCamera: () {
      _dismissPicker();
      _pickFromCamera();
    },
    onGallery: () {
      _dismissPicker();
      _pickFromGallery();
    },
  );

  Future<bool> _ensureCameraPermission() async {
    var status = await Permission.camera.status;

    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.camera.request();
    }

    if (status.isGranted) return true;
    if (!mounted) return false;

    final permanentlyDenied = status.isPermanentlyDenied || status.isRestricted;

    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          permanentlyDenied ? 'CAMERA ACCESS BLOCKED' : 'CAMERA PERMISSION',
          style: AppTypography.arcade(fontSize: 12, color: AppColors.neonGreen),
        ),
        content: Text(
          permanentlyDenied
              ? 'Camera access is disabled for SaarAI. Enable it in app settings to take food photos.'
              : 'SaarAI needs camera access so you can take a photo of your food.',
          style: AppTypography.bodySecondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('CANCEL', style: AppTypography.arcade(fontSize: 9)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              permanentlyDenied ? 'OPEN SETTINGS' : 'TRY AGAIN',
              style: AppTypography.arcade(
                fontSize: 9,
                color: AppColors.neonGreen,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldContinue != true) return false;

    if (permanentlyDenied) {
      await openAppSettings();
      return false;
    }

    status = await Permission.camera.request();
    if (status.isGranted) return true;

    if (mounted) {
      _showMessage('Camera permission was not granted.');
    }
    return false;
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= 3 || !await _ensureCameraPermission() || !mounted) {
      return;
    }

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (image == null || !mounted) return;

      setState(() {
        _images.add(File(image.path));
        _result = null;
        _errorMessage = null;
      });
    } catch (error) {
      _showMessage('Unable to access the camera.');
    }
  }

  Future<void> _pickFromGallery() async {
    if (_images.length >= 3) return;
    try {
      final selectedImages = await _imagePicker.pickMultiImage(
        imageQuality: 90,
      );

      if (selectedImages.isEmpty || !mounted) return;

      final remainingSlots = 3 - _images.length;

      setState(() {
        _images.addAll(
          selectedImages.take(remainingSlots).map((image) => File(image.path)),
        );

        _result = null;
        _errorMessage = null;
      });

      if (selectedImages.length > remainingSlots) {
        _showMessage('Only 3 images can be analyzed at once.');
      }
    } catch (error) {
      _showMessage('Unable to access the gallery.');
    }
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
      _result = null;
      _errorMessage = null;
    });
  }

  Future<void> _analyze() async {
    if (_images.isEmpty || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.analyzeImages(_images);

      if (!mounted) return;

      setState(() {
        _result = result;
        _isAnalyzing = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isAnalyzing = false;
        _errorMessage = _friendlyError(error);
      });
    }
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      if (error.statusCode >= 500) {
        return 'The scanner is temporarily unavailable.\nPlease try again.';
      }

      return error.message;
    }

    return 'Something went wrong.\nPlease try again.';
  }

  void _reset() {
    setState(() {
      _images.clear();
      _result = null;
      _errorMessage = null;
      _isAnalyzing = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTypography.bodySecondary),
        backgroundColor: AppColors.surfaceLight,
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse('https://davehrsh.github.io/SaarAI/privacy-policy/');

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      _showMessage('Unable to open the privacy policy.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_pickerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _dismissPicker();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMainContent(),
                const SizedBox(height: 22),
                Text(
                  'AI-generated scores and allergen information may be inaccurate. Always check the original product label, especially for allergies. SaarAI is not a medical device and does not diagnose, treat, cure, or prevent medical conditions. Consult a healthcare professional for medical advice.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySecondary.copyWith(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
                TextButton.icon(
                  onPressed: _openPrivacyPolicy,
                  icon: const Icon(Icons.privacy_tip_outlined, size: 16),
                  label: Text(
                    'PRIVACY POLICY',
                    style: AppTypography.arcade(
                      fontSize: 10,
                      color: AppColors.cyan,
                    ),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppColors.cyan),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    if (_result != null) {
      return _buildResult();
    }

    if (_isAnalyzing) {
      return _buildAnalyzing();
    }

    return _buildScanner();
  }

  Widget _buildScanner() {
    return Column(
      children: [
        _console(),
        if (_images.isNotEmpty) ...[
          const SizedBox(height: 18),
          _buildImagePreview(),
          const SizedBox(height: 18),
          Text(
            'Selected photos are securely sent to our backend and a third-party AI engine for analysis. Avoid including personal or sensitive information in photos.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 12),
          ArcadeButton(
            label: 'ANALYZE FOOD',
            icon: Icons.bolt,
            onPressed: _analyze,
          ),
        ],
        if (_errorMessage != null) ...[
          const SizedBox(height: 18),
          _buildError(),
        ],
      ],
    );
  }

  Widget _buildImagePreview() {
    return ArcadePanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'IMAGES',
                style: AppTypography.arcade(
                  fontSize: 10,
                  color: AppColors.cyan,
                ),
              ),
              const Spacer(),
              Text(
                '${_images.length}/3',
                style: AppTypography.arcade(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 105,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: Image.file(
                        _images[index],
                        width: 105,
                        height: 105,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removeImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          color: AppColors.black,
                          child: const Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.red,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzing() {
    return ArcadePanel(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Column(
        children: [
          Text(
            'SCANNING...',
            style: AppTypography.arcade(
              fontSize: 18,
              color: AppColors.neonGreen,
            ),
          ),
          const SizedBox(height: 30),
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: AppColors.neonGreen,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'ANALYZING FOOD DATA',
            textAlign: TextAlign.center,
            style: AppTypography.arcade(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'PLEASE WAIT...',
            style: AppTypography.arcade(
              fontSize: 9,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return ArcadePanel(
      child: Column(
        children: [
          Text(
            'SCAN ERROR',
            style: AppTypography.arcade(fontSize: 12, color: AppColors.red),
          ),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final result = _result!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _console(result: result),
        if (result.foodCategory?.isNotEmpty == true)
          _buildResultSection('CATEGORY', result.foodCategory!, AppColors.cyan),

        if (result.scoreFactors.isNotEmpty)
          _buildListSection(
            'SCORE FACTORS',
            result.scoreFactors,
            AppColors.orange,
          ),

        if (result.allergens.isNotEmpty)
          _buildListSection('ALLERGENS', result.allergens, AppColors.red),

        if (result.ingredients.isNotEmpty)
          _buildIngredientsSection(result.ingredients),

        _buildResultSection(
          'CONFIDENCE',
          result.confidence.toUpperCase(),
          AppColors.cyan,
        ),

        if (result.missingInformation.isNotEmpty)
          _buildListSection(
            'MISSING INFORMATION',
            result.missingInformation,
            AppColors.yellow,
          ),
      ],
    );
  }

  Widget _buildResultSection(String title, String content, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ArcadePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.arcade(fontSize: 10, color: accent),
            ),
            const SizedBox(height: 12),
            Text(content, style: AppTypography.body),
          ],
        ),
      ),
    );
  }

  Widget _buildListSection(String title, List<String> items, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ArcadePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.arcade(fontSize: 10, color: accent),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '>',
                      style: AppTypography.arcade(fontSize: 10, color: accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item, style: AppTypography.body)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsSection(List<String> ingredients) {
    final midpoint = (ingredients.length / 2).ceil();

    final leftColumn = ingredients.sublist(0, midpoint);
    final rightColumn = ingredients.sublist(midpoint);

    Widget buildColumn(List<String> items) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '>',
                    style: AppTypography.arcade(
                      fontSize: 9,
                      color: AppColors.cyan,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(child: Text(item, style: AppTypography.body)),
                ],
              ),
            );
          }).toList(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ArcadePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'INGREDIENTS',
              style: AppTypography.arcade(fontSize: 10, color: AppColors.cyan),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildColumn(leftColumn),
                const SizedBox(width: 12),
                buildColumn(rightColumn),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
