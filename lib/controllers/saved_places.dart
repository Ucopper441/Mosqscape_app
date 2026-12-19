import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';

class SavedScope extends InheritedNotifier<SavedPlaces> {
  const SavedScope({
    required SavedPlaces store,
    required super.child,
    super.key,
  }) : super(notifier: store);
  static SavedPlaces of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SavedScope>()!.notifier!;
}

/// Store snapshots so saved destinations remain readable without a catalogue.
/// Distance is intentionally excluded because it depends on the current GPS fix.
class SavedPlaces extends ChangeNotifier {
  static const _key = 'mosqscape.saved.v1';
  Map<String, DestinationModel> _items = {};
  bool _closed = false;
  bool loading = true;
  bool writing = false;
  bool unavailable = false;
  bool get busy => loading || writing;
  Iterable<DestinationModel> get items => _items.values;
  int get mosqueCount => items.whereType<MosqueModel>().length;
  int get attractionCount => _items.length - mosqueCount;

  static String _id(DestinationModel d) =>
      '${d is MosqueModel ? 'mosque' : 'place'}:${d.id ?? d.name}';
  bool contains(DestinationModel d) => _items.containsKey(_id(d));

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final records = prefs.getStringList(_key) ?? [];
      final restored = <String, DestinationModel>{};
      for (final raw in records) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final DestinationModel d = data['kind'] == 'mosque'
            ? MosqueModel.fromContent(data)
            : PlaceModel.fromContent(data);
        restored[_id(d)] = d;
      }
      _items = restored;
      unavailable = false;
    } catch (_) {
      unavailable = true;
    } finally {
      loading = false;
      if (!_closed) notifyListeners();
    }
  }

  Future<bool> setSaved(DestinationModel d, bool save) async {
    if (busy || unavailable || _closed) return false;
    if (contains(d) == save) return true;
    writing = true;
    notifyListeners();
    final next = {..._items};
    if (save) {
      next[_id(d)] = d;
    } else {
      next.remove(_id(d));
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setStringList(
        _key,
        next.values.map(_encode).toList(),
      );
      if (ok) _items = next;
      return ok;
    } catch (_) {
      return false;
    } finally {
      writing = false;
      if (!_closed) notifyListeners();
    }
  }

  static String _encode(DestinationModel d) => jsonEncode({
    'kind': d is MosqueModel ? 'mosque' : 'place',
    'id': d.id,
    'title': d.name,
    'description': d.description,
    'district': d.city,
    'state': d.state,
    'latitude': d.latitude,
    'longitude': d.longitude,
    'rating': d.rating,
    'image_url': d.imageUrl,
    if (d is PlaceModel) 'category': d.category,
    'extra_details': {
      if (d is PlaceModel) 'mosque_id': d.mosqueId,
      if (d is MosqueModel) ...{
        'address': d.address,
        'phone': d.phone,
        'email': d.email,
        'website': d.website,
        'year_built': d.yearBuilt,
        'capacity': d.capacity,
        'architecture': d.architecture,
        'uniqueness': d.uniqueness,
        'image_urls': d.imageUrls,
      },
    },
  });

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
