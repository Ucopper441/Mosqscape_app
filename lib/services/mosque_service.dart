import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/terengganu_data.dart';
import '../models/mosque_model.dart';

class MosqueService {
  bool usingBundledMosques = false;
  Future<List<MosqueModel>> fetchAllMosques() async {
    try {
      final data = await Supabase.instance.client
          .from('content_items')
          .select()
          .eq('content_type', 'mosque')
          .eq('is_published', true)
          .order('title')
          .timeout(const Duration(seconds: 5));
      final mosques = (data as List)
          .map(
            (item) => MosqueModel.fromContent(Map<String, dynamic>.from(item)),
          )
          .toList();
      if (mosques.isNotEmpty) {
        usingBundledMosques = false;
        return List.unmodifiable(mosques);
      }
    } catch (_) {
      // The catalogue can still be browsed offline.
    }
    usingBundledMosques = true;
    return List.unmodifiable(terengganuMosques);
  }
}
