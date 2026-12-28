import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/user_model.dart';
import '../models/inquiry_model.dart';
import '../services/inquiry_service.dart';

class InquiriesScreen extends StatefulWidget {
  final AuthController authController;
  final InquiryService? inquiryService;

  const InquiriesScreen({
    super.key,
    required this.authController,
    this.inquiryService,
  });

  @override
  State<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends State<InquiriesScreen> with SingleTickerProviderStateMixin {
  late final InquiryService _inquiryService;
  late final TabController _tabController;

  List<InquiryModel> _sentInquiries = [];
  List<InquiryModel> _receivedInquiries = [];
  bool _isLoading = true;
  String? _error;

  UserModel? get _currentUser => widget.authController.currentUser;
  bool get _canReceive => _currentUser?.canPostProperty == true;

  @override
  void initState() {
    super.initState();
    _inquiryService = widget.inquiryService ?? InquiryService();
    _tabController = TabController(length: _canReceive ? 2 : 1, vsync: this);
    _loadInquiries();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInquiries() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final resSent = await _inquiryService.getInquiries(role: 'sent');
    if (!mounted) return;

    if (_canReceive) {
      final resRecv = await _inquiryService.getInquiries(role: 'received');
      if (!mounted) return;
      if (resRecv.isSuccess) {
        _receivedInquiries = resRecv.data ?? [];
      }
    }

    if (resSent.isSuccess) {
      _sentInquiries = resSent.data ?? [];
    } else {
      _error = resSent.error;
    }

    setState(() => _isLoading = false);
  }

  void _copyPhone(String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Phone $phone copied to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _updateStatus(InquiryModel inquiry, InquiryStatus newStatus) async {
    final replyController = TextEditingController();
    final shouldProceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${newStatus.displayName} Inquiry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to mark this inquiry as ${newStatus.name.toUpperCase()}?'),
            const SizedBox(height: 12),
            TextField(
              controller: replyController,
              decoration: const InputDecoration(
                labelText: 'Optional message to inquirer',
                hintText: 'e.g. Viewing confirmed for Saturday 10 AM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldProceed == true && mounted) {
      final res = await _inquiryService.updateStatus(
        inquiryId: inquiry.id,
        status: newStatus,
        landlordReply: replyController.text.trim(),
      );

      if (res.isSuccess && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Inquiry status updated to ${newStatus.name}'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadInquiries();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.error ?? 'Failed to update status')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inquiries & Viewings', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: _canReceive
            ? TabBar(
                controller: _tabController,
                indicatorColor: AppColors.primary,
                labelColor: AppColors.primary,
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inbox_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text('Received (${_receivedInquiries.length})'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.outbox_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text('Sent (${_sentInquiries.length})'),
                      ],
                    ),
                  ),
                ],
              )
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadInquiries, child: const Text('Retry')),
                    ],
                  ),
                )
              : _canReceive
                  ? TabBarView(
                      controller: _tabController,
                      children: [
                        _buildInquiryList(_receivedInquiries, isReceived: true),
                        _buildInquiryList(_sentInquiries, isReceived: false),
                      ],
                    )
                  : _buildInquiryList(_sentInquiries, isReceived: false),
    );
  }

  Widget _buildInquiryList(List<InquiryModel> list, {required bool isReceived}) {
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadInquiries,
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.25),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isReceived ? Icons.mail_outline_rounded : Icons.send_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isReceived ? 'No received inquiries yet' : 'You haven’t sent any inquiries yet',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isReceived
                        ? 'When buyers or renters inquire about your listings, they will appear here.'
                        : 'Browse houses and tap "Contact Landlord" to request viewings or rental info.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInquiries,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (context, index) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = list[index];
          return _buildInquiryCard(item, isReceived: isReceived);
        },
      ),
    );
  }

  Widget _buildInquiryCard(InquiryModel inquiry, {required bool isReceived}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final otherUser = isReceived ? inquiry.sender : inquiry.receiver;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 0 : 10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Type chip + Status chip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  inquiry.type.displayName.split('(')[0].trim(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              _buildStatusBadge(inquiry.status),
            ],
          ),
          const SizedBox(height: 12),

          // Property title
          if (inquiry.property != null) ...[
            Row(
              children: [
                const Icon(Icons.home_outlined, size: 18, color: AppColors.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    inquiry.property!.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  inquiry.property!.formattedRent,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Viewing schedule highlight if viewing inquiry
          if (inquiry.type == InquiryType.viewingRequest && inquiry.preferredViewingDate != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondaryLight.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.secondary.withAlpha(60)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.secondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Requested Date: ${inquiry.preferredViewingDate!.day}/${inquiry.preferredViewingDate!.month}/${inquiry.preferredViewingDate!.year} • ${inquiry.preferredViewingTime}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Message
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              inquiry.message,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : AppColors.textPrimaryLight,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Contact details
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  (otherUser?.fullName.isNotEmpty == true) ? otherUser!.fullName[0] : 'U',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isReceived ? "From" : "To"}: ${otherUser?.fullName ?? "User"}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    if (inquiry.contactPhone.isNotEmpty)
                      Text(
                        'Phone: ${inquiry.contactPhone}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                  ],
                ),
              ),
              if (inquiry.contactPhone.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  tooltip: 'Copy Phone',
                  onPressed: () => _copyPhone(inquiry.contactPhone),
                ),
            ],
          ),

          // Landlord Reply if present
          if (inquiry.landlordReply.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.success.withAlpha(60)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.reply_rounded, size: 16, color: AppColors.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Owner response: ${inquiry.landlordReply}',
                      style: const TextStyle(fontSize: 12, color: AppColors.success),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Actions for Landlord / Agent on received inquiries
          if (isReceived && inquiry.status == InquiryStatus.pending) ...[
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                    label: const Text('Decline', style: TextStyle(color: AppColors.error, fontSize: 12)),
                    onPressed: () => _updateStatus(inquiry, InquiryStatus.declined),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Accept / Reply', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
                    onPressed: () => _updateStatus(inquiry, InquiryStatus.accepted),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(InquiryStatus status) {
    Color bg;
    Color fg;
    switch (status) {
      case InquiryStatus.pending:
        bg = Colors.amber.withAlpha(40);
        fg = Colors.amber.shade900;
        break;
      case InquiryStatus.accepted:
        bg = AppColors.success.withAlpha(40);
        fg = AppColors.success;
        break;
      case InquiryStatus.declined:
        bg = AppColors.error.withAlpha(40);
        fg = AppColors.error;
        break;
      case InquiryStatus.completed:
        bg = Colors.blue.withAlpha(40);
        fg = Colors.blue.shade700;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        status.displayName,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
