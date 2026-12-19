import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../controllers/discovery_guide.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../models/traveller_profile.dart';
import '../services/ai_tts_service.dart';
import '../services/navigation_service.dart';
import '../services/place_service.dart';
import '../screens/directions_screen.dart';
import 'destination_cover.dart';

import '../theme/mosqscape_theme.dart';
const _ink = MosqColors.emerald;
const _mint = MosqColors.mintSoft;

class DiscoverySheet extends StatefulWidget {
  const DiscoverySheet({
    super.key,
    required this.guide,
    required this.mosques,
    required this.attractions,
    required this.profile,
    required this.onOpen,
    required this.onMap,
    required this.locate,
    this.voice = false,
    this.draft = '',
    this.bundled = false,
  });
  final DiscoveryGuide guide;
  final List<MosqueModel> mosques;
  final List<PlaceModel> attractions;
  final TravellerProfile profile;
  final bool voice, bundled;
  final String draft;
  final void Function(DestinationModel, MosqueModel?) onOpen, onMap;
  final Future<List<MosqueModel>> Function() locate;
  @override
  State<DiscoverySheet> createState() => _DiscoverySheetState();
}

class _DiscoverySheetState extends State<DiscoverySheet> {
  final _speech = SpeechToText();
  final _speaker = AiTtsService();
  late final _text = TextEditingController(text: widget.draft);
  final _scroll = ScrollController();
  DiscoveryGuide get guide => widget.guide;
  String? _pending, _error;
  bool _listening = false;
  bool get busy => _pending != null;
  static const _voiceError =
      'Voice input unavailable. Check microphone access or type below.';

