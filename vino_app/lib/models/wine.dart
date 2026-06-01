enum WineType { tinto, blanco, rosado, espumoso, dulce }

extension WineTypeExtension on WineType {
  String get label {
    switch (this) {
      case WineType.tinto:
        return 'Tinto';
      case WineType.blanco:
        return 'Blanco';
      case WineType.rosado:
        return 'Rosado';
      case WineType.espumoso:
        return 'Espumoso';
      case WineType.dulce:
        return 'Dulce';
    }
  }

  String get emoji {
    switch (this) {
      case WineType.tinto:
        return '🍷';
      case WineType.blanco:
        return '🥂';
      case WineType.rosado:
        return '🌸';
      case WineType.espumoso:
        return '✨';
      case WineType.dulce:
        return '🍯';
    }
  }
}

class Wine {
  final String id;
  final String name;
  final String winery;
  final String region;
  final String country;
  final WineType type;
  final int year;
  final double rating;
  final String description;
  final List<String> grapes;
  final List<String> pairings;
  final List<String> aromas;
  final double? price;
  final bool isInCellar;
  final int? cellarQuantity;
  final DateTime? dateAdded;
  final String? imageUrl;
  final int? drinkFrom;
  final int? drinkUntil;
  final String? purchaseUrl;

  Wine({
    required this.id,
    required this.name,
    required this.winery,
    required this.region,
    required this.country,
    required this.type,
    required this.year,
    required this.rating,
    required this.description,
    required this.grapes,
    required this.pairings,
    required this.aromas,
    this.price,
    this.isInCellar = false,
    this.cellarQuantity,
    this.dateAdded,
    this.imageUrl,
    this.drinkFrom,
    this.drinkUntil,
    this.purchaseUrl,
  });

  Wine copyWith({
    String? id,
    String? name,
    String? winery,
    String? region,
    String? country,
    WineType? type,
    int? year,
    double? rating,
    String? description,
    List<String>? grapes,
    List<String>? pairings,
    List<String>? aromas,
    double? price,
    bool? isInCellar,
    int? cellarQuantity,
    DateTime? dateAdded,
    String? imageUrl,
    int? drinkFrom,
    int? drinkUntil,
    String? purchaseUrl,
  }) {
    return Wine(
      id: id ?? this.id,
      name: name ?? this.name,
      winery: winery ?? this.winery,
      region: region ?? this.region,
      country: country ?? this.country,
      type: type ?? this.type,
      year: year ?? this.year,
      rating: rating ?? this.rating,
      description: description ?? this.description,
      grapes: grapes ?? this.grapes,
      pairings: pairings ?? this.pairings,
      aromas: aromas ?? this.aromas,
      price: price ?? this.price,
      isInCellar: isInCellar ?? this.isInCellar,
      cellarQuantity: cellarQuantity ?? this.cellarQuantity,
      dateAdded: dateAdded ?? this.dateAdded,
      imageUrl: imageUrl ?? this.imageUrl,
      drinkFrom: drinkFrom ?? this.drinkFrom,
      drinkUntil: drinkUntil ?? this.drinkUntil,
      purchaseUrl: purchaseUrl ?? this.purchaseUrl,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'winery': winery,
        'region': region,
        'country': country,
        'type': type.index,
        'year': year,
        'rating': rating,
        'description': description,
        'grapes': grapes,
        'pairings': pairings,
        'aromas': aromas,
        'price': price,
        'isInCellar': isInCellar,
        'cellarQuantity': cellarQuantity,
        'dateAdded': dateAdded?.toIso8601String(),
        'imageUrl': imageUrl,
        'drinkFrom': drinkFrom,
        'drinkUntil': drinkUntil,
        'purchaseUrl': purchaseUrl,
      };

  factory Wine.fromFirestore(String id, Map<String, dynamic> d) => Wine(
        id: id,
        name: d['name'],
        winery: d['winery'],
        region: d['region'],
        country: d['country'],
        type: WineType.values[(d['type'] as int? ?? 0).clamp(0, WineType.values.length - 1)],
        year: d['year'],
        rating: (d['rating'] as num).toDouble(),
        description: d['description'],
        grapes: List<String>.from(d['grapes']),
        pairings: List<String>.from(d['pairings']),
        aromas: List<String>.from(d['aromas']),
        price: d['price'] != null ? (d['price'] as num).toDouble() : null,
        isInCellar: d['isInCellar'] ?? true,
        cellarQuantity: d['cellarQuantity'],
        dateAdded:
            d['dateAdded'] != null ? DateTime.parse(d['dateAdded']) : null,
        imageUrl: d['imageUrl'] as String?,
        drinkFrom: d['drinkFrom'] as int?,
        drinkUntil: d['drinkUntil'] as int?,
        purchaseUrl: d['purchaseUrl'] as String?,
      );
}
