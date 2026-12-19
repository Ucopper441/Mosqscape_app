import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:record/record.dart';

import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/ai_tts_service.dart';
import '../services/file_bytes_reader.dart';
import '../services/mosque_service.dart';
import '../services/place_service.dart';
import '../services/voice_ai_agent_service.dart';

class UiPreferenceController extends ChangeNotifier {
  UiPreferenceController({
    MosqueService? mosqueService,
    PlaceService? placeService,
    VoiceAiAgentService? aiService,
    AiTtsService? ttsService,
  })  : _mosqueService = mosqueService ?? MosqueService(),
        _placeService = placeService ?? PlaceService(),
        _aiService = aiService ?? VoiceAiAgentService(),
        _ttsService = ttsService ?? AiTtsService() {
    _ttsService.speakingNotifier.addListener(_onTtsStateChanged);
  }

  void _onTtsStateChanged() {
    notifyListeners();
  }

  final MosqueService _mosqueService;
  final PlaceService _placeService;
  final VoiceAiAgentService _aiService;
  final AiTtsService _ttsService;
  final AudioRecorder _recorder = AudioRecorder();

  List<MosqueModel> _allMosques = const [];
  List<PlaceModel> _allAttractions = const [];
  List<MosqueModel> _nearby5kmMosques = const [];
  List<PlaceModel> _nearby5kmAttractions = const [];

  bool _isCatalogueLoading = false;
  bool _isSpeakingGreeting = false;
  bool _isRecording = false;
  bool _isAnalyzing = false;
  bool _isLocating = false;
  bool _greetingCancelled = false;

  double? _userLat;
  double? _userLng;
  String? _locationLabel;

  /// Distances (metres) from the phone to destinations, computed locally by the
  /// "at my current location" feature. Keyed by destination id.
  final Map<String, double> _proximityDistances = {};

  static final RegExp _currentLocationPattern = RegExp(
    r"\b(at|from|near|around)?\s*(my|the)?\s*(current|present)\s+location\b|\bwhere i am\b|\bright here\b",
    caseSensitive: false,
  );

  /// True when the user's text refers to their own current position.
  static bool mentionsCurrentLocation(String text) =>
      _currentLocationPattern.hasMatch(text);

  AiUiDecision? _activeDecision;
  String? _manualStateFilter;
  String? _errorMessage;

  void Function(int tabIndex)? onRequestTabChange;
  void Function(DestinationModel destination)? onRequestOpenDestination;
  VoidCallback? onAutoCloseAiSheet;

  bool get isCatalogueLoading => _isCatalogueLoading;
  bool get isSpeakingGreeting => _isSpeakingGreeting;
  bool get isAiSpeaking => _ttsService.isSpeaking;
  bool get isRecording => _isRecording;
  bool get isAnalyzing => _isAnalyzing;
  bool get isLocating => _isLocating;
  double? get userLat => _userLat;
  double? get userLng => _userLng;
  String? get locationLabel => _locationLabel;
  String? get errorMessage => _errorMessage;
  AiUiDecision? get activeDecision => _activeDecision;
  String? get manualStateFilter => _manualStateFilter;

  bool get hasActivePreferences =>
      _activeDecision != null || _manualStateFilter != null;

  UiCardLayoutMode get layoutMode =>
      _activeDecision?.layoutMode ?? UiCardLayoutMode.carousel;

  String get mosqueSectionTitle {
    if (_activeDecision != null) return _activeDecision!.mosqueSectionTitle;
    if (_manualStateFilter != null) return 'Masjids in $_manualStateFilter';
    return 'Mosque Near You';
  }

  String get placeSectionTitle {
    if (_activeDecision != null) return _activeDecision!.placeSectionTitle;
    if (_manualStateFilter != null) {
      return 'Attractions in $_manualStateFilter';
    }
    return 'Places To Go Near the Mosque';
  }

  List<MosqueModel> get allMosques => _allMosques;
  List<PlaceModel> get allAttractions => _allAttractions;

