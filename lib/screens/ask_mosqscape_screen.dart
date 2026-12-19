import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../controllers/app_locale.dart';
import '../controllers/discovery_guide.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../models/traveller_profile.dart';
import '../services/ai_tts_service.dart';
import '../services/place_service.dart';
import '../theme/mosqscape_theme.dart';
import '../widgets/destination_cover.dart';
import 'halal_check_screen.dart';
import 'settings_screen.dart';

/// Matches Figma Sec 15–16 • Ask Mosqscape (`26:86`, `26:119`, `26:156`, `26:200`)
/// and includes Voice Search entry + JAKIM certification check links.
class AskMosqscapeScreen extends StatefulWidget {
  const AskMosqscapeScreen({
    super.key,
    required this.mosque,
    required this.mosques,
    required this.attractions,
    required this.profile,
    required this.onOpenDestination,
    required this.onShowOnMap,
    required this.locate,
    this.startWithVoice = false,
  });

  final MosqueModel? mosque;
  final List<MosqueModel> mosques;
  final List<PlaceModel> attractions;
  final TravellerProfile profile;
  final void Function(DestinationModel, MosqueModel?) onOpenDestination;
  final void Function(DestinationModel, MosqueModel?) onShowOnMap;
  final Future<List<MosqueModel>> Function() locate;
  final bool startWithVoice;

  @override
  State<AskMosqscapeScreen> createState() => _AskMosqscapeScreenState();
}

class _AskMosqscapeScreenState extends State<AskMosqscapeScreen> {
  final _guide = DiscoveryGuide();
  final _speech = SpeechToText();
  final _speaker = AiTtsService();
  final _text = TextEditingController();
  final _scroll = ScrollController();

  bool _listening = false;
  bool _sending = false;
  bool _onlyCertified = false;

