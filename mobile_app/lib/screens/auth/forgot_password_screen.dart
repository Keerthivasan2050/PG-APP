import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/server_config_dialog.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _codeFormKey = GlobalKey<FormState>();
  final _passFormKey = GlobalKey<FormState>();

  late final TextEditingController _emailCtrl;
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _newPassCtrl = TextEditingController();
  final TextEditingController _confirmPassCtrl = TextEditingController();

  int _step = 0; // 0 = email, 1 = code, 2 = new password, 3 = success
  int _resendSecondsRemaining = 0;
  Timer? _cooldownTimer;
  bool _obscurePass = true;
  bool _wasLegacyAccountRecovered = false;
  String _successMessage =
      'Your password has been updated. Please sign in with your new password.';

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _resendSecondsRemaining = seconds > 0 ? seconds : 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSecondsRemaining <= 1) {
        timer.cancel();
        setState(() => _resendSecondsRemaining = 0);
      } else {
        setState(() => _resendSecondsRemaining -= 1);
      }
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    if (!isResend && !_emailFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final res = await auth.requestPasswordRecovery(_emailCtrl.text.trim().toLowerCase());
    if (!mounted || res == null) return;

    _startCooldown(res.cooldownSeconds);
    if (!isResend) {
      setState(() => _step = 1);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppColors.emeraldGreen,
        ),
      );
    }
  }

  Future<void> _verifyCode() async {
    if (!_codeFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyRecoveryCode(
      email: _emailCtrl.text.trim().toLowerCase(),
      code: _codeCtrl.text.trim(),
    );
    if (!mounted || !ok) return;
    setState(() => _step = 2);
  }

  Future<void> _resetPassword() async {
    if (!_passFormKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final result = await auth.resetPassword(
      email: _emailCtrl.text.trim().toLowerCase(),
      code: _codeCtrl.text.trim(),
      newPassword: _newPassCtrl.text,
    );
    if (!mounted || result == null) return;
    _cooldownTimer?.cancel();
    setState(() {
      _wasLegacyAccountRecovered = result.accountRecovered;
      _successMessage = result.message;
      _step = 3;
    });
  }

  String _stepTitle() {
    switch (_step) {
      case 0:
        return 'Account & Password Recovery';
      case 1:
        return 'Enter Verification Code';
      case 2:
        return 'Set New Password';
      default:
        return 'Password Ready';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9\-]+(?:\.[a-zA-Z0-9\-]+)*\.[a-zA-Z]{2,}$',
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) auth.clearError();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Recover Account Access'),
          actions: [
            IconButton(
              tooltip: 'Server Settings',
              icon: const Icon(Icons.settings_ethernet_rounded),
              onPressed: () => ServerConfigDialog.show(context),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_step < 3) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 7,
                      backgroundColor:
                          AppColors.primaryIndigo.withValues(alpha: 0.14),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryIndigo,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                Text(
                  _stepTitle(),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _step == 0
                      ? 'Enter your registered email to reset a forgotten password or set up a password for a previously social-created account.'
                      : _step == 1
                          ? 'Enter the 6-digit code sent to ${_emailCtrl.text.trim().toLowerCase()}. Codes expire in 10 minutes.'
                          : _step == 2
                              ? 'Choose a strong new password (at least 8 characters).'
                              : 'You can now sign in safely.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.secondaryText,
                      ),
                ),
                const SizedBox(height: 20),
                if (auth.error != null)
                  AuthErrorBanner(
                    message: auth.error!,
                    onDismiss: auth.clearError,
                  ),
                if (_step == 0)
                  Form(
                    key: _emailFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Registered Email Address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) {
                            final email = (v ?? '').trim().toLowerCase();
                            if (email.isEmpty || !emailRegex.hasMatch(email)) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        GradientButton(
                          label: 'Send Verification Code',
                          icon: Icons.mark_email_read_outlined,
                          isLoading: auth.isLoading,
                          onPressed: auth.isLoading ? null : () => _sendCode(),
                        ),
                      ],
                    ),
                  ),
                if (_step == 1)
                  Form(
                    key: _codeFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: '6-Digit Verification Code',
                            prefixIcon: Icon(Icons.pin_outlined),
                            counterText: '',
                          ),
                          validator: (v) =>
                              (v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim()))
                                  ? 'Enter the 6-digit numeric code'
                                  : null,
                        ),
                        const SizedBox(height: 16),
                        GradientButton(
                          label: 'Verify Code',
                          icon: Icons.verified_user_outlined,
                          isLoading: auth.isLoading,
                          onPressed: auth.isLoading ? null : _verifyCode,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () {
                                      auth.clearError();
                                      setState(() => _step = 0);
                                    },
                              child: const Text('Change Email'),
                            ),
                            TextButton(
                              onPressed: (_resendSecondsRemaining > 0 || auth.isLoading)
                                  ? null
                                  : () => _sendCode(isResend: true),
                              child: Text(
                                _resendSecondsRemaining > 0
                                    ? 'Resend in ${_resendSecondsRemaining}s'
                                    : 'Resend Code',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (_step == 2)
                  Form(
                    key: _passFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _newPassCtrl,
                          obscureText: _obscurePass,
                          decoration: InputDecoration(
                            labelText: 'New Password (min 8 chars)',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 8)
                              ? 'Password must be at least 8 characters'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPassCtrl,
                          obscureText: _obscurePass,
                          decoration: const InputDecoration(
                            labelText: 'Confirm New Password',
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                          ),
                          validator: (v) => v != _newPassCtrl.text
                              ? 'Passwords do not match'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        GradientButton(
                          label: 'Save New Password',
                          icon: Icons.check_circle_outline,
                          isLoading: auth.isLoading,
                          onPressed: auth.isLoading ? null : _resetPassword,
                        ),
                      ],
                    ),
                  ),
                if (_step == 3)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.emeraldGreen.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 54,
                          color: AppColors.emeraldGreen,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _wasLegacyAccountRecovered
                              ? 'Account Password Set!'
                              : 'Password Reset Complete',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _successMessage,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        GradientButton(
                          label: 'Return to Sign In',
                          icon: Icons.login_rounded,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