  @override
  void initState() {
    super.initState();
    if (widget.voice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mic();
      });
    }
  }

  @override
  void dispose() {
    _speech.statusListener = null;
    _speech.errorListener = null;
    if (_listening) _speech.cancel();
    _speaker.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _status(String status) {
    if (mounted) setState(() => _listening = status == 'listening');
  }

  void _voiceFailure() {
    if (mounted) {
      setState(() {
        _listening = false;
        _error = _voiceError;
      });
    }
  }

  Future<void> _mic() async {
    if (busy) return;
    try {
      if (_listening) {
        await _speech.stop();
        _status('done');
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() {
        _error = null;
        _listening = true;
      });
      await _speaker.stop();
      if (!mounted || !_listening) return;
      final ready = await _speech.initialize(
        onStatus: _status,
        onError: (_) => _voiceFailure(),
      );
      if (!mounted || !_listening) return;
      if (!ready) {
        _voiceFailure();
        return;
      }
      // The platform recognizer is a singleton and only initializes once.
      _speech.statusListener = _status;
      _speech.errorListener = (_) => _voiceFailure();
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords;
          _text.value = TextEditingValue(
            text: words,
            selection: TextSelection.collapsed(offset: words.length),
          );
          if (result.finalResult) _status('done');
        },
      );
    } catch (_) {
      _voiceFailure();
    }
  }

  void _latest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Future<void> _send(String raw) async {
    final q = raw.trim();
    if (busy || _listening || q.isEmpty) return;
    FocusScope.of(context).unfocus();
    _speaker.stop();
    _text.clear();
    final current = guide.mosque;
    if (current != null &&
        RegExp(
          r'^(directions?|get directions|show directions|navigate|take me there|how (do i|can i) get there|arah|tunjuk arah|bawa saya ke sana)[?.!]*$',
          caseSensitive: false,
        ).hasMatch(q)) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DirectionsScreen(
            destination: current,
            catalogue: Future.value(widget.attractions),
          ),
        ),
      );
      return;
    }
    setState(() {
      _error = null;
      _pending = q;
    });
    _latest();
    GuideReply reply;
    try {
      reply = await guide.answer(
        q,
        mosques: widget.mosques,
        attractions: widget.attractions,
        profile: widget.profile,
        foods: PlaceService().fetchAllFoods,
        locate: widget.locate,
      );
    } catch (_) {
      reply = const GuideReply(
        'That search didn’t finish. Try a mosque name or city.',
      );
    }
    if (!mounted) return;
    setState(() {
      guide.history.add((question: q, reply: reply, anchor: guide.mosque));
      _pending = null;
    });
    _latest();
  }

  Widget _bubble(String text, {bool mine = false}) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: EdgeInsets.only(
        bottom: 10,
        left: mine ? 36 : 0,
        right: mine ? 0 : 20,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: mine ? _ink : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: mine ? Colors.white : _ink,
          height: 1.4,
          fontSize: 15,
        ),
      ),
    ),
  );

  Widget _card(DestinationModel d, {MosqueModel? from}) {
    final mosque = d is MosqueModel;
    final area = [d.city, d.state].whereType<String>().toSet().join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xffcedfd7)),
        ),
        color: Colors.white,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => widget.onOpen(d, from),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: DestinationCover(d),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mosque
                            ? 'MOSQUE'
                            : ((d as PlaceModel).category ?? 'Attraction')
                                  .toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xff49705e),
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        d.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _ink,
                          fontSize: 16,
                        ),
                      ),
                      if (area.isNotEmpty)
                        Text(
                          area,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MosqColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (NavigationService.point(d) != null)
                  IconButton(
                    tooltip: 'Show on map',
                    onPressed: () => widget.onMap(d, from),
                    icon: const Icon(Icons.map_outlined, color: _ink),
                  )
                else
                  const Icon(Icons.chevron_right_rounded, color: _ink),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _turn(GuideTurn turn) {
    final reply = turn.reply;
    final anchor = reply.foodSearch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bubble(turn.question, mine: true),
        _bubble(reply.text),
        if (reply.local)
          const Text('Using local matches', style: TextStyle(color: _ink)),
        for (final item in reply.cards) _card(item, from: turn.anchor),
        if (anchor != null)
          TextButton.icon(
            onPressed: () async {
              try {
                await NavigationService.openGoogleMapsSearch(
                  placeName: 'Halal food near ${anchor.name}',
                  city: anchor.city ?? anchor.state,
                );
              } catch (_) {
                if (mounted) setState(() => _error = 'Could not open Maps.');
              }
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Search Google Maps'),
          ),
        ValueListenableBuilder(
          valueListenable: _speaker.speakingNotifier,
          builder: (_, speaking, _) => TextButton.icon(
            onPressed: _listening
                ? null
                : () => speaking
                      ? _speaker.stop()
                      : _speaker.speak(
                          [
                            reply.text,
                            ...reply.cards.whereType<PlaceModel>().map(
                              (p) => p.name,
                            ),
                          ].join(' '),
                        ),
            icon: Icon(
              speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
              size: 18,
            ),
            label: Text(speaking ? 'Stop reading' : 'Read aloud'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = guide.mosque;
    final prompts = current == null
        ? ['Recommend a mosque', 'Mosques near me']
        : [
            'Directions',
            'Nearby attractions',
            'Halal food',
            'Another mosque',
            'Mosque details',
          ];
    final history = guide.history;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: keyboard > 0 ? 1 : .91,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: _ink,
                      foregroundColor: MosqColors.mint,
                      child: Icon(Icons.auto_awesome_rounded),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mosqscape Guide',
                            style: TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            [
                              guide.online ? 'AI discovery' : 'Local search',
                              if (widget.bundled) 'Terengganu sample',
                            ].join(' · '),
                            style: const TextStyle(
                              color: MosqColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (history.isNotEmpty || current != null)
                      IconButton(
                        tooltip: 'New conversation',
                        onPressed: busy || _listening
                            ? null
                            : () {
                                _speaker.stop();
                                _text.clear();
                                setState(() {
                                  guide.clear();
                                  _error = null;
                                });
                              },
                        icon: const Icon(Icons.restart_alt_rounded),
                      ),
                    IconButton(
                      tooltip: 'Close guide',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              if (current != null)
                Material(
                  color: _mint,
                  child: InkWell(
                    onTap: () => widget.onOpen(current, null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mosque_rounded,
                            color: _ink,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              current.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (NavigationService.point(current) != null)
                            IconButton(
                              tooltip: 'Show on map',
                              onPressed: () => widget.onMap(current, null),
                              icon: const Icon(Icons.map_outlined, color: _ink),
                            )
                          else
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _ink,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  children: [
                    if (busy)
                      Column(
                        children: [
                          _bubble(_pending!, mine: true),
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          const Text('Searching listings…'),
                        ],
                      ),
                    for (final turn in history.reversed) _turn(turn),
                    if (history.isEmpty && !busy) ...[
                      if (current != null) _card(current),
                      _bubble(
                        current == null
                            ? 'Which mosque would you like to visit? Type or say a mosque name or city. I’ll start with a mosque, then help you explore nearby.'
                            : 'What would you like to find near ${current.name}?',
                      ),
                    ],
                  ],
                ),
              ),
              if (_error != null || _listening)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _error ?? 'Listening… Stop to review, then send.',
                    style: TextStyle(
                      color: _error == null ? _ink : Colors.brown,
                    ),
                  ),
                ),
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final prompt in prompts)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ActionChip(
                          backgroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          label: Text(prompt),
                          onPressed: busy || _listening
                              ? null
                              : () => _send(prompt),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: _listening
                          ? 'Stop listening'
                          : 'Start voice input',
                      onPressed: busy ? null : _mic,
                      icon: Icon(_listening ? Icons.stop : Icons.mic_rounded),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        readOnly: _listening || busy,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: _listening ? 'Listening…' : 'Ask the guide',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(26),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: 'Send question',
                      style: IconButton.styleFrom(backgroundColor: _ink),
                      onPressed: busy || _listening
                          ? null
                          : () => _send(_text.text),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
