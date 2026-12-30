/// One music genre that the app offers as a shortcut.
class MusicGenre {
  final String label;

  /// Params for the YouTube Music moods and genres category page.
  /// Null when YouTube has no matching genre page.
  final String? browseParams;

  /// Tag for Radio Browser stations. Defaults to the lowercase label.
  final String? radioTag;

  const MusicGenre(
    this.label, {
    this.browseParams,
    this.radioTag,
  });

  /// Query for the free music sources.
  String get searchQuery => label.toLowerCase();

  /// Query for a plain YouTube Music search.
  String get ytSearchQuery => '$label music';

  /// Tag for Radio Browser stations.
  String get tag => radioTag ?? searchQuery;

  /// Endpoint for [ChipPage] to show the YouTube Music genre page.
  Map<String, dynamic>? get browseEndpoint => browseParams == null
      ? null
      : {
          'browseId': 'FEmusic_moods_and_genres_category',
          'params': browseParams,
        };
}

/// Genres shown as quick chips on Radio and Free Music, plus Home genres
/// that have a real YouTube Music genre page.
const List<MusicGenre> musicGenres = [
  MusicGenre('Rock', browseParams: 'ggMPOg1uXzJKTm5jUEZ5Uzlu'),
  MusicGenre(
    'Rap',
    browseParams: 'ggMPOg1uX01sVVAwVmNXcEIx',
    radioTag: 'hip hop',
  ),
  MusicGenre('Country', browseParams: 'ggMPOg1uX1RXcFlyZEpRb1d3'),
  MusicGenre('Pop', browseParams: 'ggMPOg1uX1BmNzc2V2p0YXJ5'),
  MusicGenre(
    'Hip-Hop',
    browseParams: 'ggMPOg1uX01sVVAwVmNXcEIx',
    radioTag: 'hip hop',
  ),
  MusicGenre('R&B', browseParams: 'ggMPOg1uX2JxQ2hxc2J5UFhR'),
  MusicGenre('Jazz', browseParams: 'ggMPOg1uX3lPcDFRaE9wM1BS'),
  MusicGenre('Classical', browseParams: 'ggMPOg1uX1N4VmduTmdUR3dm'),
  MusicGenre('Electronic', browseParams: 'ggMPOg1uX1NPTld3SDN3WGs4'),
  MusicGenre('Latin', browseParams: 'ggMPOg1uX29wWTRjMHV1dWN5'),
  MusicGenre('Metal', browseParams: 'ggMPOg1uXzdlSXhKZ0hMV1Z4'),
  MusicGenre('Reggae', browseParams: 'ggMPOg1uX1JUc2lFcDFuUUth'),
  MusicGenre('Blues', browseParams: 'ggMPOg1uX2NXUkgxdW0zUHJp'),
  MusicGenre('Folk', browseParams: 'ggMPOg1uXzBTRFBmQ3N4b0R6'),
  MusicGenre('K-Pop', browseParams: 'ggMPOg1uX0JrbjBDOFFPSzJW'),
  MusicGenre('Indie', browseParams: 'ggMPOg1uX21NWWpBbU01SDgy'),
  MusicGenre('Oldies'),
];

/// Genres that have a real YouTube Music genre page for Home chips.
final List<MusicGenre> homeGenres = List.unmodifiable(
  musicGenres.where((genre) => genre.browseEndpoint != null),
);
