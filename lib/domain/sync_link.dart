/// Tautan sambungan: alamat server dan kunci rahasia, misalnya
/// `https://hafalin.nama.workers.dev/#kunci`.
class SyncLink {
  const SyncLink(this.url, this.secret);
  final String url;

  /// 32 byte acak dalam base64url. Tidak pernah dikirim ke server.
  final String secret;

  static final _pattern = RegExp(r'^(https?://[^\s/#]+)/?#([\w-]{43})$');

  static SyncLink? parse(String text) {
    final m = _pattern.firstMatch(text.trim());
    if (m == null) return null;
    final url = m.group(1)!;
    final host = Uri.tryParse(url)?.host ?? '';
    if (host.isEmpty) return null;
    // Tanpa https hanya untuk uji coba di komputer sendiri.
    if (!url.startsWith('https://') &&
        host != 'localhost' &&
        host != '127.0.0.1') {
      return null;
    }
    return SyncLink(url, m.group(2)!);
  }

  @override
  String toString() => '$url/#$secret';
}
