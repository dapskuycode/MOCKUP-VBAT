/// Reads the product and event fields the API sends in slightly different
/// shapes per endpoint. Everything here is null when the server sent nothing.
library;

/// A price sent as `45000`, `"45000.00"` or `"Rp45.000"`.
num parsePrice(dynamic raw) {
  if (raw is num) return raw;
  final text = (raw ?? '').toString().trim();
  if (text.startsWith('Rp')) {
    return num.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }
  return num.tryParse(text) ?? 0;
}

/// Zero and "nothing yet" look the same to a buyer, so both are null.
String? _stat(dynamic raw) {
  final text = (raw ?? '').toString().trim();
  return text.isEmpty || RegExp(r'^[0.,]*\+?$').hasMatch(text) ? null : text;
}

String? productRating(Map product) {
  final text = _stat(product['rating']);
  // One endpoint sends "4.80", another "4.8".
  return double.tryParse(text ?? '')?.toStringAsFixed(1) ?? text;
}

String? productSold(Map product) =>
    _stat(product['sold']) ?? _stat(product['sold_count']);

/// "4.9 · 120 terjual", only with the parts the server knows.
String? productRatingInfo(Map product) {
  final sold = productSold(product);
  final parts = [
    ?productRating(product),
    if (sold != null) '$sold terjual',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The buy link; empty when the product has none.
String productLink(Map product) {
  for (final key in ['shopee_url', 'tokopedia_url', 'link']) {
    final link = (product[key] ?? '').toString().trim();
    if (link.isNotEmpty) return link;
  }
  return '';
}

/// Time left of a discount event, null without an end or once it has passed.
Duration? eventTimeLeft(Map? event) {
  final end = DateTime.tryParse(
    (event?['ends_at'] ?? event?['end_at'] ?? '').toString(),
  );
  final left = end?.difference(DateTime.now());
  return left == null || left.inSeconds <= 0 ? null : left;
}

/// True once the end of [event] has passed. Without an end it keeps running.
bool eventHasEnded(Map event) =>
    eventTimeLeft(event) == null &&
    DateTime.tryParse(
          (event['ends_at'] ?? event['end_at'] ?? '').toString(),
        ) !=
        null;