  @override
  void initState() {
    super.initState();
    if (widget.mosque != null) _guide.select(widget.mosque!);
    if (widget.startWithVoice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _toggleVoice();
      });
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _speaker.stop();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    try {
      final ready = await _speech.initialize();
      if (!ready) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const MicrophonePermissionScreen(),
          ),
        );
        return;
      }
      setState(() => _listening = true);
      await _speech.listen(
        listenOptions: SpeechListenOptions(partialResults: true),
        onResult: (r) {
          if (!mounted) return;
          setState(() => _text.text = r.recognizedWords);
          if (r.finalResult) {
            setState(() => _listening = false);
            if (r.recognizedWords.trim().isNotEmpty) {
              _ask(r.recognizedWords.trim());
            }
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => _listening = false);
    }
  }

  Future<void> _ask(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || _sending) return;
    _text.clear();
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      final anchor = _guide.mosque ?? widget.mosque;
      final reply = await _guide.answer(
        trimmed,
        mosques: widget.mosques,
        attractions: widget.attractions,
        profile: widget.profile,
        foods: PlaceService().fetchAllFoods,
        locate: widget.locate,
      );
      if (mounted) {
        _guide.history.add((question: trimmed, reply: reply, anchor: anchor));
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) {
            _scroll.animateTo(
              _scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final selected = _guide.mosque ?? widget.mosque;
    final hasChat = _guide.history.isNotEmpty;

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Row(
                children: [
                  const MosqBackButton(),
                  Expanded(
                    child: Text(
                      l.tr('Ask Mosqscape', 'Tanya Mosqscape'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: MosqColors.pine,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            if (selected != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Material(
                  color: MosqColors.pine,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => widget.onOpenDestination(selected, null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mosque_outlined,
                            color: MosqColors.mint,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selected.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  [selected.city, selected.state]
                                      .whereType<String>()
                                      .where((s) => s.isNotEmpty)
                                      .join(', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: MosqColors.mint,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: hasChat
                  ? _buildChat(context, l, selected)
                  : _buildStarter(context, l, selected),
            ),
            _buildComposer(context, l),
          ],
        ),
      ),
    );
  }

  Widget _buildStarter(
    BuildContext context,
    AppLocaleController l,
    MosqueModel? selected,
  ) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 186,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (selected != null)
                DestinationCover(selected)
              else
                Image.asset('assets/Explore2.jpg', fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00031D1B),
                      Color(0x2E031D1B),
                      Color(0xD9031D1B),
                    ],
                    stops: [0.0, 0.4, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: 19,
                bottom: 18,
                right: 19,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.tr('After prayers', 'Selepas solat'),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      l.tr(
                        'Explore from this mosque',
                        'Teroka dari masjid ini',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: MosqColors.mint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 22),
      Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: MosqColors.emerald,
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            l.tr('Mosqscape AI', 'Mosqscape AI'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: MosqColors.emerald,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        l.tr(
          'What would you like to find nearby?',
          'Apa yang ingin anda cari berdekatan?',
        ),
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: MosqColors.pine,
        ),
      ),
      const SizedBox(height: 16),
      _PromptCard(
        icon: Icons.landscape_outlined,
        title: l.tr('What can I visit nearby?', 'Apa boleh dilawat berdekatan?'),
        subtitle: l.tr(
          'Scenic stops and short walks',
          'Tempat menarik dan jalan santai',
        ),
        onTap: () => _ask('Nearby attractions'),
      ),
      const SizedBox(height: 12),
      _PromptCard(
        icon: Icons.restaurant_outlined,
        title: l.tr(
          'Where can I eat halal food?',
          'Di mana boleh makan makanan halal?',
        ),
        subtitle: l.tr(
          'Check local dining options',
          'Semak pilihan makanan tempatan',
        ),
        onTap: () => _ask('Halal food'),
      ),
    ],
  );

  Widget _buildChat(
    BuildContext context,
    AppLocaleController l,
    MosqueModel? selected,
  ) => ListView.separated(
    controller: _scroll,
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
    itemCount: _guide.history.length,
    separatorBuilder: (_, _) => const SizedBox(height: 18),
    itemBuilder: (context, index) {
      final turn = _guide.history[index];
      final reply = turn.reply;
      final isFood =
          reply.foodSearch != null ||
          reply.text.toLowerCase().contains('halal');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 280),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: MosqColors.emerald,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                turn.question,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: MosqColors.emerald,
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                'Mosqscape AI',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: MosqColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            reply.text,
            style: const TextStyle(
              fontSize: 15,
              height: 1.48,
              color: MosqColors.pine,
            ),
          ),
          for (final card in reply.cards) ...[
            const SizedBox(height: 10),
            Material(
              color: MosqColors.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => widget.onOpenDestination(card, turn.anchor ?? selected),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: MosqColors.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: DestinationCover(card),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              card.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: MosqColors.pine,
                              ),
                            ),
                            if (card.city != null)
                              Text(
                                card.city!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: MosqColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (isFood)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: MosqColors.amberBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l.tr('Sample', 'Contoh'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: MosqColors.amberText,
                            ),
                          ),
                        ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: MosqColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (isFood) ...[
            const SizedBox(height: 12),
            MosqPillButton(
              label: _onlyCertified
                  ? l.tr('Showing certified only', 'Hanya yang disahkan')
                  : l.tr('Only show certified places', 'Tunjuk yang disahkan'),
              height: 48,
              onPressed: () => setState(() => _onlyCertified = !_onlyCertified),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HalalCheckScreen()),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l.tr('Check with JAKIM', 'Semak dengan JAKIM')),
            ),
          ],
          if (reply.cards.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onShowOnMap(reply.cards.first, turn.anchor ?? selected);
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
              ),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(l.tr('See more on the map', 'Lihat di peta')),
            ),
          ],
        ],
      );
    },
  );

  Widget _buildComposer(BuildContext context, AppLocaleController l) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Container(
      height: 58,
      padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
      decoration: BoxDecoration(
        color: MosqColors.surface,
        borderRadius: BorderRadius.circular(29),
        border: Border.all(
          color: _listening ? MosqColors.emerald : MosqColors.border,
          width: _listening ? 1.8 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.send,
              onChanged: (_) => setState(() {}),
              onSubmitted: _ask,
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
                hintText: _listening
                    ? l.tr('Listening…', 'Mendengar…')
                    : l.tr('Ask another question', 'Tanya soalan lain'),
              ),
            ),
          ),
          if (_text.text.trim().isNotEmpty)
            IconButton(
              icon: const Icon(Icons.send_rounded, color: MosqColors.emerald),
              onPressed: () => _ask(_text.text),
            ),
          Material(
            color: _listening ? MosqColors.pine : MosqColors.emerald,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _toggleVoice,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  _listening ? Icons.stop_rounded : Icons.mic_none_rounded,
                  color: MosqColors.mint,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: MosqColors.surface,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MosqColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: MosqColors.mintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: MosqColors.emerald, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: MosqColors.pine,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: MosqColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: MosqColors.emerald),
          ],
        ),
      ),
    ),
  );
}
