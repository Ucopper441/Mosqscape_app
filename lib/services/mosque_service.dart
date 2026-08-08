import '../data/terengganu_data.dart';
import '../models/mosque_model.dart';

class MosqueService {
  Future<List<MosqueModel>> fetchAllMosques() async =>
      List.unmodifiable(terengganuMosques);
}
