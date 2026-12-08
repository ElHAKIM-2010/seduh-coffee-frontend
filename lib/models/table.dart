class AppTable {
  final int id;
  final String number;
  final int capacity;
  final String status;

  const AppTable({
    required this.id,
    required this.number,
    required this.capacity,
    required this.status,
  });

  bool get isAvailable => status == 'available';

  factory AppTable.fromJson(Map<String, dynamic> json) {
    return AppTable(
      id: int.parse(json['id'].toString()),
      number: json['number'].toString(),
      capacity: int.parse(json['capacity'].toString()),
      status: json['status']?.toString() ?? 'available',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'capacity': capacity,
    'status': status,
  };
}
