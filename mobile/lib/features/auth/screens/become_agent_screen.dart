import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../controllers/auth_controller.dart';

class BecomeAgentScreen extends StatefulWidget {
  final AuthController authController;

  const BecomeAgentScreen({super.key, required this.authController});

  @override
  State<BecomeAgentScreen> createState() => _BecomeAgentScreenState();
}

class _BecomeAgentScreenState extends State<BecomeAgentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _agencyController = TextEditingController();
  final _licenseController = TextEditingController();
  final _cityController = TextEditingController(text: 'Addis Ababa');
  final _bioController = TextEditingController();
  final _websiteController = TextEditingController();
  final _apiService = ApiService();
  final _picker = ImagePicker();

  String? _idDocRef;
  String _idDocResourceType = 'image';
  String? _licenseDocRef;
  String _licenseDocResourceType = 'image';
  bool _isUploadingId = false;
  bool _isUploadingLicense = false;
  bool _isSubmitting = false;
  bool _isLoadingStatus = true;
  Map<String, dynamic>? _existingApplication;

  @override
  void initState() {
    super.initState();
    _loadMyApplication();
  }

  @override
  void dispose() {
    _agencyController.dispose();
    _licenseController.dispose();
    _cityController.dispose();
    _bioController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _loadMyApplication() async {
    setState(() => _isLoadingStatus = true);
    final res = await _apiService.get(
      ApiConstants.agentApplicationMine,
      requireAuth: true,
    );
    if (!mounted) return;
    if (res.isSuccess && res.data is Map) {
      final data = (res.data as Map)['data'];
      if (data is Map && data['application'] is Map) {
        _existingApplication = Map<String, dynamic>.from(
          data['application'] as Map,
        );
      }
    }
    setState(() => _isLoadingStatus = false);
  }

  Future<void> _uploadDocument({required bool isIdentity}) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      if (isIdentity) {
        _isUploadingId = true;
      } else {
        _isUploadingLicense = true;
      }
    });

    final res = await _apiService.uploadDocument(picked.path);
    if (!mounted) return;

    setState(() {
      if (isIdentity) {
        _isUploadingId = false;
      } else {
        _isUploadingLicense = false;
      }
    });

    if (res.isSuccess && res.data is Map) {
      final map = res.data as Map;
      final ref = map['documentRef']?.toString() ?? '';
      final resourceType = map['resourceType']?.toString() == 'raw'
          ? 'raw'
          : 'image';
      if (ref.isNotEmpty) {
        setState(() {
          if (isIdentity) {
            _idDocRef = ref;
            _idDocResourceType = resourceType;
          } else {
            _licenseDocRef = ref;
            _licenseDocResourceType = resourceType;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isIdentity
                  ? 'Identity document uploaded securely.'
                  : 'License document uploaded securely.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        return;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.error ?? 'Document upload failed.'),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_idDocRef == null || _idDocRef!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload your identity document (ID/Passport).'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final res = await _apiService.post(
      ApiConstants.agentApplications,
      requireAuth: true,
      body: {
        'agencyName': _agencyController.text.trim(),
        'licenseNumber': _licenseController.text.trim(),
        'city': _cityController.text.trim(),
        'bio': _bioController.text.trim(),
        'website': _websiteController.text.trim(),
        'identityDocumentRef': _idDocRef,
        'identityDocumentResourceType': _idDocResourceType,
        'licenseDocumentRef': _licenseDocRef ?? '',
        'licenseDocumentResourceType': _licenseDocResourceType,
      },
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Application submitted for admin review!'),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadMyApplication();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error ?? 'Could not submit application.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0E110E) : const Color(0xFFF5F7F6);
    final cardBg = isDark ? const Color(0xFF1A1D1B) : Colors.white;
    final border = isDark ? const Color(0xFF2B302D) : const Color(0xFFE0E7E3);
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final accent = isDark ? const Color(0xFF48C785) : const Color(0xFF1A5638);

    final status = _existingApplication?['status']?.toString().toUpperCase();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('Become an Agent'),
      ),
      body: _isLoadingStatus
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_existingApplication != null &&
                          status != 'REJECTED') ...[
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: accent),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    status == 'APPROVED'
                                        ? Icons.verified_rounded
                                        : Icons.hourglass_top_rounded,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    status == 'APPROVED'
                                        ? 'Application Approved'
                                        : 'Application Under Review',
                                    style: TextStyle(
                                      color: titleColor,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Agency: ${_existingApplication!['agencyName'] ?? ''}',
                                style: TextStyle(color: titleColor),
                              ),
                              Text(
                                'License: ${_existingApplication!['licenseNumber'] ?? ''}',
                                style: TextStyle(color: titleColor),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                status == 'APPROVED'
                                    ? 'You are now a verified BETORA Agent.'
                                    : 'An administrator will review your documents shortly.',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        if (status == 'REJECTED') ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.error.withAlpha(25),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.error),
                            ),
                            child: Text(
                              'Previous application declined. '
                              '${_existingApplication?['adminNote'] ?? 'Please update your details and reapply.'}',
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                        Form(
                          key: _formKey,
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Agent Verification Form',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _agencyController,
                                  decoration: const InputDecoration(
                                    labelText: 'Agency / Business Name *',
                                    prefixIcon: Icon(Icons.business_outlined),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 2)
                                      ? 'Required'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _licenseController,
                                  decoration: const InputDecoration(
                                    labelText: 'License / Registration No. *',
                                    prefixIcon: Icon(Icons.badge_outlined),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 3)
                                      ? 'Required'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _cityController,
                                  decoration: const InputDecoration(
                                    labelText: 'Primary City *',
                                    prefixIcon: Icon(Icons.location_city),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 2)
                                      ? 'Required'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _websiteController,
                                  decoration: const InputDecoration(
                                    labelText: 'Website (Optional)',
                                    prefixIcon: Icon(Icons.link_rounded),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _bioController,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText: 'Professional Bio (Optional)',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  onPressed: _isUploadingId
                                      ? null
                                      : () => _uploadDocument(isIdentity: true),
                                  icon: _isUploadingId
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          _idDocRef != null
                                              ? Icons.check_circle_rounded
                                              : Icons.upload_file_rounded,
                                          color: _idDocRef != null
                                              ? AppColors.success
                                              : accent,
                                        ),
                                  label: Text(
                                    _idDocRef != null
                                        ? 'Identity Document Uploaded ✓'
                                        : 'Upload Identity Document (ID/Passport) *',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _isUploadingLicense
                                      ? null
                                      : () =>
                                            _uploadDocument(isIdentity: false),
                                  icon: _isUploadingLicense
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          _licenseDocRef != null
                                              ? Icons.check_circle_rounded
                                              : Icons.upload_file_outlined,
                                          color: _licenseDocRef != null
                                              ? AppColors.success
                                              : accent,
                                        ),
                                  label: Text(
                                    _licenseDocRef != null
                                        ? 'License Document Uploaded ✓'
                                        : 'Upload Business License (Optional)',
                                  ),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton(
                                  onPressed: _isSubmitting ? null : _submit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accent,
                                    foregroundColor: isDark
                                        ? const Color(0xFF0A1D14)
                                        : Colors.white,
                                    minimumSize: const Size(
                                      double.infinity,
                                      50,
                                    ),
                                  ),
                                  child: _isSubmitting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Submit Application',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
