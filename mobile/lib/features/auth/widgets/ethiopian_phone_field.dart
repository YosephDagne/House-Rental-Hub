import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';

/// Input formatter that accepts up to 9 local Ethiopian digits (after +251)
/// and automatically strips a pasted leading '+251', '251', or '0'.
class EthiopianLocalPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('251') && digits.length > 9) {
      digits = digits.substring(3);
    }
    if (digits.startsWith('0') && digits.length > 1) {
      digits = digits.substring(1);
    }
    if (digits.length > 9) {
      digits = digits.substring(0, 9);
    }
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

class EthiopianPhoneField extends StatefulWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final void Function(String)? onFieldSubmitted;
  final bool showCounter;
  final bool outlinedStyle;
  final String hintText;
  final String labelText;

  const EthiopianPhoneField({
    super.key,
    required this.controller,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    this.showCounter = true,
    this.outlinedStyle = false,
    this.hintText = 'Phone Number',
    this.labelText = 'Phone Number',
  });

  @override
  State<EthiopianPhoneField> createState() => _EthiopianPhoneFieldState();
}

class _EthiopianPhoneFieldState extends State<EthiopianPhoneField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  String? _defaultValidator(String? val) {
    final digits = (val ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Please enter your phone number';
    if (digits.length != 9 || (!digits.startsWith('9') && !digits.startsWith('7'))) {
      return 'Enter 9 digits starting with 9 or 7 (e.g. 911223344)';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = isDark ? const Color(0xFF142B22) : Colors.white;
    final digitCount = widget.controller.text.replaceAll(RegExp(r'[^0-9]'), '').length;
    final outlineColor = isDark ? AppColors.primaryLight : const Color(0xFF1A5638);

    final prefixWidget = Padding(
      padding: const EdgeInsets.only(left: 12, right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.arrow_drop_down_rounded,
            size: 20,
            color: isDark ? Colors.white70 : const Color(0xFF1F2D27),
          ),
          const SizedBox(width: 2),
          const EthiopianFlagBadge(),
          const SizedBox(width: 8),
          Text(
            '+251',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF102A3A),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.outlinedStyle)
          TextFormField(
            controller: widget.controller,
            keyboardType: TextInputType.phone,
            textInputAction: widget.textInputAction,
            autocorrect: false,
            enableSuggestions: false,
            onFieldSubmitted: widget.onFieldSubmitted,
            inputFormatters: [EthiopianLocalPhoneFormatter()],
            validator: widget.validator ?? _defaultValidator,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : const Color(0xFF102A3A),
            ),
            decoration: InputDecoration(
              labelText: widget.labelText,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelStyle: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF3A4D44),
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
              hintText: widget.hintText,
              hintStyle: TextStyle(
                color: isDark ? Colors.white38 : const Color(0xFF8A9A92),
                fontSize: 15,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF142B22) : const Color(0xFFF9FCFA),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              prefixIcon: prefixWidget,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: outlineColor, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: outlineColor, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.error, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.error, width: 2),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 45 : 14),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextFormField(
              controller: widget.controller,
              keyboardType: TextInputType.phone,
              textInputAction: widget.textInputAction,
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: widget.onFieldSubmitted,
              inputFormatters: [EthiopianLocalPhoneFormatter()],
              validator: widget.validator ?? _defaultValidator,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : const Color(0xFF102A3A),
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  color: isDark ? Colors.white38 : const Color(0xFF6E8078),
                  fontSize: 15,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                prefixIcon: prefixWidget,
                errorStyle: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        if (widget.showCounter) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              '$digitCount/9',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white54 : const Color(0xFF5D7268),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class EthiopianFlagBadge extends StatelessWidget {
  const EthiopianFlagBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        width: 24,
        height: 16,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              children: [
                Expanded(child: Container(color: const Color(0xFF078930))),
                Expanded(child: Container(color: const Color(0xFFFCDD09))),
                Expanded(child: Container(color: const Color(0xFFDA121A))),
              ],
            ),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF0F47AF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star,
                size: 5,
                color: Color(0xFFFCDD09),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
