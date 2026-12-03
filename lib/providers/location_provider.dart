import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' show Position;

import '../models/address_model.dart';
import '../services/location_service.dart';

/// Controla carregamento e resultado da localização atual.
class LocationProvider extends ChangeNotifier {
  final LocationService _service;
  LocationProvider(this._service);

  bool _isLoading = false;
  String? _error;
  Position? _position;
  AddressModel? _address;
  bool _permanentlyDenied = false;
  bool _serviceDisabled = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  Position? get position => _position;
  AddressModel? get address => _address;
  bool get permanentlyDenied => _permanentlyDenied;
  bool get serviceDisabled => _serviceDisabled;

  /// Obtém a localização e salva suas coordenadas no perfil do usuário.
  Future<AddressModel?> detectar(String userId) async {
    _isLoading = true;
    _error = null;
    _permanentlyDenied = false;
    _serviceDisabled = false;
    notifyListeners();
    try {
      final result = await _service.detectar(userId);
      _position = result.position;
      _address = result.address;
      return _address;
    } on LocationPermissionException catch (e) {
      _permanentlyDenied = e.permanentlyDenied;
      _error = e.message;
    } on LocationServiceDisabledException catch (e) {
      _serviceDisabled = true;
      _error = e.message;
    } on LocationException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Não foi possível salvar a localização no perfil.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }
}
