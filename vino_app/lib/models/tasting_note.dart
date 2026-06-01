class TastingNote {
  final String id;
  final String wineId;
  final String wineName;
  final String winery;
  final int wineYear;
  final DateTime date;
  final double rating;
  final String notes;
  final List<String> flavors;
  final String occasion;
  final String? companionFood;

  TastingNote({
    required this.id,
    required this.wineId,
    required this.wineName,
    required this.winery,
    required this.wineYear,
    required this.date,
    required this.rating,
    required this.notes,
    required this.flavors,
    required this.occasion,
    this.companionFood,
  });

  Map<String, dynamic> toFirestore() => {
        'wineId': wineId,
        'wineName': wineName,
        'winery': winery,
        'wineYear': wineYear,
        'date': date.toIso8601String(),
        'rating': rating,
        'notes': notes,
        'flavors': flavors,
        'occasion': occasion,
        'companionFood': companionFood,
      };

  factory TastingNote.fromFirestore(String id, Map<String, dynamic> d) =>
      TastingNote(
        id: id,
        wineId: d['wineId'],
        wineName: d['wineName'],
        winery: d['winery'],
        wineYear: d['wineYear'],
        date: DateTime.parse(d['date']),
        rating: (d['rating'] as num).toDouble(),
        notes: d['notes'],
        flavors: List<String>.from(d['flavors']),
        occasion: d['occasion'],
        companionFood: d['companionFood'],
      );
}
