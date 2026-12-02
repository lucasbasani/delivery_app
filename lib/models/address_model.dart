import '../utils/formatters.dart';

class AddressModel {
  final String? id; // id do documento no Firestore (null antes de salvar)
  final String label; // apelido: Casa, Trabalho...
  final String cep; // só dígitos
  final String street;
  final String number;
  final String complement;
  final String district;
  final String city;
  final String uf;
  final double? latitude;
  final double? longitude;

  AddressModel({
    this.id,
    this.label = '',
    required this.cep,
    required this.street,
    required this.number,
    this.complement = '',
    required this.district,
    required this.city,
    required this.uf,
    this.latitude,
    this.longitude,
  });

  /// Linha única para mostrar o endereço nas listas e no pedido.
  String get summary {
    final comp = complement.isNotEmpty ? ' - $complement' : '';
    return '$street, $number$comp - $district, $city/$uf · CEP ${formatCep(cep)}';
  }

  factory AddressModel.fromMap(String? id, Map<String, dynamic> map) {
    return AddressModel(
      id: id,
      label: map['label'] ?? '',
      cep: map['cep'] ?? '',
      street: map['street'] ?? '',
      number: map['number'] ?? '',
      complement: map['complement'] ?? '',
      district: map['district'] ?? '',
      city: map['city'] ?? '',
      uf: map['uf'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'cep': cep,
      'street': street,
      'number': number,
      'complement': complement,
      'district': district,
      'city': city,
      'uf': uf,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }

  AddressModel copyWith({
    String? id,
    String? label,
    String? cep,
    String? street,
    String? number,
    String? complement,
    String? district,
    String? city,
    String? uf,
    double? latitude,
    double? longitude,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      cep: cep ?? this.cep,
      street: street ?? this.street,
      number: number ?? this.number,
      complement: complement ?? this.complement,
      district: district ?? this.district,
      city: city ?? this.city,
      uf: uf ?? this.uf,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}