  /// Resolves the single #1 Top Choice selected by the AI Agent.
  DestinationModel? get topChoiceDestination {
    final decision = _activeDecision;
    if (decision == null) return null;

    final mosques = visibleMosques;
    final places = visibleAttractions;

    DestinationModel? findById(String? rawId) {
      if (rawId == null || rawId.isEmpty) return null;
      for (final m in mosques) {
        if (m.id.toString() == rawId) return m;
      }
      for (final p in places) {
        if (p.id.toString() == rawId) return p;
      }
      for (final m in _allMosques) {
        if (m.id.toString() == rawId) return m;
      }
      for (final p in _allAttractions) {
        if (p.id.toString() == rawId) return p;
      }
      return null;
    }

    final explicit = findById(decision.topChoiceId);
    if (explicit != null) return explicit;

    for (final hid in decision.highlightedIds) {
      final highlighted = findById(hid);
      if (highlighted != null) return highlighted;
    }

    if (mosques.isNotEmpty) return mosques.first;
    if (places.isNotEmpty) return places.first;
    return null;
  }

  /// Companion recommendations paired with the Top Choice (e.g., nearby attractions
  /// for a top-choice Masjid, or the nearest Masjid for a top-choice Attraction).
  List<DestinationModel> get companionChoices {
    final top = topChoiceDestination;
    if (top == null) return const [];

    if (top is MosqueModel) {
      final linked = visibleAttractions
          .where((a) => a.mosqueId == top.id.toString())
          .take(2)
          .toList();
      if (linked.isNotEmpty) return linked;
      return visibleAttractions
          .where((a) => a.state == top.state)
          .take(2)
          .toList();
    }

    if (top is PlaceModel) {
      if (top.mosqueId != null) {
        final parent = _allMosques
            .where((m) => m.id.toString() == top.mosqueId)
            .take(1)
            .toList();
        if (parent.isNotEmpty) return parent;
      }
      return visibleMosques
          .where((m) => m.state == top.state)
          .take(1)
          .toList();
    }
    return const [];
  }

  List<MosqueModel> get visibleMosques {
    final distanceById = {
      for (final m in _nearby5kmMosques) m.id.toString(): m.distanceMeters,
    };

    List<MosqueModel> enrich(Iterable<MosqueModel> list) => list
        .map((m) => _proximityDistances.containsKey(m.id.toString())
            ? _withMosqueDistance(m, _proximityDistances[m.id.toString()])
            : distanceById.containsKey(m.id.toString())
                ? _withMosqueDistance(m, distanceById[m.id.toString()])
                : _withMosqueDistance(m, _localDistance(m)))
        .toList();

    final decision = _activeDecision;
    if (decision != null && decision.mosqueIds.isNotEmpty) {
      final byId = {for (final m in _allMosques) m.id.toString(): m};
      final ordered = <MosqueModel>[];
      for (final id in decision.mosqueIds) {
        final match = byId[id];
        if (match != null) ordered.add(match);
      }
      if (ordered.isNotEmpty) return enrich(ordered);
    }

    if (decision?.selectedState != null) {
      final filtered = _allMosques.where(
        (m) => m.state?.toLowerCase() == decision!.selectedState!.toLowerCase(),
      );
      if (filtered.isNotEmpty) return enrich(filtered);
    }

    if (_manualStateFilter != null) {
      return enrich(
        _allMosques.where(
          (m) => m.state?.toLowerCase() == _manualStateFilter!.toLowerCase(),
        ),
      );
    }

    return enrich(_allMosques);
  }

  List<PlaceModel> get visibleAttractions {
    final distanceById = {
      for (final a in _nearby5kmAttractions) a.id.toString(): a.distanceMeters,
    };

    List<PlaceModel> enrich(Iterable<PlaceModel> list) => list
        .map((a) => _proximityDistances.containsKey(a.id.toString())
            ? _withPlaceDistance(a, _proximityDistances[a.id.toString()])
            : distanceById.containsKey(a.id.toString())
                ? _withPlaceDistance(a, distanceById[a.id.toString()])
                : _withPlaceDistance(a, _localDistance(a)))
        .toList();

    final decision = _activeDecision;
    if (decision != null && decision.attractionIds.isNotEmpty) {
      final byId = {for (final a in _allAttractions) a.id.toString(): a};
      final ordered = <PlaceModel>[];
      for (final id in decision.attractionIds) {
        final match = byId[id];
        if (match != null) ordered.add(match);
      }
      if (ordered.isNotEmpty) return enrich(ordered);
    }

    if (decision?.selectedState != null) {
      final filtered = _allAttractions.where(
        (a) => a.state?.toLowerCase() == decision!.selectedState!.toLowerCase(),
      );
      if (filtered.isNotEmpty) return enrich(filtered);
    }

    if (_manualStateFilter != null) {
      return enrich(
        _allAttractions.where(
          (a) => a.state?.toLowerCase() == _manualStateFilter!.toLowerCase(),
        ),
      );
    }

    return enrich(_allAttractions);
  }

