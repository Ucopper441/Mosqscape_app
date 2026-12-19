import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'destination_model.dart';
import 'mosque_model.dart';
import 'place_model.dart';

enum AgeGroup {
  unspecified('Prefer not to say'),
  youth('Under 18'),
  youngAdult('18–24'),
  adult('25–54'),
  senior('55 or older');

  const AgeGroup(this.label);
  final String label;
  DisplayMode get suggested => switch (this) {
    youth || youngAdult => DisplayMode.explore,
    senior => DisplayMode.comfort,
    _ => DisplayMode.standard,
  };
}

/// Maps directly to Figma's 3 Adaptive Home layouts:
/// - [explore] -> Immersive (more room for photos)
/// - [standard] -> Standard (search with helpful hints)
/// - [comfort] -> Easy (larger, separate buttons)
enum DisplayMode {
  automatic('Automatic', 'Use the suggestion for your age group'),
  explore('Immersive', 'More room for photos'),
  standard('Standard', 'Search with helpful hints'),
  comfort('Easy', 'Larger, separate buttons');

  const DisplayMode(this.label, this.description);
  final String label, description;
}

enum Interest {
  architecture(
    'Architecture',
    'architecture|architectural|seni bina|landmark|dome|kubah|bridge|jambatan|glass|kaca|heritage|shophouse',
  ),
  history(
    'Mosques',
    'mosque|masjid|heritage|museum|muzium|warisan|historic|sejarah|tertua|tradisi|wood|kayu',
  ),
  outdoors(
    'Mountains',
    'mountain|mount|kinabalu|hill|bukit|ridge|nature|park|taman|waterfall|forest|hutan|lagoon|lagun|lookout',
  ),
  coast(
    'Waterfront',
    'beach|jetty|pantai|jeti|river|sungai|sea\\b|laut|pulau|floating|terapung|muara|selat',
  ),
  culture(
    'Wildlife',
    'wildlife|orangutan|sepilok|zoo|farm|dairy|craft|market|pasar|batik|seni|ukiran|culture|budaya',
  ),
  food(
    'Local food',
    'food|makan|market|pasar|restoran|cafe|kuliner|kulinar|restaurant',
  );

  const Interest(this.label, this.pattern);
  final String label, pattern;

  /// The 4 primary photo cards featured in the Figma onboarding & profile.
  static const featured = [history, outdoors, architecture, culture];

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
    this.location = 'Kuala Terengganu',
    this.email = '',
    this.isGuest = true,
  });

  final String name;
  final AgeGroup age;
  final DisplayMode mode;
  final Set<Interest> interests;
  final String location;
  final String email;
  final bool isGuest;

  DisplayMode get effective =>
      mode == DisplayMode.automatic ? age.suggested : mode;
  String get displayName => name.isEmpty ? 'Traveller' : name;

  TravellerProfile copyWith({
    String? name,
    AgeGroup? age,
    DisplayMode? mode,
    Set<Interest>? interests,
    String? location,
    String? email,
    bool? isGuest,
  }) => TravellerProfile(
    name: name ?? this.name,
    age: age ?? this.age,
    mode: mode ?? this.mode,
    interests: interests ?? this.interests,
    location: location ?? this.location,
    email: email ?? this.email,
    isGuest: isGuest ?? this.isGuest,
  );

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
        name: (data['name'] as String?) ?? '',
        age: AgeGroup.values.firstWhere(
          (a) => a.name == data['age'],
          orElse: () => AgeGroup.unspecified,
        ),
        mode: DisplayMode.values.firstWhere(
          (m) => m.name == data['mode'],
          orElse: () => DisplayMode.automatic,
        ),
        interests: Interest.values
            .where((i) => ((data['interests'] as List?) ?? const []).contains(i.name))
            .toSet(),
        location: (data['location'] as String?) ?? 'Kuala Terengganu',
        email: (data['email'] as String?) ?? '',
        isGuest: (data['isGuest'] as bool?) ?? true,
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
          'location': location,
          'email': email,
          'isGuest': isGuest,
        }),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is TravellerProfile &&
      name == other.name &&
      age == other.age &&
      mode == other.mode &&
      location == other.location &&
      email == other.email &&
      isGuest == other.isGuest &&
      interests.length == other.interests.length &&
      interests.containsAll(other.interests);

  @override
  int get hashCode =>
      Object.hash(name, age, mode, location, email, isGuest, Object.hashAllUnordered(interests));
}
