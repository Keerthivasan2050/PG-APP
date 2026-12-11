import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/account_actions_helper.dart';
import '../../widgets/server_config_dialog.dart';
import '../common/notifications_screen.dart';
import 'rent_calculator_screen.dart';
import 'smart_match_screen.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  void _openEditProfileSheet(BuildContext context) {
    if (context.read<AuthProvider>().user == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _EditUserProfileSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final user = auth.user;
    final lang = themeProv.language;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('profile', lang)),
        actions: [
          IconButton(
            tooltip: AppStrings.tr('edit_profile', lang),
            onPressed: () => _openEditProfileSheet(context),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Avatar Hero Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryIndigo,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${user.occupation.isNotEmpty ? user.occupation : 'Resident'} • ${user.gender}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Private Personal Details
          Card(
            child: Column(
              children: [
                _infoTile(Icons.phone_outlined, 'Phone', user.phone),
                const Divider(height: 1),
                _infoTile(
                  Icons.cake_outlined,
                  'Date of Birth',
                  user.dateOfBirth != null
                      ? DateFormat('dd MMM yyyy').format(user.dateOfBirth!)
                      : 'Not set',
                ),
                const Divider(height: 1),
                _infoTile(Icons.home_outlined, 'Address', user.address),
                const Divider(height: 1),
                if (user.occupation == 'Studying')
                  _infoTile(
                    Icons.school_outlined,
                    'Education',
                    _formatEducationSummary(user.educationDetails),
                  )
                else if (user.occupation == 'Employee')
                  _infoTile(
                    Icons.work_outline,
                    'Employment',
                    '${user.employmentDetails.companyName} (${user.employmentDetails.yearsOfExperience} yrs)',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Tools
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.auto_awesome,
                      color: AppColors.royalPurple),
                  title: Text(AppStrings.tr('smart_match', lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SmartMatchScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calculate_outlined,
                      color: AppColors.oceanBlue),
                  title: Text(AppStrings.tr('rent_calculator', lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RentCalculatorScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined,
                      color: AppColors.goldenAmber),
                  title: Text(AppStrings.tr('notifications', lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Settings: Notifications, Theme, Language, Privacy
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Daily 8:00 AM Quote Alerts'),
                  value: user.preferences.dailyQuoteEnabled,
                  onChanged: (v) async {
                    await NotificationService.instance
                        .scheduleDaily8AmQuote(enabled: v);
                    await auth.updateProfile({
                      'preferences': {'dailyQuoteEnabled': v},
                    });
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: Text(AppStrings.tr('dark_mode', lang)),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeProv.themeMode,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                          value: ThemeMode.system, child: Text('System')),
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text('Light')),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text('Dark')),
                    ],
                    onChanged: (m) {
                      if (m != null) themeProv.setThemeMode(m);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.translate_rounded),
                  title: Text(AppStrings.tr('language', lang)),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('EN')),
                      ButtonSegment(value: 'ta', label: Text('தமிழ்')),
                    ],
                    selected: {lang},
                    onSelectionChanged: (s) =>
                        themeProv.setLanguage(s.first),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Location Personalisation'),
                  subtitle: const Text(
                      'Personalise nearby PG discovery; personal PII is never shared with PG owners'),
                  value: user.allowLocationPersonalisation,
                  onChanged: (v) => auth.updateProfile({
                    'privacySettings': {'allowLocationPersonalisation': v},
                  }),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_ethernet_rounded),
                  title: const Text('Server & Connectivity'),
                  subtitle: Text(
                    AppConfig.apiBaseUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final changed = await ServerConfigDialog.show(context);
                    if (changed && context.mounted) {
                      final pgProv = context.read<PgProvider>();
                      pgProv.initializeHome(
                        detectLocation: false,
                        forceRefresh: true,
                      );
                      pgProv.loadFavourites(forceRefresh: true);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.help_outline_rounded),
                  title: const Text('About PG App & Support'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAboutPgAppDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: () => performAppLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.coralPink,
              side: const BorderSide(color: AppColors.coralPink),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.logout),
            label: Text(
              AppStrings.tr('logout', lang),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: auth.isLoading ? null : () => confirmAndDeleteAccount(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.coralPink),
            icon: const Icon(Icons.delete_forever_outlined, size: 18),
            label: const Text('Delete Account'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryIndigo),
      title: Text(title, style: const TextStyle(fontSize: 12.5)),
      subtitle: Text(
        value.isNotEmpty ? value : 'Not provided',
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    );
  }

  String _formatEducationSummary(EducationDetails ed) {
    final parts = <String>[
      if (ed.course.trim().isNotEmpty) ed.course.trim(),
      if (ed.institution.trim().isNotEmpty) ed.institution.trim(),
    ];
    final yr = ed.yearOfStudy.trim();
    if (parts.isEmpty) return yr;
    final joined = parts.join(' • ');
    return yr.isNotEmpty ? '$joined ($yr)' : joined;
  }
}

class _EditUserProfileSheet extends StatefulWidget {
  const _EditUserProfileSheet();

  @override
  State<_EditUserProfileSheet> createState() => _EditUserProfileSheetState();
}

class _EditUserProfileSheetState extends State<_EditUserProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _instCtrl;
  late final TextEditingController _courseCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _expCtrl;
  String _occupation = '';

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _occupation = user?.occupation ?? '';
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    _addressCtrl = TextEditingController(text: user?.address ?? '');
    _instCtrl =
        TextEditingController(text: user?.educationDetails.institution ?? '');
    _courseCtrl =
        TextEditingController(text: user?.educationDetails.course ?? '');
    _yearCtrl =
        TextEditingController(text: user?.educationDetails.yearOfStudy ?? '');
    _companyCtrl =
        TextEditingController(text: user?.employmentDetails.companyName ?? '');
    _expCtrl = TextEditingController(
        text: (user?.employmentDetails.yearsOfExperience ?? 0).toString());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _instCtrl.dispose();
    _courseCtrl.dispose();
    _yearCtrl.dispose();
    _companyCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Profile',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                maxLength: 10,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number (10 digits)',
                  counterText: '',
                ),
                validator: (v) =>
                    (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                        ? 'Enter 10 digits'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (v) =>
                    (v == null || v.trim().length < 4) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              if (_occupation == 'Studying') ...[
                TextFormField(
                  controller: _instCtrl,
                  decoration:
                      const InputDecoration(labelText: 'School / College'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _courseCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Course / Degree'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _yearCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Year of Study'),
                ),
              ] else if (_occupation == 'Employee') ...[
                TextFormField(
                  controller: _companyCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Company Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _expCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Years of Experience'),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final nav = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await auth.updateProfile({
                      'name': _nameCtrl.text.trim(),
                      'phone': _phoneCtrl.text.trim(),
                      'address': _addressCtrl.text.trim(),
                      if (_occupation == 'Studying')
                        'educationDetails': {
                          'institution': _instCtrl.text.trim(),
                          'course': _courseCtrl.text.trim(),
                          'yearOfStudy': _yearCtrl.text.trim(),
                        },
                      if (_occupation == 'Employee')
                        'employmentDetails': {
                          'companyName': _companyCtrl.text.trim(),
                          'yearsOfExperience':
                              double.tryParse(_expCtrl.text.trim()) ?? 0,
                        },
                    });
                    if (nav.mounted) nav.pop();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? 'Profile saved to MongoDB'
                            : (auth.error ?? 'Update failed')),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryIndigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
