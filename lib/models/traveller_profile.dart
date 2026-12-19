import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'destination_model.dart';
import 'mosque_model.dart';
import 'place_model.dart';

enum AgeGroup {
  unspecified('Prefer not to say'),
  youth('Under 18'),
  youngAdult('18–29'),
  adult('30–59'),
  senior('60+');

  const AgeGroup(this.label);
  final String label;
  DisplayMode get suggested => switch (this) {
    youth || youngAdult => DisplayMode.explore,
    senior => DisplayMode.comfort,
    _ => DisplayMode.standard,
  };
}

enum DisplayMode {
  automatic('Automatic', 'Use the suggestion for your age group'),
  explore('Explorer', 'Show interest shortcuts on the map'),
  standard('Standard', 'Keep the map clear and controls compact'),
  comfort('Comfort', 'Larger text, map pins and controls');

  const DisplayMode(this.label, this.description);
  final String label, description;
}

enum Interest {
  architecture(
    'Architecture',
    'architecture|architectural|seni bina|landmark|dome|kubah|bridge|jambatan|glass|kaca',
  ),
  history(
    'Heritage',
    'heritage|museum|muzium|warisan|historic|sejarah|tertua|tradisi|wood|kayu',
  ),
  outdoors(
    'Nature',
    'nature|park|taman|bukit|waterfall|forest|hutan|lagoon|lagun',
  ),
  coast(
    'Waterfront',
    'beach|jetty|pantai|jeti|river|sungai|sea\\b|laut|pulau|floating|terapung|muara',
  ),
  culture(
    'Arts & crafts',
    'craft|market|pasar|batik|seni|ukiran|culture|budaya',
  ),
  food(
    'Local food',
    'food|makan|market|pasar|restoran|cafe|kuliner|kulinar|restaurant',
  );

  const Interest(this.label, this.pattern);
  final String label, pattern;

  bool matches(DestinationModel item) {
    final text = [
      item.name,
      item.description,
      if (item is PlaceModel) item.category,
      if (item is MosqueModel) ...[item.architecture, item.uniqueness],
    ].whereType<String>().join(' ');
    return RegExp(pattern, caseSensitive: false).hasMatch(text);
  }
}

class TravellerProfile {
  const TravellerProfile({
    this.name = '',
    this.age = AgeGroup.unspecified,
    this.mode = DisplayMode.automatic,
    this.interests = const {},
  });
  final String name;
  final AgeGroup age;
  final DisplayMode mode;
  final Set<Interest> interests;
  DisplayMode get effective =>
      mode == DisplayMode.automatic ? age.suggested : mode;
  String get displayName => name.isEmpty ? 'Traveller' : name;

  // Stable groups keep ties in catalogue order. Call separately for each category.
  List<T> ranked<T extends DestinationModel>(Iterable<T> items) {
    if (interests.isEmpty) return items.toList();
    final groups = List.generate(interests.length + 1, (_) => <T>[]);
    for (final item in items) {
      groups[interests.where((i) => i.matches(item)).length].add(item);
    }
    return groups.reversed.expand((group) => group).toList();
  }

  static const key = 'mosqscape.profile.v1';
  static Future<TravellerProfile?> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(key);
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return TravellerProfile(
        name: data['name'] as String,
        age: AgeGroup.values.byName(data['age']),
        mode: DisplayMode.values.byName(data['mode']),
        interests: Interest.values
            .where((i) => (data['interests'] as List).contains(i.name))
            .toSet(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> save() async {
    try {
      return await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode({
          'name': name,
          'age': age.name,
          'mode': mode.name,
          'interests': interests.map((i) => i.name).toList(),
        }),
      );
    } catch (_) {
      return false;
    }
  }
}
