import 'package:flutter/foundation.dart';

import '../models/mosque_model.dart';
import '../services/mosque_service.dart';

/// Owns the search screen's data and filtering state.
///
/// Keeping this behaviour outside the screen makes the UI easier to reuse and
/// lets [MosqueService] remain responsible only for retrieving mosque data.
class MosqueSearchController extends ChangeNotifier {
  MosqueSearchController({MosqueService? mosqueService})
      : _mosqueService = mosqueService ?? MosqueService();

  final MosqueService _mosqueService;
  final List<MosqueModel> _allMosques = [];

  List<MosqueModel> _results = [];
  String _query = '';
  bool _isLoading = false;
  String? _errorMessage;

  List<MosqueModel> get results => List.unmodifiable(_results);
  String get query => _query;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasQuery => _query.trim().isNotEmpty;

  Future<void> loadMosques() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final mosques = await _mosqueService.fetchAllMosques();
      _allMosques
        ..clear()
        ..addAll(mosques);
      _applyFilter();
    } catch (_) {
      _errorMessage = 'We could not load mosques right now.';
      _results = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void search(String value) {
    _query = value;
    _applyFilter();
    notifyListeners();
  }

  void clear() => search('');

  void _applyFilter() {
    final normalizedQuery = _query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      _results = List.of(_allMosques);
      return;
    }

    _results = _allMosques.where((mosque) {
      final searchableText = [
        mosque.name,
        mosque.city ?? '',
        mosque.description ?? '',
      ].join(' ').toLowerCase();
      return searchableText.contains(normalizedQuery);
    }).toList();
  }
}
