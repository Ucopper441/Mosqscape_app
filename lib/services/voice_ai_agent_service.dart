import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/ai_config.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';

enum UiCardLayoutMode { carousel, grid, compact }

class AiUiDecision {
  const AiUiDecision({
    required this.transcript,
    required this.assistantMessage,
    required this.preferenceSummary,
    this.topChoiceId,
    this.topChoiceReason,
    this.selectedState,
    this.useNearby5km = false,
    this.useCurrentLocation = false,
    this.layoutMode = UiCardLayoutMode.carousel,
    this.mosqueSectionTitle = 'Mosque Near You',
    this.placeSectionTitle = 'Places To Go Near the Mosque',
    this.mosqueIds = const [],
    this.attractionIds = const [],
    this.highlightedIds = const [],
    this.cardBadges = const {},
    this.openDestinationId,
  });

  final String transcript;
  final String assistantMessage;
  final String preferenceSummary;
  final String? topChoiceId;
  final String? topChoiceReason;
  final String? selectedState;
  final bool useNearby5km;
  final bool useCurrentLocation;
  final UiCardLayoutMode layoutMode;
  final String mosqueSectionTitle;
  final String placeSectionTitle;
  final List<String> mosqueIds;
  final List<String> attractionIds;
  final List<String> highlightedIds;
  final Map<String, String> cardBadges;
  final String? openDestinationId;

  AiUiDecision withMosqueFirst(String id, String message) => AiUiDecision(
    transcript: transcript,
    assistantMessage: message,
    preferenceSummary: preferenceSummary,
    topChoiceId: id,
    selectedState: selectedState,
    useNearby5km: useNearby5km,
    useCurrentLocation: useCurrentLocation,
    layoutMode: layoutMode,
    mosqueSectionTitle: mosqueSectionTitle,
    placeSectionTitle: placeSectionTitle,
    mosqueIds: [id, ...mosqueIds.where((item) => item != id)],
    attractionIds: attractionIds,
    highlightedIds: [
      id,
      ...highlightedIds.where((item) => item != id && item != topChoiceId),
    ],
    cardBadges: {...cardBadges}..remove(topChoiceId),
    openDestinationId: openDestinationId,
  );

  factory AiUiDecision.fromJson(Map<String, dynamic> json) {
    final layoutRaw = json['layout_mode']?.toString().toLowerCase().trim();
    final layout = switch (layoutRaw) {
      'grid' => UiCardLayoutMode.grid,
      'compact' => UiCardLayoutMode.compact,
      _ => UiCardLayoutMode.carousel,
    };

    final rawBadges = json['card_badges'];
    final badges = <String, String>{};
    if (rawBadges is Map) {
      for (final entry in rawBadges.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value?.toString().trim() ?? '';
        if (key.isNotEmpty && value.isNotEmpty) {
          badges[key] = value;
        }
      }
    }

    List<String> parseIdList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
      }
      return const [];
    }

    final stateRaw = json['selected_state']?.toString().trim();
    final topIdRaw = json['top_choice_id']?.toString().trim();
    final topReasonRaw = json['top_choice_reason']?.toString().trim();

    return AiUiDecision(
      transcript: json['transcript']?.toString().trim() ?? '',
      assistantMessage:
          json['assistant_message']?.toString().trim() ??
          'Here is the top choice matching your preference.',
      preferenceSummary: json['preference_summary']?.toString().trim() ?? '',
      topChoiceId: (topIdRaw == null || topIdRaw.isEmpty || topIdRaw == 'null')
          ? null
          : topIdRaw,
      topChoiceReason:
          (topReasonRaw == null ||
              topReasonRaw.isEmpty ||
              topReasonRaw == 'null')
          ? null
          : topReasonRaw,
      selectedState:
          (stateRaw == null || stateRaw.isEmpty || stateRaw == 'null')
          ? null
          : stateRaw,
      useNearby5km: json['use_nearby_5km'] == true,
      useCurrentLocation: json['use_current_location'] == true,
      layoutMode: layout,
      mosqueSectionTitle:
          (json['mosque_section_title']?.toString().trim().isNotEmpty == true)
          ? json['mosque_section_title'].toString().trim()
          : 'Mosque Near You',
      placeSectionTitle:
          (json['place_section_title']?.toString().trim().isNotEmpty == true)
          ? json['place_section_title'].toString().trim()
          : 'Places To Go Near the Mosque',
      mosqueIds: parseIdList(json['mosque_ids']),
      attractionIds: parseIdList(json['attraction_ids']),
      highlightedIds: parseIdList(json['highlighted_ids']),
      cardBadges: badges,
      openDestinationId: json['open_destination_id']?.toString().trim(),
    );
  }
}

