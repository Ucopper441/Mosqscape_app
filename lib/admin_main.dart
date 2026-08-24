import 'package:flutter/material.dart';

import 'admin/admin_portal.dart';
import 'config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const AdminPortal());
}
