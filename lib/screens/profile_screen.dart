import 'package:flutter/material.dart';
import '../models/traveller_profile.dart';
import 'saved_places_screen.dart';

const _green = Color(0xff094f45);
const _sand = Color(0xfffcfaf5);
const _mint = Color(0xffe3f2e9);
const _muted = Color(0xff516860);
const _icons = {
  Interest.architecture: Icons.mosque_outlined,
  Interest.history: Icons.account_balance_outlined,
  Interest.outdoors: Icons.forest_outlined,
  Interest.coast: Icons.waves_rounded,
  Interest.culture: Icons.palette_outlined,
  Interest.food: Icons.restaurant_rounded,
};
const _modeIcons = [
  Icons.auto_awesome_outlined,
  Icons.explore_outlined,
  Icons.map_outlined,
  Icons.text_increase_rounded,
];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.initial});
  final TravellerProfile? initial;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool get editing => widget.initial != null;
  late final _name = TextEditingController(text: widget.initial?.name);
  late AgeGroup _age = widget.initial?.age ?? AgeGroup.unspecified;
  late DisplayMode _mode = widget.initial?.mode ?? DisplayMode.automatic;
  late final _interests = <Interest>{...?widget.initial?.interests};
  int _step = 0;
  bool _saving = false;
  final _scroll = ScrollController();
  DisplayMode get effective =>
      _mode == DisplayMode.automatic ? _age.suggested : _mode;
  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    _scroll.jumpTo(0);
    setState(() => _step = step);
  }

  Future<void> _finish({bool skip = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final profile = skip
        ? const TravellerProfile()
        : TravellerProfile(
            name: _name.text.trim(),
            age: _age,
            mode: _mode,
            interests: Set.unmodifiable(_interests),
          );
    final saved = await profile.save();
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Storage unavailable. Changes apply to this session only.',
          ),
        ),
      );
    }
    Navigator.pop(context, profile);
  }

  Widget _title(String heading, String caption) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            color: Color(0xff083f37),
            fontSize: 29,
            height: 1.14,
            letterSpacing: -.8,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          caption,
          style: const TextStyle(color: _muted, fontSize: 15, height: 1.4),
        ),
      ],
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        color: _green,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
  List<Widget> _identity() => [
    TextField(
      controller: _name,
      textCapitalization: TextCapitalization.words,
      maxLength: 32,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        counterText: '',
        labelText: 'Display name (optional)',
        prefixIcon: const Icon(Icons.person_outline_rounded),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    _label('Age group'),
    Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final age in AgeGroup.values)
          ChoiceChip(
            label: Text(age.label),
            selected: _age == age,
            onSelected: (_) => setState(() => _age = age),
            selectedColor: _mint,
            backgroundColor: Colors.white,
            checkmarkColor: _green,
          ),
      ],
    ),
    const SizedBox(height: 14),
    _note(
      Icons.auto_awesome_outlined,
      'Suggested mode · ${_age.suggested.label}\n${_age.suggested.description}.',
    ),
  ];

  Widget _note(IconData icon, String text) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _mint,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: _green),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(color: _green, height: 1.4)),
        ),
      ],
    ),
  );

  Widget _choices() => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final interest in Interest.values)
          SizedBox(
            width: box.maxWidth < 310 ? box.maxWidth : (box.maxWidth - 10) / 2,
            child: _choice(
              interest.label,
              _icons[interest]!,
              _interests.contains(interest),
              () {
                setState(() {
                  if (!_interests.add(interest)) _interests.remove(interest);
                });
              },
            ),
          ),
      ],
    ),
  );

  Widget _choice(
    String label,
    IconData icon,
    bool selected,
    VoidCallback action, {
    String? subtitle,
  }) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? _mint : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? _green : const Color(0xffd9e3de),
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: _green, size: 25),
                  if (subtitle != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _green,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 21,
                    color: selected ? _green : const Color(0xffadbbb6),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (subtitle == null)
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _green,
                    fontSize: 15,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(left: 37),
                  child: Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 14),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _modes() => [
    for (final mode in DisplayMode.values)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _choice(
          mode.label,
          _modeIcons[mode.index],
          _mode == mode,
          () => setState(() => _mode = mode),
          subtitle: mode == DisplayMode.automatic
              ? 'Currently ${_age.suggested.label} · follows your age group'
              : mode.description,
        ),
      ),
  ];

  Widget _hero(bool wide) {
    final name = _name.text.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            [
              'assets/MasjidTerapung2.jpg',
              'assets/MasjidUlulAlbab2.jpg',
              'assets/Masjid_Kristal_2.jpg',
            ][_step],
            fit: BoxFit.cover,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x22002a23), Color(0xe500312a)],
              ),
            ),
          ),
          Positioned(
            bottom: wide ? 38 : 16,
            left: wide ? 32 : 16,
            right: 16,
            child: Row(
              children: [
                if (editing)
                  CircleAvatar(
                    backgroundColor: _sand,
                    foregroundColor: _green,
                    child: name.isEmpty
                        ? const Icon(Icons.person_outline)
                        : Text(name.characters.first.toUpperCase()),
                  )
                else
                  const Icon(
                    Icons.mosque_rounded,
                    color: Color(0xffffdfa3),
                    size: 30,
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    editing ? (name.isEmpty ? 'Traveller' : name) : 'Mosqscape',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: wide ? 30 : 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 880;
    final next = editing
        ? 'Save changes'
        : _step == 2
        ? 'Open my map'
        : 'Continue';
    return PopScope<TravellerProfile>(
      canPop: editing || _step == 0 || _saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !editing && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        backgroundColor: _sand,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Row(
                children: [
                  if (wide)
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: _hero(true),
                      ),
                    ),
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Back',
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: _green,
                                ),
                                onPressed: _saving
                                    ? null
                                    : () {
                                        if (editing || _step == 0) {
                                          Navigator.pop(context);
                                        } else {
                                          _go(_step - 1);
                                        }
                                      },
                              ),
                              Expanded(
                                child: Text(
                                  editing
                                      ? 'My profile'
                                      : 'Step ${_step + 1} of 3',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _green,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (!editing)
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _finish(skip: true),
                                  child: const Text('Skip'),
                                )
                              else
                                const SizedBox(width: 48),
                            ],
                          ),
                          if (!editing)
                            Row(
                              children: [
                                for (var i = 0; i < 3; i++)
                                  Expanded(
                                    child: Container(
                                      height: 4,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: i <= _step
                                            ? _green
                                            : const Color(0xffdce6df),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          Expanded(
                            child: ListView(
                              controller: _scroll,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              children: [
                                if (!wide && (editing || _step == 0)) ...[
                                  SizedBox(height: 125, child: _hero(false)),
                                  const SizedBox(height: 20),
                                ],
                                if (editing)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 24),
                                    child: SavedPlacesLink(),
                                  ),
                                if (editing || _step == 0) ...[
                                  _title(
                                    editing
                                        ? 'Your preferences'
                                        : 'Make it yours',
                                    editing
                                        ? 'This profile is saved on this device.'
                                        : 'Your age group helps suggest a display mode. Both details are optional and stay on this device.',
                                  ),
                                  ..._identity(),
                                ],
                                if (editing || _step == 1) ...[
                                  if (editing) const SizedBox(height: 28),
                                  _title(
                                    'What interests you?',
                                    'Choose as many as you like. We’ll show matching mosques first, followed by attractions.',
                                  ),
                                  _choices(),
                                  const SizedBox(height: 14),
                                  Text(
                                    _interests.isEmpty
                                        ? 'No preferences yet · Show everything'
                                        : '${_interests.length} selected',
                                    style: const TextStyle(color: _muted),
                                  ),
                                ],
                                if (editing || _step == 2) ...[
                                  if (editing) const SizedBox(height: 28),
                                  _title(
                                    'Choose your view',
                                    'You can change this anytime from your profile.',
                                  ),
                                  ..._modes(),
                                  _note(
                                    _modeIcons[effective.index],
                                    '${effective.label} · ${effective.description}',
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _green,
                                ),
                                onPressed: _saving
                                    ? null
                                    : () {
                                        if (editing || _step == 2) {
                                          _finish();
                                        } else {
                                          _go(_step + 1);
                                        }
                                      },
                                icon: Icon(
                                  editing
                                      ? Icons.check_rounded
                                      : Icons.arrow_forward_rounded,
                                ),
                                label: Text(
                                  next,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