class VoiceAiAgentService {
  /// Sends either raw voice audio bytes (Option B multimodal) or text to Gemini
  /// along with the live Supabase mosques/attractions catalogue and GPS context,
  /// returning structured UI card mutations.
  Future<AiUiDecision> analyzePreferences({
    Uint8List? audioBytes,
    String? audioMimeType,
    String? textPrompt,
    required List<MosqueModel> allMosques,
    required List<PlaceModel> allAttractions,
    List<MosqueModel> nearby5kmMosques = const [],
    List<PlaceModel> nearby5kmAttractions = const [],
    double? userLat,
    double? userLng,
    String? locationLabel,
    String? previousPreferenceSummary,
    List<Map<String, dynamic>> previouslyShown = const [],
  }) async {
    if ((audioBytes == null || audioBytes.isEmpty) &&
        (textPrompt == null || textPrompt.trim().isEmpty)) {
      throw Exception('Please provide a voice recording or text instruction.');
    }

    final catalogueJson = {
      'user_gps': userLat != null && userLng != null
          ? {
              'latitude': userLat,
              'longitude': userLng,
              'label': locationLabel ?? 'Device GPS',
              'within_5km_mosque_ids': nearby5kmMosques
                  .map(
                    (m) => {
                      'id': m.id.toString(),
                      'name': m.name,
                      'distance_m': m.distanceMeters,
                    },
                  )
                  .toList(),
              'within_5km_attraction_ids': nearby5kmAttractions
                  .map(
                    (a) => {
                      'id': a.id.toString(),
                      'name': a.name,
                      'distance_m': a.distanceMeters,
                    },
                  )
                  .toList(),
            }
          : null,
      'previous_preferences': previousPreferenceSummary,
      'previously_shown_places': previouslyShown,
      'mosques': allMosques
          .map(
            (m) => {
              'id': m.id.toString(),
              'name': m.name,
              'state': m.state,
              'city': m.city,
              'rating': m.rating,
              'uniqueness': m.uniqueness,
              'architecture': m.architecture,
              'description': m.description,
            },
          )
          .toList(),
      'attractions': allAttractions
          .map(
            (a) => {
              'id': a.id.toString(),
              'name': a.name,
              'mosque_id': a.mosqueId,
              'state': a.state,
              'city': a.city,
              'category': a.category,
              'rating': a.rating,
              'description': a.description,
            },
          )
          .toList(),
    };

    final systemInstruction = '''
You are the Mosqscape AI UI Agent for travelers exploring Masjids and Attractions in Malaysia.
Listen to the user's voice recording (which may be in English, Bahasa Melayu, or Manglish) or read their text prompt, then manipulate the app's UI cards to match their preferences using ONLY IDs from the provided Supabase catalogue JSON.

Rules:
1. Transcribe what the user said into "transcript" (if text input was given, echo it).
2. Filter and rank "mosque_ids" and "attraction_ids" based on the user's requested state (e.g. Terengganu, Kuala Lumpur, Selangor), vibe/category (e.g. waterfront, heritage, museum, park, beach, market, modern/wooden architecture), or "near me / within 5km" GPS context.
   - If the user says "at my current location" / "my current location" / "where I am", set "use_current_location": true (the app computes the nearest masjid/attraction from phone GPS itself).
   - If the user asks for places "near me" / "nearby" / "around here" and user_gps.within_5km_* has items, set "use_nearby_5km": true and prioritize those 5km IDs sorted by distance.
   - Always include matching mosques AND relevant attractions unless the user explicitly asks to hide one. If no specific attraction preference is stated, include attractions in the same state or linked to the chosen mosques.
3. Choose "layout_mode":
   - "grid" if the user asks for grid/tiles/all cards,
   - "compact" if the user asks for a compact/list/quick summary view,
   - "carousel" (default) otherwise.
4. Set custom, engaging "mosque_section_title" and "place_section_title" reflecting their request (max 38 chars each).
5. Choose the first matching mosque as "top_choice_id". Only use an attraction when no mosque matches, and explain in 1-2 sentences why it is their ideal spot in "top_choice_reason". Also put the top 1 to 3 best-matching IDs in "highlighted_ids".
6. In "card_badges", add short personalized tags (max 24 chars, e.g. "Waterfront Icon", "225m away", "Heritage Gem", "Wooden Craft") for the selected IDs explaining why each card matches.
7. DETAILS REQUESTS: when the user asks for more details / info / "tell me more" / "open" / "show me" about a place (by name, or with "that place", "the first one", "it"), resolve the place ONLY from "previously_shown_places" (what the app last displayed; the entry with "is_top_choice": true is the main one). Do NOT search the full mosques/attractions catalogue for it, and do not use any outside knowledge. Match the user's words loosely against those names only. If one matches, set "open_destination_id" to its ID and "top_choice_id" to the same ID, and set "assistant_message" to EXACTLY "Finding details about <place name>." (name without parenthetical aliases, nothing else). If previously_shown_places is empty or nothing in it matches, set "open_destination_id" to null and "assistant_message" to a short sentence asking which of the shown places they mean (or to ask for places first). Outside of details requests, "open_destination_id" is null.
8. Return strictly valid JSON matching this schema:
{
  "transcript": "string",
  "assistant_message": "short spoken 1-sentence reply announcing the top choice",
  "preference_summary": "short chip summary e.g. Terengganu · Waterfront",
  "top_choice_id": "uuid of the #1 best matching mosque or attraction",
  "top_choice_reason": "1-2 sentences explaining why this top choice fits what they asked for",
  "selected_state": "Terengganu | Kuala Lumpur | Selangor | null",
  "use_nearby_5km": false,
  "use_current_location": false,
  "layout_mode": "carousel | grid | compact",
  "mosque_section_title": "string",
  "place_section_title": "string",
  "mosque_ids": ["uuid"],
  "attraction_ids": ["uuid"],
  "highlighted_ids": ["uuid"],
  "card_badges": {"uuid": "short badge"},
  "open_destination_id": null
}
''';

    final parts = <Map<String, dynamic>>[
      {'text': 'Catalogue & GPS Context JSON:\n${jsonEncode(catalogueJson)}'},
    ];

    if (audioBytes != null && audioBytes.isNotEmpty) {
      parts.add({
        'inlineData': {
          'mimeType': audioMimeType ?? 'audio/wav',
          'data': base64Encode(audioBytes),
        },
      });
      parts.add({
        'text':
            'Listen to this voice recording from the traveler and return the UI card manipulation JSON.',
      });
    } else if (textPrompt != null && textPrompt.trim().isNotEmpty) {
      parts.add({'text': 'Traveler request: "${textPrompt.trim()}"'});
    }

    final payload = {
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': [
        {'role': 'user', 'parts': parts},
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.2,
      },
    };

