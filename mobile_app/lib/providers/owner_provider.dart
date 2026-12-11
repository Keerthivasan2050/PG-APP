import 'package:material_ui/material_ui.dart';
import '../models/pg_listing_model.dart';
import '../services/api_client.dart';
import '../services/pg_service.dart';

class OwnerProvider extends ChangeNotifier {
  final PgService _pgService;

  OwnerProvider(this._pgService);

  List<PgListing> _myPgs = [];
  int _selectedIndex = 0;
  int _selectedPgFavouriteCount = 0;
  bool _isLoading = false;
  bool _isUploading = false;
  double _uploadProgress = 0;
  bool _cancelUploadRequested = false;
  String? _error;

  List<PgListing> get myPgs => _myPgs;
  int get selectedIndex => _selectedIndex;
  PgListing? get primaryPg =>
      _myPgs.isNotEmpty ? _myPgs[_selectedIndex.clamp(0, _myPgs.length - 1)] : null;
  int get selectedPgFavouriteCount => _selectedPgFavouriteCount;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  String? get error => _error;

  void cancelUpload() {
    if (_isUploading) {
      _cancelUploadRequested = true;
      notifyListeners();
    }
  }

  void clearSessionData() {
    _myPgs = [];
    _selectedIndex = 0;
    _selectedPgFavouriteCount = 0;
    _isLoading = false;
    _isUploading = false;
    _error = null;
    notifyListeners();
  }

  Future<void> loadOwnerDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _myPgs = await _pgService.fetchOwnerPgs();
      if (_selectedIndex >= _myPgs.length) _selectedIndex = 0;
      if (_myPgs.isNotEmpty) {
        _selectedPgFavouriteCount = await _pgService
            .fetchOwnerPgFavouriteCount(_myPgs[_selectedIndex].id);
      }
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectPg(int index) async {
    if (index < 0 || index >= _myPgs.length) return;
    _selectedIndex = index;
    notifyListeners();
    await refreshFavouriteCount(_myPgs[index].id);
  }

  Future<void> refreshFavouriteCount(String pgId) async {
    try {
      _selectedPgFavouriteCount =
          await _pgService.fetchOwnerPgFavouriteCount(pgId);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updatePg(String pgId, Map<String, dynamic> updates) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final updated = await _pgService.updatePg(pgId, updates);
      final idx = _myPgs.indexWhere((p) => p.id == pgId);
      if (idx != -1) {
        _myPgs[idx] = updated;
      } else {
        _myPgs.insert(0, updated);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createPg(Map<String, dynamic> payload) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final created = await _pgService.createPg(payload);
      _myPgs.insert(0, created);
      _selectedIndex = 0;
      _selectedPgFavouriteCount = created.favouriteCount;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePg(String pgId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _pgService.deletePg(pgId);
      _myPgs.removeWhere((p) => p.id == pgId);
      if (_myPgs.isEmpty) {
        _selectedIndex = 0;
        _selectedPgFavouriteCount = 0;
      } else {
        if (_selectedIndex >= _myPgs.length) {
          _selectedIndex = _myPgs.length - 1;
        }
        _selectedPgFavouriteCount = await _pgService
            .fetchOwnerPgFavouriteCount(_myPgs[_selectedIndex].id);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<PgPhoto>> uploadImages(List<String> filePaths) async {
    _isUploading = true;
    _uploadProgress = 0;
    _cancelUploadRequested = false;
    _error = null;
    notifyListeners();
    try {
      final uploaded = await _pgService.uploadPgImages(
        filePaths,
        onProgress: (p) {
          _uploadProgress = p;
          notifyListeners();
        },
        isCancelled: () => _cancelUploadRequested,
      );
      return uploaded.map(PgPhoto.fromJson).toList();
    } on ApiException catch (e) {
      _error = e.message;
      return [];
    } catch (e) {
      _error = e.toString();
      return [];
    } finally {
      _isUploading = false;
      _uploadProgress = 0;
      _cancelUploadRequested = false;
      notifyListeners();
    }
  }

  Future<bool> deleteUploadedImage(String publicId) async {
    try {
      await _pgService.deleteUploadedImage(publicId);
      return true;
    } catch (_) {
      return false;
    }
  }
}
