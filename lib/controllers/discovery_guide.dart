import '../services/nearby_places.dart';
import '../config/ai_config.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../models/traveller_profile.dart';
import '../services/voice_ai_agent_service.dart';

class GuideReply {
  const GuideReply(
    this.text, {
    this.cards = const [],
    this.foodSearch,
    this.local = false,
  });
  final String text;
  final List<DestinationModel> cards;
  final MosqueModel? foodSearch;
  final bool local;
}

typedef GuideTurn = ({String question, GuideReply reply, MosqueModel? anchor});

class DiscoveryGuide {
  DiscoveryGuide({this.mosque, VoiceAiAgentService? agent})
    : _agent = agent ?? (AiConfig.isConfigured ? VoiceAiAgentService() : null);
  final VoiceAiAgentService? _agent;
  final history = <GuideTurn>[];
  MosqueModel? mosque;
  bool get online => _agent != null;

  void clear() {
    history.clear();
    mosque = null;
  }

  void select(MosqueModel item) {
    if (mosque?.id != item.id) history.clear();
    mosque = item;
  }

  static final _food = RegExp(
    r'\b(halal|food|eat|restaurant|restaurants|dining|lunch|dinner|breakfast|makan|makanan|restoran|sarapan)\b',
  );
  static final _places = RegExp(
    r'\b(attractions?|places?|visit nearby|sights?|things to do|what else|nearby attractions|tarikan|tempat|melawat|sekitar)\b',
  );
  static final _gps = RegExp(
    r'\b(near me|my location|current location|closest|nearest|lokasi saya|terdekat|dekat saya)\b',
  );
  static final _newMosque = RegExp(
    r'\b(another|different|next|lain|seterusnya)\b',
  );
  static final _ignore = RegExp(
    r'\b(a|an|the|and|any|i|me|to|in|at|of|for|around|near|you|can|could|would|please|like|want|show|find|recommend|suggest|visit|mosques?|masjid|malaysia|what|is|are|best|top|beautiful|some|my|nearest|closest|nearby|current|location|another|different|next|saya|di|cari|carikan|dekat|terdekat|lokasi|lain|seterusnya|yang|tolong|boleh|cadangkan|sebuah|menarik|sekitar)\b',
  );

  static bool needsGps(String input) =>
      _gps.hasMatch(input.toLowerCase()) ||
      RegExp(
        r'\b(nearby (mosques?|masjid)|(mosques?|masjid) nearby)\b',
      ).hasMatch(input.toLowerCase());
  static bool isFood(String input) => _food.hasMatch(input.toLowerCase());
  static String _clean(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<GuideReply> answer(
    String input, {
    required List<MosqueModel> mosques,
    required List<PlaceModel> attractions,
    required TravellerProfile profile,
    required Future<List<PlaceModel>> Function() foods,
    Future<List<MosqueModel>> Function()? locate,
  }) async {
    final q = _clean(input);
    final current = mosque;
    final food = isFood(q);
    final nearby =
        _places.hasMatch(q) || q == 'nearby' || q == 'what is nearby';
    final another = _newMosque.hasMatch(q);
    final explicitMosque = RegExp(r'\b(mosques?|masjid)\b').hasMatch(q);
    final named = mosques
        .where((m) => _clean(m.name).isNotEmpty && q.contains(_clean(m.name)))
        .firstOrNull;
    if (current != null &&
        !another &&
        (named == null || named.id == current.id) &&
        (food || nearby) &&
        (!explicitMosque ||
            q.contains('this mosque') ||
            q.contains('masjid ini') ||
            named != null)) {
      if (food) {
        final data = await foods();
        final picks = NearbyPlaces.halal(current, [
          ...data,
          ...attractions,
        ]).take(3).toList();
        return GuideReply(
          picks.isEmpty
              ? 'No listings marked halal near ${current.name}. You can search Maps and check certification with the restaurant.'
              : 'These listings near ${current.name} are marked halal. Check current certification before visiting.',
          cards: picks,
          foodSearch: current,
        );
      }
      final candidates = NearbyPlaces.attractions(current, attractions);
      final picks = profile.ranked(candidates).take(3).toList();
      return GuideReply(
        picks.isEmpty
            ? 'I found no nearby attractions listed for ${current.name}. Try another mosque.'
            : 'Here are places to explore near ${current.name}.',
        cards: picks,
      );
    }
    if (current != null &&
        !another &&
        !needsGps(q) &&
        RegExp(
          r'\b(details?|more|history|about|architecture|sejarah|maklumat)\b',
        ).hasMatch(q) &&
        (!explicitMosque ||
            q == 'mosque details' ||
            q.contains('this mosque'))) {
      final info =
          current.description ?? current.uniqueness ?? current.architecture;
      return GuideReply(
        info ??
            'Open ${current.name} to see the available details and directions.',
        cards: [current],
      );
    }
    final gps = needsGps(q);
    var pool = profile.ranked(mosques);
    if (gps) {
      if (locate == null) {
        return const GuideReply('Open the map to search using your location.');
      }
      pool = await locate();
      if (pool.isEmpty) {
        return const GuideReply(
          'I couldn’t find a mosque using your location. Check location access or type a city or mosque name.',
        );
      }
    }
    if (another && current != null) {
      pool = pool.where((m) => m.id != current.id).toList();
    }
    MosqueModel? pick;
    bool local = false;
    if (named != null && !another) pick = named;
    if (pick == null && !gps && _agent != null && pool.isNotEmpty) {
      try {
        final decision = await _agent
            .analyzePreferences(
              textPrompt: input,
              allMosques: pool,
              allAttractions: attractions,
              previousPreferenceSummary: current == null
                  ? null
                  : 'Selected mosque: ${current.name}',
            )
            .timeout(const Duration(seconds: 15));
        for (final id in [
          decision.topChoiceId,
          ...decision.mosqueIds,
          ...decision.highlightedIds,
        ]) {
          pick = pool
              .where(
                (m) =>
                    m.id.toString() == id &&
                    (decision.selectedState == null ||
                        m.state?.toLowerCase() ==
                            decision.selectedState!.toLowerCase()),
              )
              .firstOrNull;
          if (pick != null) break;
        }
        local = pick == null;
      } catch (_) {
        local = true;
      }
    }
    if (pick == null) {
      var terms = q;
      if (food || nearby) {
        final area = RegExp(
          r'\b(?:in|near|di|around|dekat) (.+)$',
        ).firstMatch(q)?.group(1);
        terms = area ?? '';
      }
      final words = terms
          .replaceAll(_ignore, ' ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();
      pick = pool.where((m) {
        final haystack = _clean(
          [
            m.name,
            m.state,
            m.city,
            m.address,
            m.architecture,
            m.description,
            m.uniqueness,
          ].whereType<String>().join(' '),
        );
        return words.every(haystack.contains);
      }).firstOrNull;
    }
    if (pick == null) {
      return GuideReply(
        another
            ? 'No other matching mosque is listed. Try another city.'
            : 'No matching mosque in this catalogue. Try a mosque name or city, or ask me to recommend a mosque.',
        local: local,
      );
    }
    mosque = pick;
    final distance = pick.distanceMeters;
    final detail = gps && distance != null
        ? ' · ${(distance / 1000).toStringAsFixed(1)} km away'
        : '';
    return GuideReply(
      'Start with ${pick.name}$detail. ${food
          ? 'Ask for halal food near this mosque next.'
          : nearby
          ? 'Ask for nearby attractions next.'
          : 'You can open its details or explore nearby.'}',
      cards: [pick],
      local: local,
    );
  }
}
