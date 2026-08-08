import 'package:flutter/material.dart';

import '../controllers/explore_controller.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../widgets/explore_destination_card.dart';
import '../widgets/app_brand_header.dart';
import 'mosque_detail_screen.dart';
import 'place_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final ExploreController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ExploreController()..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openDestination(DestinationModel destination) {
    final page = destination is MosqueModel
        ? MosqueDetailScreen(mosque: destination)
        : PlaceDetailScreen(place: destination as PlaceModel);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Column(
              children: [
                const AppBrandHeader(),
                const _FeatureBanner(),
                _CategoryBar(
                  selected: _controller.category,
                  onSelected: _controller.selectCategory,
                ),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      );

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.category == ExploreCategory.events) {
      return const _EmptyExploreState(
        icon: Icons.event_available_outlined,
        title: 'No events listed yet.',
        message: 'Upcoming Terengganu events will appear here.',
      );
    }
    final destinations = _controller.destinations;
    if (destinations.isEmpty) {
      final isFood = _controller.category == ExploreCategory.foods;
      return _EmptyExploreState(
        icon: isFood ? Icons.restaurant_outlined : Icons.search_off_rounded,
        title: isFood ? 'No food spots listed yet.' : 'Nothing found.',
        message: isFood
            ? 'Food and dining recommendations will appear here soon.'
            : 'Try another category.',
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: .78,
      ),
      itemCount: destinations.length,
      itemBuilder: (context, index) => ExploreDestinationCard(
        destination: destinations[index],
        onTap: () => _openDestination(destinations[index]),
      ),
    );
  }
}

class _FeatureBanner extends StatefulWidget {
  const _FeatureBanner();

  @override
  State<_FeatureBanner> createState() => _FeatureBannerState();
}

class _FeatureBannerState extends State<_FeatureBanner> {
  static const _images = ['assets/Explore1.jpg', 'assets/Explore2.jpg', 'assets/Explore3.jpg', 'assets/Explore4.jpg'];
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 208,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PageView.builder(
              itemCount: _images.length,
              onPageChanged: (index) => setState(() => _activeIndex = index),
              itemBuilder: (_, index) => Image.asset(_images[index], fit: BoxFit.cover, width: double.infinity),
            ),
            Positioned(
              bottom: 12,
              child: Row(
                children: List.generate(_images.length,
                    (index) => _BannerDot(active: index == _activeIndex)),
              ),
            ),
          ],
        ),
      );
}

class _BannerDot extends StatelessWidget {
  const _BannerDot({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
        height: active ? 7 : 6,
        width: active ? 7 : 6,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1680EB) : const Color(0xFFD3DCE8),
          shape: BoxShape.circle,
        ),
      );
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.selected, required this.onSelected});
  final ExploreCategory selected;
  final ValueChanged<ExploreCategory> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _CategoryButton(Icons.storefront_outlined, 'Places', ExploreCategory.places,
                selected, onSelected),
            _CategoryButton(Icons.event_outlined, 'Events', ExploreCategory.events,
                selected, onSelected),
            _CategoryButton(Icons.mosque_outlined, 'Mosque', ExploreCategory.mosques,
                selected, onSelected),
            _CategoryButton(Icons.restaurant_outlined, 'Foods', ExploreCategory.foods,
                selected, onSelected),
          ],
        ),
      );
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton(this.icon, this.label, this.category, this.selected, this.onSelected);
  final IconData icon;
  final String label;
  final ExploreCategory category;
  final ExploreCategory selected;
  final ValueChanged<ExploreCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final active = selected == category;
    final color = active ? const Color(0xFF356246) : const Color(0xFFB0B4B4);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onSelected(category),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w700 : null,
                    color: active ? const Color(0xFF222222) : color)),
          ],
        ),
      ),
    );
  }
}

class _EmptyExploreState extends StatelessWidget {
  const _EmptyExploreState({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: const Color(0xFF98A79C)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(message, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF718076))),
        ]),
      );
}
