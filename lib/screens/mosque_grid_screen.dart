import 'package:flutter/material.dart';
import '../models/mosque_model.dart';
import '../services/mosque_service.dart';
import '../widgets/mosque_card_widget.dart';
import '../widgets/app_brand_header.dart';
import 'mosque_detail_screen.dart';

class MosqueGridScreen extends StatefulWidget {
  const MosqueGridScreen({super.key});

  @override
  State<MosqueGridScreen> createState() => _MosqueGridScreenState();
}

class _MosqueGridScreenState extends State<MosqueGridScreen> {
  final MosqueService _mosqueService = MosqueService();
  late Future<List<MosqueModel>> _mosquesFuture;

  @override
  void initState() {
    super.initState();
    _mosquesFuture = _mosqueService.fetchAllMosques();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const _MosqueGridHeader(),
            Expanded(
              child: FutureBuilder<List<MosqueModel>>(
                future: _mosquesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError || !snapshot.hasData) {
                    return const Center(child: Text('Failed to load mosques.'));
                  }

                  final mosques = snapshot.data!;
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: mosques.length,
                    itemBuilder: (context, index) => MosqueCardWidget(
                      mosque: mosques[index],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => MosqueDetailScreen(mosque: mosques[index])),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MosqueGridHeader extends StatelessWidget {
  const _MosqueGridHeader();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
        child: Column(
          children: [
            Align(alignment: Alignment.centerRight, child: AppLogoMark(height: 40)),
            SizedBox(height: 3),
            Text('Mosque Near You',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}
