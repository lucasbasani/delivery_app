import 'package:flutter/foundation.dart';

import '../models/address_model.dart';
import '../services/cep_service.dart';

/// Mantém o estado da última consulta ao ViaCEP.
class CepProvider extends ChangeNotifier {
  final CepService _service;
  CepProvider(this._service);

  bool _isLoading = false;
  String? _error;
  AddressModel? _result;

  bool get isLoading => _isLoading;
  String? get error => _error;
  AddressModel? get result => _result;

  /// Consulta o serviço e publica o resultado ou uma mensagem amigável.
  Future<AddressModel?> buscarCep(String cep) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _result = await _service.buscarCep(cep);
      return _result;
    } on CepException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
