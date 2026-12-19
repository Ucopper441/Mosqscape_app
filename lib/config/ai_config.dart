/// Configure an HTTPS Gemini-compatible backend. Keep provider keys on the server.
abstract final class AiConfig {
  static const _endpoint = String.fromEnvironment('MOSQSCAPE_AI_ENDPOINT');

  static bool get isConfigured {
    final uri = Uri.tryParse(_endpoint);
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty;
  }

  static Uri generateContentUri() {
    if (!isConfigured) throw StateError('AI search is not configured.');
    return Uri.parse(_endpoint);
  }
}
