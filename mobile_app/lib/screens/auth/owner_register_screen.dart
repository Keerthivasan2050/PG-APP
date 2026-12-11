import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/tamil_nadu_locations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/owner_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/account_actions_helper.dart';
import '../../widgets/auth_error_banner.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/tamil_nadu_location_picker.dart';
import '../owner/owner_shell.dart';

class OwnerRegisterScreen extends StatefulWidget {
  final bool completePropertySetupOnly;

  const OwnerRegisterScreen({
    super.key,
    this.completePropertySetupOnly = false,
  });

  @override
  State<OwnerRegisterScreen> createState() => _OwnerRegisterScreenState();
}

class _OwnerRegisterScreenState extends State<OwnerRegisterScreen> {
  final _step0Key = GlobalKey<FormState>();
  final _step1Key = GlobalKey<FormState>();

  int _step = 0;

  final _pgNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final _streetCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _minRentCtrl = TextEditingController(text: '7500');
  final _maxRentCtrl = TextEditingController(text: '13000');
  final _otherAmenitiesCtrl = TextEditingController();

  String? _district;
  bool _detectingGps = false;
  String _genderCategory = 'Boys';
  final Set<String> _sharingTypes = {'Double', 'Triple'};
  final Set<String> _roomTypes = {'AC', 'Non-AC'};
  bool _foodAvailable = true;

  bool _wifi = true;
  bool _washingMachine = true;
  bool _parking = true;
  bool _powerBackup = true;
  bool _cctv = true;
  bool _housekeeping = true;
  bool _waterPurifier = true;

