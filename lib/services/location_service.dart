import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:http/http.dart' as http;

import '../models/address_model.dart';

/// Erro de GPS com uma mensagem que pode ser mostrada diretamente na tela.
class LocationException implements Exception {
  final String message;
  const LocationException(this.message);

  @override
  String toString() => message;
}

/// Indica permissão negada e se o bloqueio é permanente.
class LocationPermissionException extends LocationException {
  final bool permanentlyDenied;
  const LocationPermissionException(
    super.message, {
    this.permanentlyDenied = false,
  });
}

/// Indica que o serviço de localização do aparelho está desligado.
class LocationServiceDisabledException extends LocationException {
  const LocationServiceDisabledException()
    : super('Ative a localização do aparelho para continuar.');
}

/// Obtém a posição, converte-a em endereço e vincula coordenadas ao usuário.
class LocationService {
  final FirebaseFirestore _firestore;
  final http.Client _httpClient;

  LocationService({FirebaseFirestore? firestore, http.Client? httpClient})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _httpClient = httpClient ?? http.Client();

  /// Busca a posição atual e tenta obter seus dados postais.
  Future<({geo.Position position, AddressModel address})> detectar(
    String userId,
  ) async {
    if (!await geo.Geolocator.isLocationServiceEnabled()) {
      throw const LocationServiceDisabledException();
    }

    var permission = await geo.Geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
    }
    if (permission == geo.LocationPermission.denied) {
      throw const LocationPermissionException(
        'Permissão de localização negada.',
      );
    }
    if (permission == geo.LocationPermission.deniedForever) {
      throw const LocationPermissionException(
        'Permissão negada permanentemente. Abra as configurações do app.',
        permanentlyDenied: true,
      );
    }

    late final geo.Position position;
    try {
      position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw const LocationException(
        'A localização demorou muito. Tente novamente.',
      );
    } catch (_) {
      throw const LocationException('Não foi possível obter sua localização.');
    }

    // As coordenadas ficam vinculadas à conta mesmo se a geocodificação falhar.
    try {
      await salvarParaUsuario(userId, position);
    } on FirebaseException {
      throw const LocationException(
        'Não foi possível salvar a localização no seu perfil.',
      );
    }

    final address = await _buscarEndereco(position);
    return (position: position, address: address);
  }

  /// Usa o geocoder nativo em celular e o Photon quando o app está no Web.
  Future<AddressModel> _buscarEndereco(geo.Position position) async {
    if (kIsWeb) return _buscarEnderecoWeb(position);

    final supportsNativeGeocoding =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    if (!supportsNativeGeocoding) {
      return _enderecoVazio(position);
    }

    try {
      final placemarks = await Geocoding()
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 10));
      final place = placemarks.isEmpty ? null : placemarks.first;
      return AddressModel(
        cep: place?.postalCode?.replaceAll(RegExp(r'\D'), '') ?? '',
        street: place?.street?.trim() ?? '',
        number: place?.subThoroughfare?.trim() ?? '',
        complement: '',
        district: (place?.subLocality?.trim().isNotEmpty ?? false)
            ? place!.subLocality!.trim()
            : place?.locality?.trim() ?? '',
        city: place?.locality?.trim().isNotEmpty == true
            ? place!.locality!.trim()
            : place?.subAdministrativeArea?.trim() ?? '',
        uf: _normalizarUf(place?.administrativeArea),
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      // As coordenadas já foram salvas; os campos postais podem ser editados.
      return _enderecoVazio(position);
    }
  }

  /// Consulta o Photon para converter a posição do navegador em endereço.
  Future<AddressModel> _buscarEnderecoWeb(geo.Position position) async {
    try {
      final uri = Uri.https('photon.komoot.io', '/reverse', {
        'lat': position.latitude.toString(),
        'lon': position.longitude.toString(),
        'lang': 'pt',
        'limit': '1',
      });
      final response = await _httpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return _enderecoVazio(position);

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final features = data is Map<String, dynamic> ? data['features'] : null;
      if (features is! List || features.isEmpty) {
        return _enderecoVazio(position);
      }
      final properties = features.first is Map<String, dynamic>
          ? features.first['properties']
          : null;
      if (properties is! Map<String, dynamic>) {
        return _enderecoVazio(position);
      }

      String campo(List<String> chaves) {
        for (final chave in chaves) {
          final valor = properties[chave]?.toString().trim() ?? '';
          if (valor.isNotEmpty) return valor;
        }
        return '';
      }

      return AddressModel(
        cep: campo(['postcode']).replaceAll(RegExp(r'\D'), ''),
        street: campo(['street', 'name']),
        number: campo(['housenumber']),
        district: campo(['district', 'suburb', 'locality']),
        city: campo(['city', 'town', 'village', 'county']),
        uf: _normalizarUf(campo(['state'])),
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      // Falha de rede/serviço não bloqueia o preenchimento manual do endereço.
      return _enderecoVazio(position);
    }
  }

  AddressModel _enderecoVazio(geo.Position position) => AddressModel(
    cep: '',
    street: '',
    number: '',
    district: '',
    city: '',
    uf: '',
    latitude: position.latitude,
    longitude: position.longitude,
  );

  /// Grava as coordenadas apenas no documento do usuário autenticado.
  Future<void> salvarParaUsuario(String userId, geo.Position position) async {
    await _firestore.collection('users').doc(userId).set({
      'latitude': position.latitude,
      'longitude': position.longitude,
      'locationUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _normalizarUf(String? valor) {
    final uf = (valor ?? '').trim().toUpperCase();
    const estados = {
      'ACRE': 'AC',
      'ALAGOAS': 'AL',
      'AMAPÁ': 'AP',
      'AMAZONAS': 'AM',
      'BAHIA': 'BA',
      'CEARÁ': 'CE',
      'DISTRITO FEDERAL': 'DF',
      'ESPÍRITO SANTO': 'ES',
      'GOIÁS': 'GO',
      'MARANHÃO': 'MA',
      'MATO GROSSO': 'MT',
      'MATO GROSSO DO SUL': 'MS',
      'MINAS GERAIS': 'MG',
      'PARÁ': 'PA',
      'PARAÍBA': 'PB',
      'PARANÁ': 'PR',
      'PERNAMBUCO': 'PE',
      'PIAUÍ': 'PI',
      'RIO DE JANEIRO': 'RJ',
      'RIO GRANDE DO NORTE': 'RN',
      'RIO GRANDE DO SUL': 'RS',
      'RONDÔNIA': 'RO',
      'RORAIMA': 'RR',
      'SANTA CATARINA': 'SC',
      'SÃO PAULO': 'SP',
      'SERGIPE': 'SE',
      'TOCANTINS': 'TO',
    };
    return estados[uf] ?? (uf.length == 2 ? uf : '');
  }
}
