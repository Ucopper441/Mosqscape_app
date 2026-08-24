import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class ContentRepository {
  ContentRepository() : _client = Supabase.instance.client;
  final SupabaseClient _client;

  Future<bool> isAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    final result = await _client
        .from('admins')
        .select('user_id')
        .eq('user_id', user.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
    return result != null;
  }

  Future<List<Map<String, dynamic>>> fetchItems() async =>
      List<Map<String, dynamic>>.from(await _client.from('content_items').select().order('updated_at', ascending: false));

  Future<void> save(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id == null) {
      await _client.from('content_items').insert(item);
    } else {
      await _client.from('content_items').update(item).eq('id', id);
    }
  }

  Future<void> delete(String id) => _client.from('content_items').delete().eq('id', id);

  Future<String> uploadImage({required String fileName, required Uint8List bytes}) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _client.storage.from('content-images').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: false),
        );
    return _client.storage.from('content-images').getPublicUrl(path);
  }
}
