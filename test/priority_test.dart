import 'package:flutter_test/flutter_test.dart';
import 'package:mosqscape_app/controllers/ui_preference_controller.dart';
import 'package:mosqscape_app/models/mosque_model.dart';
import 'package:mosqscape_app/models/place_model.dart';
import 'package:mosqscape_app/services/mosque_service.dart';
import 'package:mosqscape_app/services/place_service.dart';
import 'package:mosqscape_app/services/voice_ai_agent_service.dart';
import 'package:mosqscape_app/services/ai_tts_service.dart';

class _Mosques extends MosqueService {
  final List<MosqueModel> items;
  _Mosques(this.items);
  @override
  Future<List<MosqueModel>> fetchAllMosques() async => items;
}

class _Places extends PlaceService {
  @override
  Future<List<PlaceModel>> fetchAllPlaces() async => const [
    PlaceModel(
      id: 'p',
      name: 'Park',
      latitude: 5.001,
      longitude: 116,
      state: 'Sabah',
    ),
  ];
}

class _Agent extends Fake implements VoiceAiAgentService {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #analyzePreferences) {
      return Future.value(
        const AiUiDecision(
          transcript: 'Sabah',
          assistantMessage: 'Visit Park',
          preferenceSummary: 'Sabah',
          topChoiceId: 'p',
          highlightedIds: ['p'],
          selectedState: 'Sabah',
          mosqueIds: ['m'],
          attractionIds: ['p'],
        ),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _Silent extends AiTtsService {
  @override
  Future<void> speak(String text) async {}
}

void main() {
  Future<UiPreferenceController> fixture({bool withMosques = true}) async {
    final c = UiPreferenceController(
      mosqueService: _Mosques([
        MosqueModel(id: 'unknown', name: 'No coordinates'),
        if (withMosques) ...[
          MosqueModel(
            id: 'far',
            name: 'Far Mosque',
            latitude: 5.03,
            longitude: 116,
            state: 'Sabah',
          ),
          MosqueModel(
            id: 'm',
            name: 'Near Mosque',
            latitude: 5.01,
            longitude: 116,
            state: 'Sabah',
          ),
        ],
      ]),
      placeService: _Places(),
      ttsService: _Silent(),
      aiService: _Agent(),
    );
    addTearDown(c.dispose);
    await c.loadCatalogue();
    await c.setPresetMalaysiaLocation(
      latitude: 5,
      longitude: 116,
      label: 'Test',
    );
    return c;
  }

  test('nearest mosque wins even when an attraction is closer', () async {
    final c = await fixture();
    c.rankFromLocation();
    expect(c.visibleMosques.map((x) => x.id), ['m', 'far']);
    expect(c.topChoiceDestination?.id, 'm');
    expect(c.activeDecision?.topChoiceId, 'm');
    expect(c.visibleAttractions.single.id, 'p');
    expect(c.visibleMosques.first.distanceMeters, closeTo(1112, 5));
    expect(c.spokenPlaceAnnouncement, contains('Near Mosque'));
  });

  test('attractions are a fallback when no mosque can be located', () async {
    final c = await fixture(withMosques: false);
    c.rankFromLocation();
    expect(c.visibleMosques, isEmpty);
    expect(c.topChoiceDestination?.id, 'p');
  });

  test(
    'an AI attraction suggestion cannot displace a matching mosque',
    () async {
      final c = await fixture();
      await c.sendTextPrompt('Sabah');
      expect(c.errorMessage, isNull);
      expect(c.topChoiceDestination?.id, 'm');
      expect(c.activeDecision?.topChoiceId, 'm');
      expect(c.activeDecision?.highlightedIds.first, 'm');
      expect(c.visibleMosques.first.id, 'm');
      expect(c.spokenPlaceAnnouncement, isNot(contains('Park')));
    },
  );
}