    final response = await http
        .post(
          AiConfig.generateContentUri(),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'AI search failed (${response.statusCode}). Please retry.',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('AI returned no candidates.');
    }
    final content =
        (candidates.first as Map<String, dynamic>)['content'] as Map?;
    final responseParts = content?['parts'] as List?;
    final rawText =
        responseParts
            ?.map((p) => (p as Map)['text']?.toString() ?? '')
            .join()
            .trim() ??
        '';

    if (rawText.isEmpty) {
      throw Exception('AI returned an empty response.');
    }

    final cleanedJson = _extractJsonObject(rawText);
    final decisionMap = jsonDecode(cleanedJson) as Map<String, dynamic>;
    return AiUiDecision.fromJson(decisionMap);
  }

  String _extractJsonObject(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      return trimmed;
    }
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start != -1 && end > start) {
      return trimmed.substring(start, end + 1);
    }
    return trimmed;
  }

  static String inferAudioMimeType(String fileNameOrExt) {
    final lower = fileNameOrExt.toLowerCase();
    if (lower.endsWith('.mp3')) return 'audio/mp3';
    if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) return 'audio/mp4';
    if (lower.endsWith('.aac')) return 'audio/aac';
    if (lower.endsWith('.ogg') || lower.endsWith('.opus')) return 'audio/ogg';
    if (lower.endsWith('.webm')) return 'audio/webm';
    if (lower.endsWith('.flac')) return 'audio/flac';
    return 'audio/wav';
  }
}