  final List<XFile> _pickedImages = [];
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    if (widget.completePropertySetupOnly) {
      final user = context.read<AuthProvider>().user;
      if (user != null && user.name.isNotEmpty) {
        _ownerNameCtrl.text = user.name;
      }
    }
  }

  @override
  void dispose() {
    _pgNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _contactCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _streetCtrl.dispose();
    _localityCtrl.dispose();
    _cityCtrl.dispose();
    _pincodeCtrl.dispose();
    _addressCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _minRentCtrl.dispose();
    _maxRentCtrl.dispose();
    _otherAmenitiesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTamilNaduLocation() async {
    final sel = await TamilNaduLocationPickerSheet.show(
      context,
      showRadiusSelector: false,
      showUseGpsButton: true,
      initialDistrict: _district,
      onUseCurrentGps: _detectGps,
    );
    if (sel != null && mounted) {
      final loc = sel.location;
      setState(() {
        _district = loc.district;
        _cityCtrl.text = loc.city;
        _localityCtrl.text = loc.name;
        if (loc.pincode.isNotEmpty) _pincodeCtrl.text = loc.pincode;
        _latCtrl.text = loc.latitude.toStringAsFixed(6);
        _lngCtrl.text = loc.longitude.toStringAsFixed(6);
        if (_addressCtrl.text.trim().isEmpty) {
          _addressCtrl.text = [
            if (_streetCtrl.text.trim().isNotEmpty) _streetCtrl.text.trim(),
            loc.name,
            loc.city,
            '${loc.district}, Tamil Nadu ${loc.pincode}',
          ].join(', ');
        }
      });
    }
  }

  Future<void> _detectGps() async {
    setState(() => _detectingGps = true);
    final loc = await LocationService().detectCurrentLocation();
    if (!mounted) return;
    setState(() => _detectingGps = false);

    if (!loc.hasCoordinates) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.warningMessage ?? 'GPS unavailable right now. Please select or enter location manually.'),
          backgroundColor: AppColors.goldenAmber,
        ),
      );
      return;
    }

    setState(() {
      _latCtrl.text = loc.latitude!.toStringAsFixed(6);
      _lngCtrl.text = loc.longitude!.toStringAsFixed(6);
      if (loc.locality.isNotEmpty) _localityCtrl.text = loc.locality;
      if (loc.city.isNotEmpty) _cityCtrl.text = loc.city;
      final normDist = TamilNaduLocations.normalizeDistrict(loc.district);
      if (normDist != null) _district = normDist;
      if (loc.pincode.isNotEmpty) _pincodeCtrl.text = loc.pincode;
      if (_addressCtrl.text.trim().isEmpty) {
        _addressCtrl.text = [
          if (_streetCtrl.text.trim().isNotEmpty) _streetCtrl.text.trim(),
          if (loc.locality.isNotEmpty) loc.locality,
          if (loc.city.isNotEmpty) loc.city,
          if (loc.district.isNotEmpty) loc.district,
          'Tamil Nadu',
          if (loc.pincode.isNotEmpty) loc.pincode,
        ].join(', ');
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Location captured: ${loc.label}'),
        backgroundColor: AppColors.emeraldGreen,
      ),
    );
  }

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 80, maxWidth: 1440);
    if (picked.isNotEmpty) {
      setState(() {
        for (final file in picked) {
          if (_pickedImages.length < 8) {
            _pickedImages.add(file);
          }
        }
      });
    }
  }

  void _movePhoto(int index, int delta) {
    final newIdx = index + delta;
    if (newIdx < 0 || newIdx >= _pickedImages.length) return;
    setState(() {
      final item = _pickedImages.removeAt(index);
      _pickedImages.insert(newIdx, item);
    });
  }

  void _nextStep() {
    if (_step == 0) {
      if (!_step0Key.currentState!.validate()) return;
      context.read<AuthProvider>().clearError();
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (!_step1Key.currentState!.validate()) return;
      context.read<AuthProvider>().clearError();
      setState(() => _step = 2);
    }
  }

  Future<void> _submit() async {
    if (_sharingTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one sharing type')),
      );
      return;
    }
    if (_roomTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select AC and/or Non-AC room type')),
      );
      return;
    }

    final parsedLat = double.tryParse(_latCtrl.text.trim());
    final parsedLng = double.tryParse(_lngCtrl.text.trim());
    if (parsedLat == null || parsedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set property coordinates using GPS or Tamil Nadu Location Search'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final ownerProv = context.read<OwnerProvider>();

    List<Map<String, dynamic>> uploadedPhotos = [];
    if (_pickedImages.isNotEmpty) {
      final photos = await ownerProv
          .uploadImages(_pickedImages.map((f) => f.path).toList());
      if (!mounted) return;
      if (photos.isEmpty && ownerProv.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Photo upload failed: ${ownerProv.error}'),
            backgroundColor: AppColors.coralPink,
          ),
        );
        return;
      }
      uploadedPhotos = photos.map((p) => p.toJson()).toList();
    }

    final otherList = _otherAmenitiesCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final composedAddress = _addressCtrl.text.trim().isNotEmpty
        ? _addressCtrl.text.trim()
        : [
            _streetCtrl.text.trim(),
            _localityCtrl.text.trim(),
            _cityCtrl.text.trim(),
            _district ?? '',
            'Tamil Nadu',
            _pincodeCtrl.text.trim(),
          ].where((s) => s.isNotEmpty).join(', ');

    final payload = {
      'ownerName': _ownerNameCtrl.text.trim(),
      'pgName': _pgNameCtrl.text.trim(),
      'contactNumber': _contactCtrl.text.trim(),
      'email': _emailCtrl.text.trim().toLowerCase(),
      'password': _passwordCtrl.text,
      'line1': _streetCtrl.text.trim(),
      'locality': _localityCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'district': _district ?? '',
      'state': 'Tamil Nadu',
      'pincode': _pincodeCtrl.text.trim(),
      'pgAddress': composedAddress,
      'latitude': parsedLat,
      'longitude': parsedLng,
      'minRent': int.tryParse(_minRentCtrl.text.trim()) ?? 7500,
      'maxRent': int.tryParse(_maxRentCtrl.text.trim()) ?? 13000,
      'genderCategory': _genderCategory,
      'sharingTypes': _sharingTypes.toList(),
      'roomTypes': _roomTypes.toList(),
      'foodAvailable': _foodAvailable,
      'amenities': {
        'wifi': _wifi,
        'washingMachine': _washingMachine,
        'parking': _parking,
        'powerBackup': _powerBackup,
        'cctv': _cctv,
        'housekeeping': _housekeeping,
        'waterPurifier': _waterPurifier,
        'others': otherList,
      },
      'photos': uploadedPhotos,
    };

    if (widget.completePropertySetupOnly) {
      final created = await ownerProv.createPg({
        'pgName': _pgNameCtrl.text.trim(),
        'contactNumber': _contactCtrl.text.trim(),
        'businessContact': {'phone': _contactCtrl.text.trim()},
        'line1': _streetCtrl.text.trim(),
        'locality': _localityCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'district': _district ?? '',
        'state': 'Tamil Nadu',
        'pincode': _pincodeCtrl.text.trim(),
        'pgAddress': composedAddress,
        'latitude': parsedLat,
        'longitude': parsedLng,
        'minRent': int.tryParse(_minRentCtrl.text.trim()) ?? 7500,
        'maxRent': int.tryParse(_maxRentCtrl.text.trim()) ?? 13000,
        'genderCategory': _genderCategory,
        'sharingTypes': _sharingTypes.toList(),
        'roomTypes': _roomTypes.toList(),
        'foodAvailable': _foodAvailable,
        'amenities': {
          'wifi': _wifi,
          'washingMachine': _washingMachine,
          'parking': _parking,
          'powerBackup': _powerBackup,
          'cctv': _cctv,
          'housekeeping': _housekeeping,
          'waterPurifier': _waterPurifier,
          'others': otherList,
        },
        'photos': uploadedPhotos,
      });
      if (!mounted) return;
      if (created) {
        auth.markOwnerSetupComplete();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const OwnerShell()),
          (_) => false,
        );
      } else if (ownerProv.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ownerProv.error!),
            backgroundColor: AppColors.coralPink,
          ),
        );
      }
      return;
    }

    final created = await auth.registerOwner(payload);
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OwnerShell()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ownerProv = context.watch<OwnerProvider>();
    final stepTitles = [
      'PG & Owner Credentials',
      'Address, Map & Rent',
      'Facilities & Photos',
    ];

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) auth.clearError();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(widget.completePropertySetupOnly
            ? 'Complete PG Property Setup'
            : 'Register PG Property'),
        actions: [
          IconButton(
            tooltip: 'Server Settings',
            icon: const Icon(Icons.settings_ethernet_rounded),
            onPressed: () => ServerConfigDialog.show(context),
          ),
          if (widget.completePropertySetupOnly)
            IconButton(
              tooltip: 'Switch Account / Logout',
              icon: const Icon(Icons.logout),
              onPressed: () => performAppLogout(context),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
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
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 8,
                      backgroundColor:
                          AppColors.primaryIndigo.withValues(alpha: 0.14),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primaryIndigo),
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
                    _buildStep(),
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
                      label: _step == 2
                          ? (widget.completePropertySetupOnly
                              ? 'Publish PG & Open Dashboard'
                              : 'Publish PG & Register')
                          : 'Continue',
                      icon: _step == 2 ? Icons.publish : Icons.arrow_forward,
                      isLoading: auth.isLoading ||
                          ownerProv.isLoading ||
                          ownerProv.isUploading,
                      onPressed: (auth.isLoading ||
                              ownerProv.isLoading ||
                              ownerProv.isUploading)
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

  Widget _buildStep() {
    if (_step == 0) {
      return Form(
        key: _step0Key,
        child: Column(
          children: [
            if (widget.completePropertySetupOnly) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.emeraldGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Complete your mandatory PG property details below to open your Owner Dashboard.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            TextFormField(
              controller: _pgNameCtrl,
              decoration: const InputDecoration(
                labelText: 'PG / Hostel Name',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Enter PG name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _ownerNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Owner / Manager Name (Optional)',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _contactCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Business Contact Number (10 digits)',
                prefixIcon: Icon(Icons.phone_outlined),
                counterText: '',
              ),
              validator: (v) =>
                  (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                      ? 'Enter valid 10-digit contact number'
                      : null,
            ),
            if (!widget.completePropertySetupOnly) ...[
              const SizedBox(height: 14),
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
                    return 'Enter valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscurePass,
                decoration: InputDecoration(
                  labelText: 'Password (min 8 chars)',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePass
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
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
                controller: _confirmCtrl,
                obscureText: _obscurePass,
                decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                  prefixIcon: Icon(Icons.lock_reset_outlined),
                ),
                validator: (v) =>
                    v != _passwordCtrl.text ? 'Passwords do not match' : null,
              ),
            ],
          ],
        ),
      );
    }

    if (_step == 1) {
      return Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTamilNaduLocation,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Pick TN Location'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _detectingGps ? null : _detectGps,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.oceanBlue,
                      foregroundColor: Colors.white,
                    ),
                    icon: _detectingGps
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.my_location, size: 18),
                    label: const Text('Use Current Location'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _district,
              decoration: const InputDecoration(
                labelText: 'District (Tamil Nadu)',
                prefixIcon: Icon(Icons.map_outlined),
              ),
              items: tamilNaduDistricts
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Select district' : null,
              onChanged: (val) {
                if (val == null) return;
                final hq = TamilNaduLocations.forDistrict(val).firstOrNull;
                setState(() {
                  _district = val;
                  if (hq != null) {
                    if (_cityCtrl.text.trim().isEmpty) {
                      _cityCtrl.text = hq.city;
                    }
                    if (_latCtrl.text.trim().isEmpty) {
                      _latCtrl.text = hq.latitude.toStringAsFixed(6);
                      _lngCtrl.text = hq.longitude.toStringAsFixed(6);
                    }
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'City / Town',
                      prefixIcon: Icon(Icons.location_city_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _localityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Locality / Area',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _streetCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Street Address',
                      prefixIcon: Icon(Icons.signpost_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 3) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _pincodeCtrl,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'PIN Code',
                      counterText: '',
                    ),
                    validator: (v) =>
                        (v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim()))
                            ? '6 digits'
                            : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Full PG Address / Landmark (Optional)',
                prefixIcon: Icon(Icons.pin_drop_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'Latitude'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n < -90 || n > 90) {
                        return 'Valid lat required';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'Longitude'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n < -180 || n > 180) {
                        return 'Valid lng required';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minRentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Min Rent (₹)',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return (n == null || n < 1000) ? 'Min ₹1,000' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maxRentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max Rent (₹)',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: (v) {
                      final maxVal = int.tryParse(v ?? '');
                      final minVal = int.tryParse(_minRentCtrl.text) ?? 0;
                      if (maxVal == null || maxVal < minVal) {
                        return 'Must be >= Min Rent';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Gender Category',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: ['Boys', 'Girls', 'Unisex'].map((g) {
                return ChoiceChip(
                  label: Text(g),
                  selected: _genderCategory == g,
                  onSelected: (_) => setState(() => _genderCategory = g),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sharing Types', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Single', 'Double', 'Triple', 'Four Sharing', 'Dormitory']
              .map((s) {
            final selected = _sharingTypes.contains(s);
            return FilterChip(
              label: Text(s),
              selected: selected,
              onSelected: (v) => setState(() {
                if (v) {
                  _sharingTypes.add(s);
                } else {
                  _sharingTypes.remove(s);
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Text('Room Types', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['AC', 'Non-AC'].map((r) {
            final selected = _roomTypes.contains(r);
            return FilterChip(
              label: Text(r),
              selected: selected,
              onSelected: (v) => setState(() {
                if (v) {
                  _roomTypes.add(r);
                } else {
                  _roomTypes.remove(r);
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Food Availability'),
          subtitle: const Text('Include daily meals in PG accommodation'),
          value: _foodAvailable,
          onChanged: (v) => setState(() => _foodAvailable = v),
        ),
        const Divider(),
        Text('Amenities', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _amenityChip('Wi-Fi', _wifi, (v) => setState(() => _wifi = v)),
            _amenityChip('Washing Machine', _washingMachine,
                (v) => setState(() => _washingMachine = v)),
            _amenityChip(
                'Parking', _parking, (v) => setState(() => _parking = v)),
            _amenityChip('Power Backup', _powerBackup,
                (v) => setState(() => _powerBackup = v)),
            _amenityChip('CCTV', _cctv, (v) => setState(() => _cctv = v)),
            _amenityChip('Housekeeping', _housekeeping,
                (v) => setState(() => _housekeeping = v)),
            _amenityChip('RO Water', _waterPurifier,
                (v) => setState(() => _waterPurifier = v)),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _otherAmenitiesCtrl,
          decoration: const InputDecoration(
            labelText: 'Other Amenities (comma-separated)',
            hintText: 'Biometric Access, Gym, Study Lounge',
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('PG Photographs (${_pickedImages.length}/8)',
                style: Theme.of(context).textTheme.titleMedium),
            TextButton.icon(
              onPressed: _pickPhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Add Photos'),
            ),
          ],
        ),
        if (_pickedImages.isNotEmpty)
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _pickedImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(_pickedImages[idx].path),
                        width: 124,
                        height: 124,
                        cacheWidth: 320,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _pickedImages.removeAt(idx)),
                        child: const CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black54,
                          child:
                              Icon(Icons.close, size: 15, color: Colors.white),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      left: 4,
                      right: 4,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (idx > 0)
                            GestureDetector(
                              onTap: () => _movePhoto(idx, -1),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.chevron_left,
                                    size: 16, color: Colors.white),
                              ),
                            )
                          else
                            const SizedBox(width: 24),
                          if (idx < _pickedImages.length - 1)
                            GestureDetector(
                              onTap: () => _movePhoto(idx, 1),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.chevron_right,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _amenityChip(String label, bool val, ValueChanged<bool> onChanged) {
    return FilterChip(
      label: Text(label),
      selected: val,
      onSelected: onChanged,
    );
  }
}
