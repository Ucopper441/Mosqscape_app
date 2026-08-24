import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/mosque_model.dart';

class MosqueService {
  Future<List<MosqueModel>> fetchAllMosques() async {
    try {
      final data = await Supabase.instance.client
          .from('content_items')
          .select()
          .eq('content_type', 'mosque')
          .eq('is_published', true)
          .order('title');
      final mosques = (data as List)
          .map((item) => MosqueModel.fromContent(Map<String, dynamic>.from(item)))
          .toList();
      return List.unmodifiable(mosques);
    } catch (_) {
      return const [];
    }
  }
}
