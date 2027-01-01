import 'dart:io';

/// True for names and addresses on this machine or the local network.
///
/// Local names are `localhost`, `.localhost`, `.local` and single-label
/// names. Local addresses are loopback and private IPv4 ranges, IPv6
/// loopback, unique local and link-local addresses.
bool isLocalServerHost(String host) {
  final h = host.toLowerCase();
  if (h.isEmpty) return false;
  if (h == 'localhost' || h.endsWith('.localhost') || h.endsWith('.local')) {
    return true;
  }
  if (h.contains(':')) {
    if (h == '::1') return true;
    // Only IPv6 unique local (fc00::/7) and link-local (fe80::/10).
    final address = InternetAddress.tryParse(h.split('%').first);
    if (address == null || address.type != InternetAddressType.IPv6) {
      return false;
    }
    final bytes = address.rawAddress;
    if (bytes.length != 16) return false;
    final first = bytes[0];
    final second = bytes[1];
    if ((first & 0xfe) == 0xfc) return true;
    return first == 0xfe && (second & 0xc0) == 0x80;
  }
  // A single label name such as "navidrome" is usually a LAN machine.
  if (!h.contains('.')) return true;
  final parts = h.split('.');
  if (parts.length != 4) return false;
  final numbers = <int>[];
  for (final part in parts) {
    final n = int.tryParse(part);
    if (n == null || n < 0 || n > 255) return false;
    numbers.add(n);
  }
  if (numbers[0] == 127 || numbers[0] == 10) return true;
  if (numbers[0] == 192 && numbers[1] == 168) return true;
  if (numbers[0] == 172 && numbers[1] >= 16 && numbers[1] <= 31) return true;
  if (numbers[0] == 169 && numbers[1] == 254) return true;
  return false;
}

/// True for `https://` URLs and plain `http://` URLs to local hosts.
///
/// The app uses this rule for server addresses, saved logins, radio stations,
/// stream URLs and cover art. Android's network security config cannot limit
/// cleartext to LAN IP ranges, so the Dart code must enforce it.
bool isSecureOrLocalUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.host.isEmpty) return false;
  if (uri.scheme == 'https') return true;
  return uri.scheme == 'http' && isLocalServerHost(uri.host);
}

/// Returns the trimmed URL when it may be loaded from the network, else ''.
String allowedNetworkUrl(Object? value) {
  final url = value?.toString().trim() ?? '';
  return isSecureOrLocalUrl(url) ? url : '';
}

/// Returns a URI for the allowed network URL, or null when it is not allowed.
Uri? allowedNetworkUri(Object? value) {
  final url = allowedNetworkUrl(value);
  return url.isEmpty ? null : Uri.parse(url);
}
