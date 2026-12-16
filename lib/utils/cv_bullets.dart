/// Converts the user's entered lines to PDF bullets without changing their wording.
List<String> splitCvBullets(String? text) {
  if (text == null || text.trim().isEmpty) return const [];
  final typedMarker = RegExp(r'^(?:[•●▪◦]\s*|[-*]\s+|\d{1,2}[.)]\s+)');
  return text
      .split(RegExp(r'[\n;]+'))
      .map((line) => line.trim().replaceFirst(typedMarker, '').trim())
      .where((line) => line.isNotEmpty)
      .toList(growable: false);
}
