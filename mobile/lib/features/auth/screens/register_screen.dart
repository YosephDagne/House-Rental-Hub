import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../controllers/auth_controller.dart';
import '../models/user_model.dart';
import '../widgets/ethiopian_phone_field.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback? onAuthSuccess;
  final String? preVerifiedPhone;
  final String? phoneVerificationToken;

  const RegisterScreen({
    super.key,
    required this.authController,
    this.onAuthSuccess,
    this.preVerifiedPhone,
    this.phoneVerificationToken,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _cityController = TextEditingController();
  final _streetController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool get _hasPassedPhone =>
      widget.preVerifiedPhone != null && widget.preVerifiedPhone!.isNotEmpty;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _cityController.dispose();
    _streetController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final fullName = '$firstName $lastName'.trim();
    final email = _emailController.text.trim();
    final city = _cityController.text.trim();
    final street = _streetController.text.trim();

    final normalizedPhone = _hasPassedPhone
        ? widget.preVerifiedPhone!
        : Validators.normalizeEthiopianPhone(_phoneController.text.trim());

    final success = await widget.authController.register(
      fullName: fullName,
      firstName: firstName,
      lastName: lastName,
      email: email.isNotEmpty ? email : null,
      phoneNumber: normalizedPhone,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
      city: city.isNotEmpty ? city : null,
      street: street.isNotEmpty ? street : null,
      role: UserRole.tenant,
      phoneVerificationToken: widget.phoneVerificationToken,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created successfully! Please sign in.'),
          backgroundColor: AppColors.success,
        ),
      );
      widget.authController.clearMessages();
      // Pass null for onAuthSuccess so LoginScreen navigates cleanly to
      // MainNavigationShell (Home tab) with the bottom tab switched to Profile.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            authController: widget.authController,
          ),
        ),
        (route) => route.isFirst,
      );
    }
  }

  void _showTermsDialog(String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.gavel_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'BETORA Platform Terms:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                '1. Accurate Information: You agree to provide accurate identity and Ethiopian phone contact details.',
              ),
              SizedBox(height: 6),
              Text(
                '2. Authentic Listings: Landlords and agents must only publish real properties with clear ETB pricing.',
              ),
              SizedBox(height: 6),
              Text(
                '3. Privacy: Your account tokens and contact details are kept secure and never sold to third parties.',
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A5638),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormField({
    required BuildContext context,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
    void Function(String)? onSubmitted,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = isDark ? const Color(0xFF142B22) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: fieldBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 45 : 10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        autocorrect: false,
        enableSuggestions: false,
        validator: validator,
        onFieldSubmitted: onSubmitted,
        style: TextStyle(
          fontSize: 15,
          color: isDark ? Colors.white : const Color(0xFF102A3A),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: isDark ? Colors.white38 : const Color(0xFF5D6E66),
            fontSize: 15,
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          prefixIcon: Icon(
            icon,
            color: isDark ? Colors.white70 : const Color(0xFF1F3B2E),
            size: 21,
          ),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradient = isDark
        ? const [Color(0xFF0A1D17), Color(0xFF102A3A)]
        : const [Color(0xFFEAF5EF), Color(0xFFBFE2CE)];
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final subtitleColor = isDark ? Colors.white70 : const Color(0xFF476054);
    final accentColor =
        isDark ? AppColors.primaryLight : const Color(0xFF1A5638);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bgGradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header with back arrow and centered title
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 48, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: titleColor,
                        size: 24,
                      ),
                      onPressed: () {
                        widget.authController.clearMessages();
                        Navigator.of(context).pop();
                      },
                    ),
                    Expanded(
                      child: Text(
                        'Create Your Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: ListenableBuilder(
                        listenable: widget.authController,
                        builder: (context, _) {
                          return Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Fill in your details',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: subtitleColor,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                if (_hasPassedPhone) ...[
                                  Text(
                                    'Registering with: ${widget.preVerifiedPhone!}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: titleColor,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],

                                if (widget.authController.errorMessage !=
                                    null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.error.withAlpha(25),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.error.withAlpha(80),
                                      ),
                                    ),
                                    child: Text(
                                      widget.authController.errorMessage!,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 13,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                if (!_hasPassedPhone) ...[
                                  EthiopianPhoneField(
                                    controller: _phoneController,
                                    textInputAction: TextInputAction.next,
                                  ),
                                  const SizedBox(height: 12),
                                ],

                                _buildFormField(
                                  context: context,
                                  controller: _firstNameController,
                                  hint: 'First Name',
                                  icon: Icons.person_outline_rounded,
                                  textCapitalization: TextCapitalization.words,
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Please enter your first name';
                                    }
                                    if (val.trim().length < 2) {
                                      return 'First name must be at least 2 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _lastNameController,
                                  hint: 'Last Name',
                                  icon: Icons.person_outline_rounded,
                                  textCapitalization: TextCapitalization.words,
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Please enter your last name';
                                    }
                                    if (val.trim().length < 2) {
                                      return 'Last name must be at least 2 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _emailController,
                                  hint: 'Email',
                                  icon: Icons.email_outlined,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return null; // Email is optional
                                    }
                                    return Validators.validateEmail(val);
                                  },
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _passwordController,
                                  hint: 'Password',
                                  icon: Icons.lock_outline_rounded,
                                  obscureText: _obscurePassword,
                                  validator: Validators.validatePassword,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 21,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF476054),
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _confirmPasswordController,
                                  hint: 'Confirm Password',
                                  icon: Icons.lock_outline_rounded,
                                  obscureText: _obscureConfirmPassword,
                                  validator: (val) =>
                                      Validators.validateConfirmPassword(
                                    val,
                                    _passwordController.text,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 21,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF476054),
                                    ),
                                    onPressed: () => setState(
                                      () => _obscureConfirmPassword =
                                          !_obscureConfirmPassword,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _cityController,
                                  hint: 'City (Optional)',
                                  icon: Icons.location_city_rounded,
                                  textCapitalization: TextCapitalization.words,
                                ),
                                const SizedBox(height: 14),

                                _buildFormField(
                                  context: context,
                                  controller: _streetController,
                                  hint: 'Street (Optional)',
                                  icon: Icons.location_on_outlined,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _handleRegister(),
                                ),
                                const SizedBox(height: 18),

                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: subtitleColor,
                                      height: 1.4,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text:
                                            'By registering, you agree to our ',
                                      ),
                                      TextSpan(
                                        text: 'Terms of Service',
                                        style: TextStyle(
                                          color: accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => _showTermsDialog(
                                                'Terms of Service',
                                              ),
                                      ),
                                      const TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: TextStyle(
                                          color: accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => _showTermsDialog(
                                                'Privacy Policy',
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),

                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1A5638),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: widget.authController.isLoading
                                        ? null
                                        : _handleRegister,
                                    child: widget.authController.isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : const Text(
                                            'Register',
                                            style: TextStyle(
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
