/// عنصر من المتعلقات الشخصية.
///
/// لو [exitAt] بـ null يبقى العنصر لسه "جوه" (في القايمة الحالية)،
/// ولو له قيمة يبقى اتسجل خروجه واتنقل للسجل.
class Item {
  Item({
    required this.id,
    required this.name,
    this.quantity = 1,
    this.notes = '',
    required this.entryAt,
    this.exitAt,
    this.photo,
  });

  final String id;
  String name;
  int quantity;
  String notes;
  DateTime entryAt;
  DateTime? exitAt;

  /// اسم ملف الصورة (لو فيه صورة للحاجة).
  String? photo;

  bool get isInside => exitAt == null;

  Item copy() => Item(
        id: id,
        name: name,
        quantity: quantity,
        notes: notes,
        entryAt: entryAt,
        exitAt: exitAt,
        photo: photo,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'notes': notes,
        'entryAt': entryAt.toUtc().toIso8601String(),
        'exitAt': exitAt?.toUtc().toIso8601String(),
        if (photo != null) 'photo': photo,
      };

  factory Item.fromJson(Map<String, dynamic> json) => Item(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        notes: (json['notes'] as String?) ?? '',
        entryAt: DateTime.parse(json['entryAt'] as String).toLocal(),
        exitAt: json['exitAt'] == null
            ? null
            : DateTime.parse(json['exitAt'] as String).toLocal(),
        photo: json['photo'] as String?,
      );
}
