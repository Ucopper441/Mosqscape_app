import 'package:flutter/material.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/mosque_service.dart';
import '../services/place_service.dart';
import '../widgets/mosque_card_widget.dart'; // Your custom card widget
import '../widgets/nearby_place_card.dart';
import 'mosque_detail_screen.dart';
import 'place_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onViewAllMosques,
    required this.onExploreAll,
  });

  final VoidCallback onViewAllMosques;
  final VoidCallback onExploreAll;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MosqueService _mosqueService = MosqueService();
  final PlaceService _placeService = PlaceService();
  late Future<List<MosqueModel>> _mosquesFuture;
  late Future<List<PlaceModel>> _placesFuture;

  @override
  void initState() {
    super.initState();
    _mosquesFuture = _mosqueService.fetchAllMosques();
    _placesFuture = _placeService.fetchAllPlaces();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 76),
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Image.asset(
                'assets/logo.png',
                height: 200,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 14),

            // Mosque Section Header
            _buildSectionHeader('Mosque Near You', widget.onViewAllMosques),

            // Supabase Mosque Data List
            SizedBox(
              height: 200,
              child: FutureBuilder<List<MosqueModel>>(
                future: _mosquesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError || !snapshot.hasData) {
                    return const Center(child: Text('Failed to load mosques.'));
                  }

                  final mosques = snapshot.data!;
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 16),
                    itemCount: mosques.length,
                    itemBuilder: (context, index) {
                      return MosqueCardWidget(
                        mosque: mosques[index],
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MosqueDetailScreen(mosque: mosques[index]),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Places Section Header
            _buildSectionHeader(
              'Places To Go Near the Mosque',
              widget.onExploreAll,
            ),

            // Temporary place data; this will read from Supabase when available.
            SizedBox(
              height: 170,
              child: FutureBuilder<List<PlaceModel>>(
                future: _placesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final places = snapshot.data ?? [];
                  if (places.isEmpty) {
                    return Center(
                      child: Text('Places will be available soon',
                          style: TextStyle(color: Colors.grey[500])),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: places.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final place = places[index];
                      return NearbyPlaceCard(
                        place: place,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => PlaceDetailScreen(place: place)),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
          ],
          ),
        ),
      ),
    );
  }

  // Reusable widget for section titles with "See more" buttons
  Widget _buildSectionHeader(String title, VoidCallback onSeeMore) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          TextButton(
            onPressed: onSeeMore,
            child: const Text(
              'See more',
              style: TextStyle(color: Color(0xFFB8860B)), // Dark gold color
            ),
          ),
        ],
      ),
    );
  }
}
