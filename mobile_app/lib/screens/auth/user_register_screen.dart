import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/gradient_button.dart';
import '../user/user_shell.dart';

class UserRegisterScreen extends StatefulWidget {
  const UserRegisterScreen({super.key});

  @override
  State<UserRegisterScreen> createState() => _UserRegisterScreenState();
}

class _UserRegisterScreenState extends State<UserRegisterScreen> {
  final _step0Key = GlobalKey<FormState>();
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  int _step = 0;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  // Studying conditional fields
  final _institutionCtrl = TextEditingController();
  final _courseCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();

  // Employee conditional fields
  final _companyCtrl = TextEditingController();
  final _expCtrl = TextEditingController();

  DateTime? _dob;
  String _gender = 'Male';
  String _occupation = 'Studying';
  bool _obscurePass = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _addressCtrl.dispose();
    _institutionCtrl.dispose();
    _courseCtrl.dispose();
    _yearCtrl.dispose();
    _companyCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 21, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year - 12, now.month, now.day),
    );
    if (picked != null) {
      setState(() => _dob = picked);
    }
  }

  void _nextStep() {
    if (_step == 0) {
      if (!_step0Key.currentState!.validate()) return;
      if (_dob == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your date of birth')),
        );
        return;
      }
      context.read<AuthProvider>().clearError();
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (!_step1Key.currentState!.validate()) return;
      context.read<AuthProvider>().clearError();
      setState(() => _step = 2);
    }
  }

  Future<void> _submit() async {
    if (!_step2Key.currentState!.validate()) return;

    final payload = {
      'name': _nameCtrl.text.trim(),
      'dateOfBirth': _dob!.toIso8601String(),
      'email': _emailCtrl.text.trim().toLowerCase(),
      'password': _passwordCtrl.text,
      'address': _addressCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'gender': _gender,
      'occupation': _occupation,
      if (_occupation == 'Studying')
        'educationDetails': {
          'institution': _institutionCtrl.text.trim(),
          'course': _courseCtrl.text.trim(),
          'yearOfStudy': _yearCtrl.text.trim(),
        },
      if (_occupation == 'Employee')
        'employmentDetails': {
          'companyName': _companyCtrl.text.trim(),
          'yearsOfExperience': double.tryParse(_expCtrl.text.trim()) ?? 0,
        },
    };

    final auth = context.read<AuthProvider>();
    final ok = await auth.registerUser(payload);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const UserShell()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final stepTitles = [
      'Personal Details',
      'Account & Address',
      'Occupation Info',
    ];

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) auth.clearError();
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Create User Account'),
        actions: [
          IconButton(
            tooltip: 'Server Settings',
            icon: const Icon(Icons.settings_ethernet_rounded),
            onPressed: () => ServerConfigDialog.show(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Animated Multi-Step Progress Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Step ${_step + 1} of 3: ${stepTitles[_step]}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${((_step + 1) / 3 * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.primaryIndigo,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.33, end: (_step + 1) / 3),
                      duration: const Duration(milliseconds: 300),
                      builder: (_, val, _) => LinearProgressIndicator(
                        value: val,
                        minHeight: 8,
                        backgroundColor:
                            AppColors.primaryIndigo.withValues(alpha: 0.14),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primaryIndigo),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (auth.error != null)
                      AuthErrorBanner(
                        message: auth.error!,
                        onDismiss: auth.clearError,
                      ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: _buildCurrentStep(),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step -= 1),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: GradientButton(
                      label: _step == 2 ? 'Create Account' : 'Continue',
                      icon: _step == 2 ? Icons.check_circle : Icons.arrow_forward,
                      isLoading: auth.isLoading,
                      onPressed: auth.isLoading
                          ? null
                          : (_step == 2 ? _submit : _nextStep),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildCurrentStep() {
    if (_step == 0) {
      return Form(
        key: _step0Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDob,
              borderRadius: BorderRadius.circular(16),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date of Birth',
                  prefixIcon: Icon(Icons.cake_outlined),
                ),
                child: Text(
                  _dob == null
                      ? 'Tap to pick date of birth'
                      : DateFormat('dd MMM yyyy').format(_dob!),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Phone Number (10 digits)',
                prefixIcon: Icon(Icons.phone_outlined),
                counterText: '',
              ),
              validator: (v) {
                if (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                  return 'Phone number must be exactly 10 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Text('Gender', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: ['Male', 'Female', 'Other'].map((g) {
                return ChoiceChip(
                  label: Text(g),
                  selected: _gender == g,
                  onSelected: (_) => setState(() => _gender = g),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    if (_step == 1) {
      return Form(
        key: _step1Key,
        child: Column(
          children: [
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                final email = (v ?? '').trim().toLowerCase();
                if (email.isEmpty ||
                    !RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9\-]+(?:\.[a-zA-Z0-9\-]+)*\.[a-zA-Z]{2,}$')
                        .hasMatch(email)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscurePass,
              decoration: InputDecoration(
                labelText: 'Password (min 8 characters)',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePass
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                ),
              ),
              validator: (v) => (v == null || v.length < 8)
                  ? 'Password must be at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _obscurePass,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: Icon(Icons.lock_reset_outlined),
              ),
              validator: (v) =>
                  v != _passwordCtrl.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Residential Address',
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) => (v == null || v.trim().length < 4)
                  ? 'Please enter your address'
                  : null,
            ),
          ],
        ),
      );
    }

    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current Occupation',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: ['Studying', 'Employee'].map((occ) {
              final selected = _occupation == occ;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: occ == 'Studying' ? 10 : 0),
                  child: InkWell(
                    onTap: () => setState(() => _occupation = occ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: selected ? AppColors.brandGradient : null,
                        color: selected
                            ? null
                            : AppColors.primaryIndigo.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            occ == 'Studying'
                                ? Icons.school_outlined
                                : Icons.work_outline,
                            color: selected
                                ? Colors.white
                                : AppColors.primaryIndigo,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            occ,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.primaryIndigo,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Conditional fields dynamically displayed
          if (_occupation == 'Studying') ...[
            TextFormField(
              controller: _institutionCtrl,
              decoration: const InputDecoration(
                labelText: 'School / College Name',
                prefixIcon: Icon(Icons.account_balance_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'School or college name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _courseCtrl,
              decoration: const InputDecoration(
                labelText: 'Course / Degree',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Course or degree is required'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _yearCtrl,
              decoration: const InputDecoration(
                labelText: 'Year of Study (e.g. 2nd Year)',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Year of study is required'
                  : null,
            ),
          ] else ...[
            TextFormField(
              controller: _companyCtrl,
              decoration: const InputDecoration(
                labelText: 'Company Name',
                prefixIcon: Icon(Icons.business_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Company name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _expCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Years of Experience',
                prefixIcon: Icon(Icons.timeline_outlined),
              ),
              validator: (v) {
                final parsed = double.tryParse(v ?? '');
                if (parsed == null || parsed < 0) {
                  return 'Enter valid years of experience (0 or more)';
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }
}
