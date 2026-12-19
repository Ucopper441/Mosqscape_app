import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosqscape_app/main.dart';
import 'package:mosqscape_app/controllers/discovery_guide.dart';
import 'package:mosqscape_app/models/mosque_model.dart';
import 'package:mosqscape_app/models/place_model.dart';
import 'package:mosqscape_app/models/traveller_profile.dart';
import 'package:mosqscape_app/services/voice_ai_agent_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Agent extends Fake implements VoiceAiAgentService {
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #analyzePreferences)
      return Future.value(
        const AiUiDecision(
          transcript: '',
          assistantMessage: 'Visit Park',
          preferenceSummary: '',
          topChoiceId: 'park',
          mosqueIds: ['b'],
        ),
      );
    return super.noSuchMethod(i);
  }
}

void main() {
  final a = MosqueModel(
    id: 'a',
    name: 'Masjid Merah',
    city: 'Ipoh',
    description: 'A red dome',
    latitude: 4,
    longitude: 101,
  );
  final b = MosqueModel(id: 'b', name: 'Masjid Biru', city: 'Shah Alam');
  const profile = TravellerProfile();
  Future<GuideReply> ask(DiscoveryGuide guide, String question) => guide.answer(
    question,
    mosques: [a, b],
    profile: profile,
    attractions: const [
      PlaceModel(id: 'park', name: 'Park', mosqueId: 'a'),
      PlaceModel(id: 'beach', name: 'Beach', mosqueId: 'b'),
      PlaceModel(id: 'zoo', name: 'Zoo', latitude: 4.001, longitude: 101),
      PlaceModel(id: 'far', name: 'Far', latitude: 5, longitude: 101),
    ],
    foods: () async => const [
      PlaceModel(id: 'c', mosqueId: 'a', name: 'Cafe', category: 'Halal food'),
      PlaceModel(
        id: 'd',
        mosqueId: 'a',
        name: 'Another cafe',
        category: 'Food',
      ),
    ],
    locate: () async => [b, a],
  );
  test('AI attraction cannot win and food follows the chosen mosque', () async {
    final g = DiscoveryGuide(agent: _Agent());
    expect((await ask(g, 'Halal food')).cards.single, b);
    expect((await ask(g, 'Halal food')).cards, isEmpty);
    expect((await ask(g, 'Nearby attractions')).cards.single.id, 'beach');
  });
  test(
    'Named mosque, details, linked and nearby attractions, and labeled food',
    () async {
      final g = DiscoveryGuide();
      expect((await ask(g, 'Cari masjid di Ipoh')).cards.single, a);
      expect((await ask(g, 'Mosque details')).text, contains('red dome'));
      expect((await ask(g, 'Nearby attractions')).cards.map((d) => d.id), [
        'park',
        'zoo',
      ]);
      expect((await ask(g, 'Makanan halal')).cards.single.id, 'c');
      expect((await ask(g, 'Another mosque')).cards.single, b);
      expect((await ask(g, 'Halal food')).foodSearch, b);
      g.clear();
      expect((await ask(g, 'Mosques near me')).cards.single, b);
      expect((await ask(g, 'Find a mosque in Kuching')).cards, isEmpty);
    },
  );

  testWidgets(
    'Guide follows the selected mosque from search to details and back to map',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pumpAndSettle();
        await tester.tap(f.first);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const MyApp(profile: profile));
      await tester.pumpAndSettle();
      const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => true);
      await tap(find.byTooltip('Voice search'));
      expect(find.byTooltip('Stop listening'), findsOneWidget);
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          const MethodCall(
            'textRecognition',
            '{"alternates":[{"recognizedWords":"Find Masjid Crystal","confidence":0.9}],"resultType":2}',
          ),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.text('Find Masjid Crystal'), findsOneWidget);
      expect(find.byTooltip('Start voice input'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).last,
        'Find Masjid Kristal',
      );
      await tap(find.byTooltip('Send question'));
      expect(find.text('Masjid Kristal'), findsWidgets);
      await tap(find.text('Masjid Kristal'));
      await tap(find.text('Ask about nearby places'));
      await tap(find.text('Directions'));
      expect(find.text('Open Google Maps'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('Nearby attractions'));
      expect(find.text('Taman Tamadun Islam'), findsOneWidget);
      await tap(find.text('Halal food'));
      expect(find.text('Search Google Maps'), findsOneWidget);
      await tap(find.byTooltip('Show on map'));
      expect(find.text('Ask guide'), findsOneWidget);
    },
  );
}