  /// Straight-line distance (metres) from the phone to [d], when both the
  /// user's location and the destination's coordinates are known.
  double? _localDistance(DestinationModel d) {
    final lat = _userLat, lng = _userLng;
    if (lat == null || lng == null || d.latitude == null || d.longitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(lat, lng, d.latitude!, d.longitude!);
  }

  /// Returns [d] with its distance from the user filled in (for detail pages).
  DestinationModel withDistance(DestinationModel d) {
    final dist = _proximityDistances[d.id.toString()] ?? _localDistance(d);
    if (d is MosqueModel) return _withMosqueDistance(d, dist);
    if (d is PlaceModel) return _withPlaceDistance(d, dist);
    return d;
  }

  /// Quietly tries to get the phone location so distances can be shown.
  Future<void> _ensureLocation() async {
    if (_userLat != null) return;
    final previousError = _errorMessage;
    await detectDeviceGps();
    if (_userLat == null) _errorMessage = previousError;
  }

  String? badgeFor(dynamic id) {
    if (id == null) return null;
    return _activeDecision?.cardBadges[id.toString()];
  }

  bool isHighlighted(dynamic id) {
    if (id == null) return false;
    return _activeDecision?.highlightedIds.contains(id.toString()) ?? false;
  }

  static String? formatDistance(double? meters) {
    if (meters == null) return null;
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  Future<void> loadCatalogue() async {
    _isCatalogueLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _mosqueService.fetchAllMosques(),
        _placeService.fetchAllPlaces(),
      ]);
      _allMosques = results[0] as List<MosqueModel>;
      _allAttractions = results[1] as List<PlaceModel>;
    } catch (e) {
      _errorMessage = 'Failed to load Supabase catalogue: $e';
    } finally {
      _isCatalogueLoading = false;
      notifyListeners();
    }
  }

  /// Plays the AI spoken greeting: "Hi, any ideal place you wanted to go?"
  /// and optionally begins microphone recording right after the greeting completes.
  Future<void> greetUserWithAiVoice({bool startListeningAfter = false}) async {
    if (_isRecording || _isAnalyzing) return;
    _greetingCancelled = false;
    _isSpeakingGreeting = true;
    _errorMessage = null;
    notifyListeners();

    await _ttsService.speakGreeting();

    _isSpeakingGreeting = false;
    notifyListeners();

    if (startListeningAfter && !_greetingCancelled && !_isRecording) {
      await startVoiceRecording();
    }
  }

  Future<void> speakText(String text) => _ttsService.speak(text);

  /// Builds a clear spoken sentence guaranteed to pronounce the #1 Top Choice name.
  String get spokenPlaceAnnouncement {
    final top = topChoiceDestination;
    final decision = _activeDecision;
    if (top == null && decision == null) return '';
    final msg = decision?.assistantMessage.trim() ?? '';
    if (top == null) return msg;

    // Strip parenthetical aliases when speaking so TTS sounds natural
    final cleanName = top.name.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    final spokenName = cleanName.isNotEmpty ? cleanName : top.name;
    final locationPart =
        (top.state != null && top.state!.isNotEmpty) ? ' in ${top.state}' : '';

    if (msg.isNotEmpty &&
        msg.toLowerCase().contains(spokenName.toLowerCase())) {
      return msg;
    }
    final reason = (decision?.topChoiceReason?.trim().isNotEmpty == true)
        ? decision!.topChoiceReason!.trim()
        : msg;
    return 'Your top choice is $spokenName$locationPart. $reason'.trim();
  }

  Future<void> replayTopChoiceVoice() => speakText(spokenPlaceAnnouncement);

  void setManualStateFilter(String? state) {
    _manualStateFilter = state;
    _activeDecision = null;
    _errorMessage = null;
    notifyListeners();
  }

  void resetPreferences() {
    _ttsService.stop();
    _activeDecision = null;
    _manualStateFilter = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> detectDeviceGps() async {
    _isLocating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw Exception('Location services are turned off on this device.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied.');
      }
      final pos = await Geolocator.getCurrentPosition();
      final inMalaysia = pos.latitude >= 0.8 &&
          pos.latitude <= 7.5 &&
          pos.longitude >= 99.5 &&
          pos.longitude <= 119.5;
      await _applyCoordinates(
        pos.latitude,
        pos.longitude,
        inMalaysia
            ? 'GPS (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})'
            : 'GPS outside MY (${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)})',
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  Future<void> setPresetMalaysiaLocation({
    required double latitude,
    required double longitude,
    required String label,
  }) async {
    _isLocating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _applyCoordinates(latitude, longitude, label);
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  Future<void> _applyCoordinates(
    double lat,
    double lng,
    String label,
  ) async {
    _userLat = lat;
    _userLng = lng;
    _locationLabel = label;
    final results = await Future.wait([
      _mosqueService.fetchNearbyMosques(
        latitude: lat,
        longitude: lng,
        radiusMeters: 5000,
      ),
      _placeService.fetchNearbyAttractions(
        latitude: lat,
        longitude: lng,
        radiusMeters: 5000,
      ),
    ]);
    _nearby5kmMosques = results[0] as List<MosqueModel>;
    _nearby5kmAttractions = results[1] as List<PlaceModel>;
  }

  Future<void> startVoiceRecording() async {
    _greetingCancelled = true;
    _isSpeakingGreeting = false;
    await _ttsService.stop();
    _errorMessage = null;
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        _errorMessage =
            'Microphone permission not granted. You can also upload a voice recording file.';
        notifyListeners();
        return;
      }
      final path = await createTempRecordingPath();
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.wav),
        path: path,
      );
      _isRecording = true;
      notifyListeners();
    } catch (e) {
      _isRecording = false;
      _errorMessage =
          'Could not start microphone ($e). Try uploading a voice file instead.';
      notifyListeners();
    }
  }

  Future<void> cancelVoiceRecording() async {
    _greetingCancelled = true;
    _isSpeakingGreeting = false;
    await _ttsService.stop();
    try {
      await _recorder.cancel();
    } catch (_) {}
    _isRecording = false;
    notifyListeners();
  }

  void _closeAiUiAndShowMainPage() {
    onAutoCloseAiSheet?.call();
    onRequestTabChange?.call(1);
  }

  Future<void> stopVoiceRecordingAndSend() async {
    if (!_isRecording) return;
    _isRecording = false;
    _isAnalyzing = true;
    _errorMessage = null;
    notifyListeners();

    // Auto-close the AI modal sheet and jump to the main page immediately
    _closeAiUiAndShowMainPage();

    try {
      final recordedPath = await _recorder.stop();
      // Give OS / browser audio session a brief moment to release mic focus
      // back to media playback so TTS output is never muted.
      await Future<void>.delayed(const Duration(milliseconds: 220));
      // Prime TTS inside user interaction window
      _ttsService.speak('Finding your ideal place.');

      if (recordedPath == null || recordedPath.isEmpty) {
        throw Exception('No audio was captured. Please try speaking again.');
      }
      final bytes = await readRecordedAudioBytes(recordedPath);
      if (bytes.isEmpty) {
        throw Exception('Recorded audio was empty.');
      }
      await _runAiAnalysis(audioBytes: bytes, audioMimeType: 'audio/wav');
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  Future<void> pickAndSendVoiceFile() async {
    _greetingCancelled = true;
    _isSpeakingGreeting = false;
    await _ttsService.stop();
    _errorMessage = null;
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'wav',
          'mp3',
          'm4a',
          'aac',
          'ogg',
          'opus',
          'webm',
          'flac',
        ],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;

      final file = picked.files.first;
      _isAnalyzing = true;
      notifyListeners();

      // Auto-close the AI modal sheet and switch to the main page once voice file is received
      _closeAiUiAndShowMainPage();
      _ttsService.speak('Listening to your recording.');

      Uint8List? bytes = file.bytes;
      if ((bytes == null || bytes.isEmpty) && file.path != null) {
        bytes = await readRecordedAudioBytes(file.path!);
      }
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read bytes from ${file.name}.');
      }

      final mimeType = VoiceAiAgentService.inferAudioMimeType(file.name);
      await _runAiAnalysis(audioBytes: bytes, audioMimeType: mimeType);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  Future<void> sendTextPrompt(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;
    _greetingCancelled = true;
    _isSpeakingGreeting = false;
    await _ttsService.stop();
    _isAnalyzing = true;
    _errorMessage = null;
    notifyListeners();

    // Auto-close the AI modal sheet and switch to the main page
    _closeAiUiAndShowMainPage();
    _ttsService.speak(_pendingPromptAck(trimmed));

    try {
      if (mentionsCurrentLocation(trimmed)) {
        await _runCurrentLocationLookup();
      } else {
        await _runAiAnalysis(textPrompt: trimmed);
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  /// Handles "... at my current location": reads the phone's GPS, finds the
  /// nearest masjids and tourist attractions, and promotes whichever is closest
  /// as the Top Choice.
  Future<void> _runCurrentLocationLookup() async {
    if (_allMosques.isEmpty && _allAttractions.isEmpty) {
      await loadCatalogue();
    }
    await detectDeviceGps();
    final lat = _userLat;
    final lng = _userLng;
    if (lat == null || lng == null) {
      _errorMessage ??= 'Could not read your current location.';
      return;
    }

    double? dist(DestinationModel d) {
      if (d.latitude == null || d.longitude == null) return null;
      return Geolocator.distanceBetween(lat, lng, d.latitude!, d.longitude!);
    }

    List<MapEntry<T, double>> rank<T extends DestinationModel>(List<T> items) {
      final out = <MapEntry<T, double>>[];
      for (final item in items) {
        final d = dist(item);
        if (d != null) out.add(MapEntry(item, d));
      }
      out.sort((a, b) => a.value.compareTo(b.value));
      return out.take(5).toList();
    }

    final mosques = rank(_allMosques);
    final places = rank(_allAttractions);
    if (mosques.isEmpty && places.isEmpty) {
      _errorMessage = 'No masjids or attractions with coordinates were found.';
      return;
    }

    _proximityDistances
      ..clear()
      ..addEntries(mosques.map((e) => MapEntry(e.key.id.toString(), e.value)))
      ..addEntries(places.map((e) => MapEntry(e.key.id.toString(), e.value)));

    final DestinationModel top;
    final double topDist;
    if (places.isEmpty ||
        (mosques.isNotEmpty && mosques.first.value <= places.first.value)) {
      top = mosques.first.key;
      topDist = mosques.first.value;
    } else {
      top = places.first.key;
      topDist = places.first.value;
    }

    final kind = top is MosqueModel ? 'masjid' : 'tourist attraction';
    final distLabel = formatDistance(topDist) ?? '';
    final message =
        'The closest $kind to your current location is ${top.name}, about $distLabel away.';

    _activeDecision = AiUiDecision(
      transcript: 'at my current location',
      assistantMessage: message,
      preferenceSummary: 'Nearest places to current location',
      topChoiceId: top.id.toString(),
      topChoiceReason: 'Closest to you ($distLabel away)',
      mosqueSectionTitle: 'Nearest Masjids To You',
      placeSectionTitle: 'Nearest Attractions To You',
      mosqueIds: mosques.map((e) => e.key.id.toString()).toList(),
      attractionIds: places.map((e) => e.key.id.toString()).toList(),
      highlightedIds: [top.id.toString()],
      cardBadges: {
        top.id.toString(): 'Closest',
      },
    );
    _manualStateFilter = null;
    notifyListeners();

    onRequestTabChange?.call(1);
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      _ttsService.speak(message);
    });
  }

  /// Places the app is currently displaying as AI suggestions. Sent to the AI
  /// so "more details" requests are resolved only against these.
  List<Map<String, dynamic>> _previouslyShownPlaces() {
    if (_activeDecision == null) return const [];
    final top = topChoiceDestination;
    final topId = top?.id.toString();
    final shown = <DestinationModel>[
      ...visibleMosques.take(10),
      ...visibleAttractions.take(10),
    ];
    if (top != null && !shown.any((d) => d.id.toString() == topId)) {
      shown.insert(0, top);
    }
    return shown
        .map((d) => {
              'id': d.id.toString(),
              'name': d.name,
              'type': d is MosqueModel ? 'masjid' : 'attraction',
              'distance_m': d.distanceMeters,
              'is_top_choice': d.id.toString() == topId,
            })
        .toList();
  }

  /// Immediate spoken acknowledgement that echoes what the user asked for.
  /// For "details" requests it names the place when it can be matched locally.
  String _pendingPromptAck(String prompt) {
    if (!RegExp(r'detail', caseSensitive: false).hasMatch(prompt)) {
      return 'Finding your ideal place.';
    }
    final lower = prompt.toLowerCase();
    DestinationModel? best;
    final shownIds = _previouslyShownPlaces().map((m) => m['id']).toSet();
    for (final d in [..._allMosques, ..._allAttractions]) {
      if (!shownIds.contains(d.id.toString())) continue;
      final name = _cleanName(d.name).toLowerCase();
      if (name.isNotEmpty &&
          lower.contains(name) &&
          (best == null || name.length > _cleanName(best.name).length)) {
        best = d;
      }
    }
    return best != null
        ? 'Finding details about ${_cleanName(best.name)}.'
        : 'Finding details about the place you mean.';
  }

  String _cleanName(String name) =>
      name.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();

  Future<void> _runAiAnalysis({
    Uint8List? audioBytes,
    String? audioMimeType,
    String? textPrompt,
  }) async {
    if (_allMosques.isEmpty && _allAttractions.isEmpty) {
      await loadCatalogue();
    }

    await _ensureLocation();

    final decision = await _aiService.analyzePreferences(
      audioBytes: audioBytes,
      audioMimeType: audioMimeType,
      textPrompt: textPrompt,
      allMosques: _allMosques,
      allAttractions: _allAttractions,
      nearby5kmMosques: _nearby5kmMosques,
      nearby5kmAttractions: _nearby5kmAttractions,
      userLat: _userLat,
      userLng: _userLng,
      locationLabel: _locationLabel,
      previousPreferenceSummary: _activeDecision?.preferenceSummary,
      previouslyShown: _previouslyShownPlaces(),
    );

    if (decision.useCurrentLocation) {
      await _runCurrentLocationLookup();
      return;
    }

    _proximityDistances.clear();
    _activeDecision = decision;
    _manualStateFilter = null;
    notifyListeners();

    // Ensure main page displays the Top Choice
    onRequestTabChange?.call(1);
    _handleNavigationDirectives(decision);

    // Let the Top Choice card transition begin smoothly, then speak the place name & reason out loud
    // Echo back what the user asked for when they requested place details.
    final openId = decision.openDestinationId;
    String? detailAnnouncement;
    if (openId != null && openId.isNotEmpty && openId != 'null') {
      for (final d in [..._allMosques, ..._allAttractions]) {
        if (d.id.toString() == openId) {
          detailAnnouncement = 'Finding details about ${_cleanName(d.name)}.';
          break;
        }
      }
    }

    final announcement = detailAnnouncement ?? spokenPlaceAnnouncement;
    if (announcement.isNotEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 320), () {
        _ttsService.speak(announcement);
      });
    }
  }

  void _handleNavigationDirectives(AiUiDecision decision) {
    final openId = decision.openDestinationId;
    if (openId != null &&
        openId.isNotEmpty &&
        openId != 'null' &&
        onRequestOpenDestination != null) {
      for (final m in _allMosques) {
        if (m.id.toString() == openId) {
          onRequestOpenDestination!(withDistance(m));
          return;
        }
      }
      for (final a in _allAttractions) {
        if (a.id.toString() == openId) {
          onRequestOpenDestination!(withDistance(a));
          return;
        }
      }
    }
  }

  MosqueModel _withMosqueDistance(MosqueModel m, double? dist) => MosqueModel(
        id: m.id,
        name: m.name,
        description: m.description,
        imageUrl: m.imageUrl,
        city: m.city,
        state: m.state,
        latitude: m.latitude,
        longitude: m.longitude,
        rating: m.rating,
        distanceMeters: dist ?? m.distanceMeters,
        address: m.address,
        phone: m.phone,
        email: m.email,
        website: m.website,
        capacity: m.capacity,
        yearBuilt: m.yearBuilt,
        architecture: m.architecture,
        uniqueness: m.uniqueness,
        imageUrls: m.imageUrls,
      );

  PlaceModel _withPlaceDistance(PlaceModel a, double? dist) => PlaceModel(
        id: a.id,
        name: a.name,
        mosqueId: a.mosqueId,
        category: a.category,
        description: a.description,
        imageUrl: a.imageUrl,
        city: a.city,
        state: a.state,
        latitude: a.latitude,
        longitude: a.longitude,
        rating: a.rating,
        distanceMeters: dist ?? a.distanceMeters,
      );

  @override
  void dispose() {
    _ttsService.speakingNotifier.removeListener(_onTtsStateChanged);
    _ttsService.dispose();
    _recorder.dispose();
    super.dispose();
  }
}
