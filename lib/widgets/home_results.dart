import 'package:flutter/material.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/place_service.dart';
import 'destination_cover.dart';
import 'mosque_card_widget.dart';
import 'nearby_place_card.dart';

enum _Section {
  mosques('Mosques'),
  attractions('Attractions'),
  food('Food'),
  events('Events');

  const _Section(this.title);
  final String title;
}

/// Keeps browsing inside the map overlay, without losing the current search.
class HomeResults extends StatefulWidget {
  const HomeResults({
    super.key,
    required this.mosques,
    required this.places,
    required this.mosqueTitle,
    required this.placeTitle,
    required this.open,
    required this.close,
    required this.matches,
    required this.loading,
    required this.error,
    required this.reset,
  });
  final List<MosqueModel> mosques;
  final List<PlaceModel> places;
  final String mosqueTitle, placeTitle;
  final ValueChanged<DestinationModel> open;
  final VoidCallback close;
  final bool Function(DestinationModel) matches;
  final bool loading;
  final String? error;
  final VoidCallback? reset;

  @override
  State<HomeResults> createState() => _HomeResultsState();
}

class _HomeResultsState extends State<HomeResults> {
  _Section? _expanded;
  final _places = PlaceService();
  final _extra = <_Section, Future<List<PlaceModel>>>{};

  void _select(_Section? section) {
    if (section == _Section.food) {
      _extra.putIfAbsent(_Section.food, _places.fetchAllFoods);
    }
    if (section == _Section.events) {
      _extra.putIfAbsent(_Section.events, _places.fetchAllEvents);
    }
    setState(() => _expanded = section);
  }

  Widget _heading(String title, _Section section, int count) => Padding(
    padding: const EdgeInsets.only(left: 16, right: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xff094f45),
            ),
          ),
        ),
        if (count > 0)
          TextButton(
            onPressed: () => _select(section),
            child: Text('View all ($count)'),
          )
        else
          const SizedBox(height: 48),
      ],
    ),
  );

  Widget _list(List<DestinationModel> items) {
    if (items.isEmpty) {
      return Center(
        child: Text('No matching ${_expanded!.title.toLowerCase()} found.'),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: items.length,
      itemBuilder: (_, i) {
        final d = items[i];
        final area = [d.city, d.state].whereType<String>().toSet().join(', ');
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox.square(dimension: 54, child: DestinationCover(d)),
          ),
          title: Text(
            d.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff094f45),
            ),
          ),
          subtitle: area.isEmpty ? null : Text(area),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => widget.open(d),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (popped) return;
      if (_expanded == null) {
        widget.close();
      } else {
        _select(null);
      }
    },
    child: _results(context),
  );

  Widget _results(BuildContext context) {
    final section = _expanded;
    final mosques = widget.mosques, places = widget.places;
    final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      4.0,
    );
    if (section != null) {
      return Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back to results',
                onPressed: () => _select(null),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Text(
                  section.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              if (_extra.containsKey(section))
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () {
                    _extra.remove(section);
                    _select(section);
                  },
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          Expanded(
            child: switch (section) {
              _Section.mosques => _list(mosques),
              _Section.attractions => _list(places),
              _ => FutureBuilder<List<PlaceModel>>(
                future: _extra[section],
                builder: (_, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return _list(
                    (snapshot.data ?? []).where(widget.matches).toList(),
                  );
                },
              ),
            },
          ),
        ],
      );
    }
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (widget.reset != null)
          TextButton(onPressed: widget.reset, child: const Text('Show all')),
        if (widget.loading) const LinearProgressIndicator(),
        if (widget.error != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(widget.error!),
          ),
        _heading(widget.mosqueTitle, _Section.mosques, mosques.length),
        if (mosques.isNotEmpty)
          SizedBox(
            height: 110 + 90 * scale,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16),
              itemCount: mosques.length,
              itemBuilder: (_, i) => MosqueCardWidget(
                mosque: mosques[i],
                onTap: () => widget.open(mosques[i]),
              ),
            ),
          )
        else if (!widget.loading)
          const Center(child: Text('No matching mosques.')),
        _heading(widget.placeTitle, _Section.attractions, places.length),
        if (places.isNotEmpty)
          SizedBox(
            height: 90 + 80 * scale,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: places.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => NearbyPlaceCard(
                place: places[i],
                onTap: () => widget.open(places[i]),
              ),
            ),
          )
        else if (!widget.loading)
          const Center(child: Text('No attractions found.')),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => _select(_Section.food),
                icon: const Icon(Icons.restaurant_outlined),
                label: const Text('Food'),
              ),
              OutlinedButton.icon(
                onPressed: () => _select(_Section.events),
                icon: const Icon(Icons.event_outlined),
                label: const Text('Events'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
