import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/tamil_nadu_locations.dart';
import '../../models/pg_listing_model.dart';
import '../../providers/owner_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/pg_cached_image.dart';
import '../../widgets/tamil_nadu_location_picker.dart';

class OwnerEditPgScreen extends StatefulWidget {
  final PgListing? existingPg;
  final bool focusPhotos;

  const OwnerEditPgScreen({
    super.key,
    this.existingPg,
    this.focusPhotos = false,
  });

  @override
  State<OwnerEditPgScreen> createState() => _OwnerEditPgScreenState();
}

class _OwnerEditPgScreenState extends State<OwnerEditPgScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _streetCtrl;
  late final TextEditingController _localityCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _pincodeCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _minRentCtrl;
  late final TextEditingController _maxRentCtrl;
  late final TextEditingController _depositCtrl;
  late final TextEditingController _totalRoomsCtrl;
  late final TextEditingController _availableRoomsCtrl;
  late final TextEditingController _houseRulesCtrl;
  late final TextEditingController _latCtrl;
  late final TextEditingController _lngCtrl;

  String? _district;
  bool _detectingGps = false;
  late String _gender;
  late Set<String> _sharing;
  late Set<String> _roomTypes;
  late bool _foodAvailable;
  late bool _wifi;
  late bool _washingMachine;
  late bool _parking;
  late bool _powerBackup;
  late bool _cctv;
  late bool _housekeeping;
  late bool _waterPurifier;
  late bool _attachedBathroom;
  late bool _gym;
  late bool _studyRoom;
  late String _status;
  late List<PgPhoto> _photos;

  @override
  void initState() {
    super.initState();
    final pg = widget.existingPg;
    _nameCtrl = TextEditingController(text: pg?.pgName ?? '');
    _descCtrl = TextEditingController(text: pg?.description ?? '');
    _phoneCtrl = TextEditingController(text: pg?.businessPhone ?? '');
    _streetCtrl = TextEditingController(text: pg?.line1 ?? '');
    _localityCtrl = TextEditingController(text: pg?.locality ?? '');
    _cityCtrl = TextEditingController(text: pg?.city ?? '');
    _pincodeCtrl = TextEditingController(text: pg?.pincode ?? '');
    _addressCtrl = TextEditingController(text: pg?.fullAddress ?? '');
    _minRentCtrl = TextEditingController(text: (pg?.minRent ?? 7500).toString());
    _maxRentCtrl = TextEditingController(text: (pg?.maxRent ?? 13000).toString());
    _depositCtrl = TextEditingController(
      text: pg?.securityDeposit != null ? pg!.securityDeposit.toString() : '',
    );
    _totalRoomsCtrl = TextEditingController(
      text: pg?.totalRooms != null ? pg!.totalRooms.toString() : '',
    );
    _availableRoomsCtrl = TextEditingController(
      text: pg?.availableRooms != null ? pg!.availableRooms.toString() : '',
    );
    _houseRulesCtrl = TextEditingController(text: pg?.houseRules ?? '');
    _latCtrl = TextEditingController(
      text: pg != null ? pg.latitude.toStringAsFixed(6) : '',
    );
    _lngCtrl = TextEditingController(
      text: pg != null ? pg.longitude.toStringAsFixed(6) : '',
    );

    _district = TamilNaduLocations.normalizeDistrict(pg?.district) ??
        TamilNaduLocations.normalizeDistrict(pg?.city);
    _gender = pg?.genderCategory ?? 'Boys';
    _sharing = Set<String>.from(pg?.sharingTypes ?? ['Double', 'Triple']);
    _roomTypes = Set<String>.from(pg?.roomTypes ?? ['AC', 'Non-AC']);
    _foodAvailable = pg?.foodAvailable ?? true;
    _wifi = pg?.amenities.wifi ?? true;
    _washingMachine = pg?.amenities.washingMachine ?? true;
    _parking = pg?.amenities.parking ?? true;
    _powerBackup = pg?.amenities.powerBackup ?? true;
    _cctv = pg?.amenities.cctv ?? true;
    _housekeeping = pg?.amenities.housekeeping ?? true;
    _waterPurifier = pg?.amenities.waterPurifier ?? true;
    _attachedBathroom = pg?.amenities.attachedBathroom ?? false;
    _gym = pg?.amenities.gym ?? false;
    _studyRoom = pg?.amenities.studyRoom ?? false;
    _status = pg?.status ?? 'published';
    _photos = List<PgPhoto>.from(pg?.photos ?? []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _phoneCtrl.dispose();
    _streetCtrl.dispose();
    _localityCtrl.dispose();
    _cityCtrl.dispose();
    _pincodeCtrl.dispose();
    _addressCtrl.dispose();
    _minRentCtrl.dispose();
    _maxRentCtrl.dispose();
    _depositCtrl.dispose();
    _totalRoomsCtrl.dispose();
    _availableRoomsCtrl.dispose();
    _houseRulesCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTamilNaduLocation() async {
    final sel = await TamilNaduLocationPickerSheet.show(
      context,
      showRadiusSelector: false,
      showUseGpsButton: true,
      initialDistrict: _district,
      onUseCurrentGps: _useCurrentLocation,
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
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _detectingGps = true);
    final loc = await LocationService().detectCurrentLocation();
    if (!mounted) return;
    setState(() => _detectingGps = false);

    if (!loc.hasCoordinates) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.warningMessage ?? 'GPS unavailable right now. Enter or pick location manually.'),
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
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Updated coordinates: ${loc.label}'),
        backgroundColor: AppColors.emeraldGreen,
      ),
    );
  }

  Future<void> _uploadNewPhotos() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 80, maxWidth: 1440);
    if (picked.isEmpty || !mounted) return;

    final ownerProv = context.read<OwnerProvider>();
    final uploaded =
        await ownerProv.uploadImages(picked.map((e) => e.path).toList());
    if (!mounted) return;

    if (uploaded.isNotEmpty) {
      setState(() => _photos.addAll(uploaded));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uploaded ${uploaded.length} photo(s)')),
      );
    } else if (ownerProv.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ownerProv.error!),
          backgroundColor: AppColors.coralPink,
        ),
      );
    }
  }

  void _movePhoto(int idx, int delta) {
    final next = idx + delta;
    if (next < 0 || next >= _photos.length) return;
    setState(() {
      final item = _photos.removeAt(idx);
      _photos.insert(next, item);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sharing.isEmpty || _roomTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select sharing and room types')),
      );
      return;
    }

    final parsedLat = double.tryParse(_latCtrl.text.trim());
    final parsedLng = double.tryParse(_lngCtrl.text.trim());
    if (parsedLat == null || parsedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Set valid Latitude and Longitude via GPS or Tamil Nadu Location Search'),
        ),
      );
      return;
    }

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
      'pgName': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'businessContact': {'phone': _phoneCtrl.text.trim()},
      'line1': _streetCtrl.text.trim(),
      'locality': _localityCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'district': _district ?? '',
      'state': 'Tamil Nadu',
      'pincode': _pincodeCtrl.text.trim(),
      'pgAddress': composedAddress,
      'latitude': parsedLat,
      'longitude': parsedLng,
      'minRent': int.parse(_minRentCtrl.text.trim()),
      'maxRent': int.parse(_maxRentCtrl.text.trim()),
      'securityDeposit': _depositCtrl.text.trim().isNotEmpty
          ? int.parse(_depositCtrl.text.trim())
          : null,
      'totalRooms': _totalRoomsCtrl.text.trim().isNotEmpty
          ? int.parse(_totalRoomsCtrl.text.trim())
          : null,
      'availableRooms': _availableRoomsCtrl.text.trim().isNotEmpty
          ? int.parse(_availableRoomsCtrl.text.trim())
          : null,
      'houseRules': _houseRulesCtrl.text.trim(),
      'genderCategory': _gender,
      'sharingTypes': _sharing.toList(),
      'roomTypes': _roomTypes.toList(),
      'foodAvailable': _foodAvailable,
      'status': _status,
      'amenities': {
        'wifi': _wifi,
        'washingMachine': _washingMachine,
        'parking': _parking,
        'powerBackup': _powerBackup,
        'cctv': _cctv,
        'housekeeping': _housekeeping,
        'waterPurifier': _waterPurifier,
        'attachedBathroom': _attachedBathroom,
        'gym': _gym,
        'studyRoom': _studyRoom,
      },
      'photos': _photos
          .asMap()
          .entries
          .map((e) => {
                'url': e.value.url,
                'publicId': e.value.publicId,
                'caption': e.value.caption,
                'order': e.key,
              })
          .toList(),
    };

    final ownerProv = context.read<OwnerProvider>();
    final ok = widget.existingPg != null
        ? await ownerProv.updatePg(widget.existingPg!.id, payload)
        : await ownerProv.createPg(payload);

    if (!mounted) return;
    if (ok) {
      final pgProv = context.read<PgProvider>();
      pgProv.refreshNearbyPgs();
      pgProv.loadAllPgs(reset: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PG listing saved and live for users!'),
          backgroundColor: AppColors.emeraldGreen,
        ),
      );
      Navigator.pop(context);
    } else if (ownerProv.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ownerProv.error!),
          backgroundColor: AppColors.coralPink,
        ),
      );
    }
  }

  Future<void> _confirmAndDeletePg() async {
    final existing = widget.existingPg;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete PG Property?'),
        content: Text(
          'This will permanently remove "${existing.pgName}" and its listing details. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.coralPink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Property'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ownerProv = context.read<OwnerProvider>();
    final pgProv = context.read<PgProvider>();
    final ok = await ownerProv.deletePg(existing.id);
    if (!mounted) return;

    if (ok) {
      pgProv.refreshNearbyPgs();
      pgProv.loadAllPgs(reset: true);
      pgProv.loadFavourites();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PG listing deleted successfully.'),
          backgroundColor: AppColors.emeraldGreen,
        ),
      );
      Navigator.pop(context);
    } else if (ownerProv.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ownerProv.error!),
          backgroundColor: AppColors.coralPink,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownerProv = context.watch<OwnerProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingPg != null
            ? 'Edit PG & Manage Photos'
            : 'Publish New PG'),
        actions: [
          if (widget.existingPg != null)
            IconButton(
              tooltip: 'Delete PG Property',
              onPressed: ownerProv.isLoading ? null : _confirmAndDeletePg,
              icon: const Icon(Icons.delete_outline, color: AppColors.coralPink),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Photos Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Property Photos (${_photos.length})',
                    style: Theme.of(context).textTheme.titleLarge),
                ElevatedButton.icon(
                  onPressed: ownerProv.isUploading ? null : _uploadNewPhotos,
                  icon: ownerProv.isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(ownerProv.isUploading
                      ? '${(ownerProv.uploadProgress * 100).round()}%'
                      : 'Upload'),
                ),
              ],
            ),
            if (ownerProv.isUploading) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ownerProv.uploadProgress > 0
                            ? ownerProv.uploadProgress
                            : null,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: ownerProv.cancelUpload,
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (_photos.isNotEmpty)
              SizedBox(
                height: 126,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, idx) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: PgCachedImage(
                            imageUrl: _photos[idx].url,
                            width: 126,
                            height: 126,
                            decodeWidth: 320,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => setState(() => _photos.removeAt(idx)),
                            child: const CircleAvatar(
                              radius: 13,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close,
                                  size: 15, color: Colors.white),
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
                              if (idx < _photos.length - 1)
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
            const Divider(height: 28),

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'PG Name'),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              maxLength: 10,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Business Contact Phone (10 digits)',
                counterText: '',
              ),
              validator: (v) =>
                  (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                      ? 'Must be 10 digits'
                      : null,
            ),
            const SizedBox(height: 12),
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
                    onPressed: _detectingGps ? null : _useCurrentLocation,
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
            const SizedBox(height: 12),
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
              onChanged: (v) {
                if (v == null) return;
                final hq = TamilNaduLocations.forDistrict(v).firstOrNull;
                setState(() {
                  _district = v;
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
                    decoration: const InputDecoration(labelText: 'City / Town'),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _localityCtrl,
                    decoration: const InputDecoration(labelText: 'Locality / Area'),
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
                    decoration: const InputDecoration(labelText: 'Street Address'),
                  ),
                ),
                const SizedBox(width: 12),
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
                        (v != null &&
                                v.trim().isNotEmpty &&
                                !RegExp(r'^\d{6}$').hasMatch(v.trim()))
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
              decoration: const InputDecoration(labelText: 'Full PG Address'),
              validator: (v) =>
                  (v == null || v.trim().length < 5) ? 'Required' : null,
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
                      return (n == null || n < -90 || n > 90)
                          ? 'Invalid lat'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'Longitude'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      return (n == null || n < -180 || n > 180)
                          ? 'Invalid lng'
                          : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minRentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min Rent (₹)'),
                    validator: (v) =>
                        (int.tryParse(v ?? '') ?? 0) < 1000 ? 'Min ₹1,000' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maxRentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Rent (₹)'),
                    validator: (v) {
                      final maxV = int.tryParse(v ?? '') ?? 0;
                      final minV = int.tryParse(_minRentCtrl.text) ?? 0;
                      return maxV < minV ? 'Must be >= Min' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _depositCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Security Deposit (₹, optional)',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final d = int.tryParse(v.trim());
                      return (d == null || d < 0) ? 'Invalid' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _totalRoomsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total Rooms',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final t = int.tryParse(v.trim());
                      return (t == null || t < 0) ? 'Invalid' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _availableRoomsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Available',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final a = int.tryParse(v.trim());
                      if (a == null || a < 0) return 'Invalid';
                      final t = int.tryParse(_totalRoomsCtrl.text.trim());
                      if (t != null && a > t) return '> Total';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _houseRulesCtrl,
              maxLines: 2,
              maxLength: 600,
              decoration: const InputDecoration(
                labelText: 'House Rules (optional)',
                hintText: 'e.g. Curfew timings, visitor guidelines, quiet hours',
              ),
            ),
            const SizedBox(height: 14),
            Text('Gender Category',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Boys', 'Girls', 'Unisex'].map((g) {
                return ChoiceChip(
                  label: Text(g),
                  selected: _gender == g,
                  onSelected: (_) => setState(() => _gender = g),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text('Sharing Types',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Single', 'Double', 'Triple', 'Four Sharing']
                  .map((s) => FilterChip(
                        label: Text(s),
                        selected: _sharing.contains(s),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _sharing.add(s);
                          } else {
                            _sharing.remove(s);
                          }
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text('Room Types', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['AC', 'Non-AC']
                  .map((r) => FilterChip(
                        label: Text(r),
                        selected: _roomTypes.contains(r),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _roomTypes.add(r);
                          } else {
                            _roomTypes.remove(r);
                          }
                        }),
                      ))
                  .toList(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Food Included'),
              value: _foodAvailable,
              onChanged: (v) => setState(() => _foodAvailable = v),
            ),
            Text('Amenities', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Wi-Fi'),
                  selected: _wifi,
                  onSelected: (v) => setState(() => _wifi = v),
                ),
                FilterChip(
                  label: const Text('Washing Machine'),
                  selected: _washingMachine,
                  onSelected: (v) => setState(() => _washingMachine = v),
                ),
                FilterChip(
                  label: const Text('Parking'),
                  selected: _parking,
                  onSelected: (v) => setState(() => _parking = v),
                ),
                FilterChip(
                  label: const Text('Power Backup'),
                  selected: _powerBackup,
                  onSelected: (v) => setState(() => _powerBackup = v),
                ),
                FilterChip(
                  label: const Text('CCTV'),
                  selected: _cctv,
                  onSelected: (v) => setState(() => _cctv = v),
                ),
                FilterChip(
                  label: const Text('Housekeeping'),
                  selected: _housekeeping,
                  onSelected: (v) => setState(() => _housekeeping = v),
                ),
                FilterChip(
                  label: const Text('RO Water'),
                  selected: _waterPurifier,
                  onSelected: (v) => setState(() => _waterPurifier = v),
                ),
                FilterChip(
                  label: const Text('Attached Bath'),
                  selected: _attachedBathroom,
                  onSelected: (v) => setState(() => _attachedBathroom = v),
                ),
                FilterChip(
                  label: const Text('Gym'),
                  selected: _gym,
                  onSelected: (v) => setState(() => _gym = v),
                ),
                FilterChip(
                  label: const Text('Study Room'),
                  selected: _studyRoom,
                  onSelected: (v) => setState(() => _studyRoom = v),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Room Availability & Status',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Rooms Available (Live)'),
                  selected: _status == 'published',
                  onSelected: (_) => setState(() => _status = 'published'),
                ),
                ChoiceChip(
                  label: const Text('Full / Paused'),
                  selected: _status == 'paused',
                  onSelected: (_) => setState(() => _status = 'paused'),
                ),
                ChoiceChip(
                  label: const Text('Draft (Hidden)'),
                  selected: _status == 'draft',
                  onSelected: (_) => setState(() => _status = 'draft'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: 'Save PG Details',
              icon: Icons.save_rounded,
              isLoading: ownerProv.isLoading,
              onPressed: _save,
            ),
            if (widget.existingPg != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: ownerProv.isLoading ? null : _confirmAndDeletePg,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coralPink,
                  side: const BorderSide(color: AppColors.coralPink),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text(
                  'Delete PG Property',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
