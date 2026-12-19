import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../data/malaysia_regions.dart';
import '../theme/mosqscape_theme.dart';

/// Malaysia-wide state & town selector matching Figma Sec 03 (`Choose a location`)
/// and Sec 20 (`Manual location`).
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.selected});
  final String? selected;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final q = _query.trim().toLowerCase();
    final filtered = malaysiaRegions.where((r) {
      if (q.isEmpty) return true;
      return r.name.toLowerCase().contains(q) ||
          r.state.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
              child: Row(
                children: [
                  const MosqBackButton(),
                  Expanded(
                    child: Text(
                      l.tr('Choose a location', 'Pilih lokasi'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: MosqColors.pine,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.tr('Explore Malaysia', 'Teroka Malaysia'),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: MosqColors.pine,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.tr(
                      'Select a town or state to find nearby mosques and attractions.',
                      'Pilih bandar atau negeri untuk mencari masjid dan tarikan berdekatan.',
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: MosqColors.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _controller,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l.tr('Search state or city', 'Cari negeri atau bandar'),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: MosqColors.emerald,
                      ),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        l.tr('No matching locations.', 'Tiada lokasi yang sepadan.'),
                        style: const TextStyle(
                          color: MosqColors.muted,
                          fontSize: 15,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final region = filtered[index];
                        final active =
                            widget.selected?.toLowerCase() ==
                                region.name.toLowerCase() ||
                            widget.selected?.toLowerCase() ==
                                region.state.toLowerCase();
                        return Material(
                          color: active ? MosqColors.mintSoft : MosqColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => Navigator.pop(context, region),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: active
                                      ? MosqColors.emerald
                                      : MosqColors.border,
                                  width: active ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.asset(
                                      region.heroAsset,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        width: 56,
                                        height: 56,
                                        color: MosqColors.mintSoft,
                                        child: const Icon(
                                          Icons.location_on_outlined,
                                          color: MosqColors.emerald,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          region.name,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: MosqColors.pine,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          region.state,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: MosqColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    active
                                        ? Icons.check_circle_rounded
                                        : Icons.chevron_right_rounded,
                                    color: active
                                        ? MosqColors.emerald
                                        : MosqColors.muted,
                                  ),
                                ],
                              ),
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
