import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://cyqombhhdigbavomwgmg.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN5cW9tYmhoZGlnYmF2b213Z21nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUzNDAzNzYsImV4cCI6MjEwMDkxNjM3Nn0.nLXc0x2bXzthyQHUsMFHUjGdj2dXTBaDry24qrxcpF0',
    );
  }
}