class SupabaseConfig {
  // https://sgipbgevknkzdihodztq.supabase.co
  static const String url = 'https://sgipbgevknkzdihodztq.supabase.co';
  static const String anonKey = 'sb_publishable_v1QVVz3U-_fCTv0Ftyr82w_44Ie3hJx';
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}