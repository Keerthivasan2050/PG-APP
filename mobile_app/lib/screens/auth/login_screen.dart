import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/server_config_dialog.dart';
import '../owner/owner_shell.dart';
import '../user/user_shell.dart';
import 'forgot_password_screen.dart';
import 'owner_register_screen.dart';
import 'user_register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String initialRole;

  const LoginScreen({super.key, this.initialRole = 'user'});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late String _role;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailController.text.trim().toLowerCase(),
      password: _passwordController.text,
      role: _role,
    );

    if (!mounted) return;
    if (ok) {
      final Widget dest;
      if (auth.isOwner && auth.requiresOwnerSetup) {
        dest = const OwnerRegisterScreen(completePropertySetupOnly: true);
      } else if (auth.isOwner) {
        dest = const OwnerShell();
      } else {
        dest = const UserShell();
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => dest),
        (_) => false,
      );
    }
  }

  void _openForgotPassword() {
    context.read<AuthProvider>().clearError();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
  }

  Future<void> _openServerConfigDialog() async {
    final saved = await ServerConfigDialog.show(context);
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('API URL saved: ${AppConfig.apiBaseUrl}'),
          backgroundColor: AppColors.emeraldGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) auth.clearError();
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
        actions: [
          IconButton(
            tooltip: 'Server URL & Connectivity',
            onPressed: _openServerConfigDialog,
            icon: const Icon(Icons.settings_ethernet_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back!',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in with your registered email and password.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 22),

                // Role Selector
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _RolePill(
                          label: 'User',
                          icon: Icons.person_outline,
                          selected: _role == 'user',
                          onTap: () {
                            if (_role != 'user') {
                              context.read<AuthProvider>().clearError();
                              setState(() => _role = 'user');
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: _RolePill(
                          label: 'PG Owner',
                          icon: Icons.apartment_outlined,
                          selected: _role == 'owner',
                          onTap: () {
                            if (_role != 'owner') {
                              context.read<AuthProvider>().clearError();
                              setState(() => _role = 'owner');
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (auth.error != null)
                  AuthErrorBanner(
                    message: auth.error!,
                    onDismiss: auth.clearError,
                  ),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (val) {
                    final email = (val ?? '').trim().toLowerCase();
                    if (email.isEmpty) {
                      return 'Email is required';
                    }
                    final regex = RegExp(
                        r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9\-]+(?:\.[a-zA-Z0-9\-]+)*\.[a-zA-Z]{2,}$');
                    if (!regex.hasMatch(email)) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Password is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _openForgotPassword,
                    child: const Text('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: 10),

                GradientButton(
                  label: 'Sign In as ${_role == 'owner' ? 'PG Owner' : 'User'}',
                  icon: Icons.login_rounded,
                  isLoading: auth.isLoading,
                  onPressed: auth.isLoading ? null : _submit,
                ),
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    TextButton(
                      onPressed: () {
                        context.read<AuthProvider>().clearError();
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _role == 'owner'
                                ? const OwnerRegisterScreen()
                                : const UserRegisterScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Create Account',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),

                if (kDebugMode) ...[
                  const Divider(height: 32),
                  Text(
                    'Development-Only Demo Credentials',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.person, size: 16),
                        label: const Text('Fill Demo User Email'),
                        onPressed: () {
                          setState(() {
                            _role = 'user';
                            _emailController.text = 'user.demo@pgfinder.local';
                            _passwordController.text = const String.fromEnvironment(
                              'DEMO_USER_PASSWORD',
                              defaultValue: '',
                            );
                          });
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.apartment, size: 16),
                        label: const Text('Fill Demo Owner Email'),
                        onPressed: () {
                          setState(() {
                            _role = 'owner';
                            _emailController.text = 'owner.demo@pgfinder.local';
                            _passwordController.text = const String.fromEnvironment(
                              'DEMO_OWNER_PASSWORD',
                              defaultValue: '',
                            );
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RolePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.brandGradient : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : AppColors.secondaryText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.secondaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
