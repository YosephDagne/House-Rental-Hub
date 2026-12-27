import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/models/user_model.dart';
import '../../properties/models/property.dart';
import '../models/inquiry_model.dart';
import '../services/inquiry_service.dart';

class InquiryBottomSheet extends StatefulWidget {
  final Property property;
  final UserModel currentUser;
  final InquiryService? inquiryService;

  const InquiryBottomSheet({
    super.key,
    required this.property,
    required this.currentUser,
    this.inquiryService,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Property property,
    required UserModel currentUser,
    InquiryService? inquiryService,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InquiryBottomSheet(
        property: property,
        currentUser: currentUser,
        inquiryService: inquiryService,
      ),
    );
  }

  @override
  State<InquiryBottomSheet> createState() => _InquiryBottomSheetState();
}

class _InquiryBottomSheetState extends State<InquiryBottomSheet> {
  late final InquiryService _inquiryService;
  late InquiryType _selectedType;
  final _messageController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _selectedDate;
  String _selectedTimeSlot = 'Morning (9:00 AM - 12:00 PM)';
  bool _isLoading = false;
  String? _error;

  final List<String> _timeSlots = [
    'Morning (9:00 AM - 12:00 PM)',
    'Afternoon (2:00 PM - 5:00 PM)',
    'Late Afternoon (5:00 PM - 6:30 PM)',
    'Weekend Morning (10:00 AM - 1:00 PM)',
  ];

  @override
  void initState() {
    super.initState();
    _inquiryService = widget.inquiryService ?? InquiryService();

    // Default inquiry type based on property listing type
    if (widget.property.listingType == ListingType.sale) {
      _selectedType = InquiryType.purchaseOffer;
      _messageController.text =
          'Selam! I am interested in purchasing this property at ${widget.property.formattedRent}. Please contact me with details.';
    } else {
      _selectedType = InquiryType.rentalRequest;
      _messageController.text =
          'Selam! I am interested in renting this property. Is it available for immediate move-in?';
    }

    _phoneController.text = widget.currentUser.phoneNumber;
  }

  @override
  void dispose() {
    _messageController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onTypeChanged(InquiryType type) {
    setState(() {
      _selectedType = type;
      switch (type) {
        case InquiryType.rentalRequest:
          _messageController.text =
              'Selam! I am interested in renting this property. Is it available for move-in?';
          break;
        case InquiryType.purchaseOffer:
          _messageController.text =
              'Selam! I am interested in buying this property. Could we discuss the final price and payment terms?';
          break;
        case InquiryType.viewingRequest:
          _messageController.text =
              'Selam! I would like to schedule an in-person viewing of this property.';
          break;
        case InquiryType.general:
          _messageController.text =
              'Selam! I have a question regarding this property listing.';
          break;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (_phoneController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your Ethiopian contact phone number');
      return;
    }

    if (_messageController.text.trim().isEmpty) {
      setState(() => _error = 'Please write a brief message');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = await _inquiryService.sendInquiry(
      propertyId: widget.property.id,
      type: _selectedType,
      message: _messageController.text.trim(),
      contactPhone: _phoneController.text.trim(),
      contactEmail: widget.currentUser.email,
      preferredViewingDate: _selectedType == InquiryType.viewingRequest ? _selectedDate : null,
      preferredViewingTime: _selectedType == InquiryType.viewingRequest ? _selectedTimeSlot : null,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (res.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Inquiry sent successfully to ${widget.property.landlordDisplayName}!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = res.error ?? 'Failed to send inquiry. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardPadding),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(80),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contact Property Owner',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.property.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(height: 24),

            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.error.withAlpha(100)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Type selector pills
            const Text(
              'Select Inquiry Type:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTypeChip(InquiryType.rentalRequest, 'Rental Request', Icons.key_rounded),
                _buildTypeChip(InquiryType.purchaseOffer, 'Purchase Offer', Icons.monetization_on_outlined),
                _buildTypeChip(InquiryType.viewingRequest, 'Schedule Viewing', Icons.calendar_month_rounded),
                _buildTypeChip(InquiryType.general, 'General Inquiry', Icons.chat_bubble_outline_rounded),
              ],
            ),
            const SizedBox(height: 16),

            // Viewing schedule section if selected
            if (_selectedType == InquiryType.viewingRequest) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withAlpha(10) : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withAlpha(60)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preferred Date & Time:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.date_range_rounded, size: 18),
                            label: Text(
                              _selectedDate == null
                                  ? 'Select Date'
                                  : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: BorderSide(color: AppColors.primary.withAlpha(120)),
                            ),
                            onPressed: _pickDate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedTimeSlot,
                      decoration: const InputDecoration(
                        labelText: 'Time of Day',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: _timeSlots
                          .map((slot) => DropdownMenuItem(value: slot, child: Text(slot, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedTimeSlot = val);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Phone field
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Your Contact Phone',
                hintText: '+251911223344 or 0911223344',
                prefixIcon: Icon(Icons.phone_rounded),
              ),
            ),
            const SizedBox(height: 14),

            // Message field
            TextFormField(
              controller: _messageController,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Message for Owner/Agent',
                hintText: 'Ask questions about pricing, deposit, or rules...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isLoading ? 'Sending...' : 'Send Inquiry to Landlord',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isLoading ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildTypeChip(InquiryType type, String label, IconData icon) {
    final isSelected = _selectedType == type;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : AppColors.primary),
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => _onTypeChanged(type),
    );
  }
}
