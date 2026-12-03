import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/address_model.dart';

/// Erro amigável para CEP malformado ou falha ao consultar o ViaCEP.
class CepException implements Exception {
  final String message;
  const CepException(this.message);

  @override
  String toString() => message;
}

/// Informa que o CEP existe no formato correto, mas não foi encontrado.
class CepNaoEncontradoException extends CepException {
  const CepNaoEncontradoException([super.message = 'CEP não encontrado.']);
}

/// Consulta o ViaCEP e converte a resposta para o modelo do aplicativo.
class CepService {
  final http.Client _client;
  final Duration timeout;

  CepService({http.Client? client, this.timeout = const Duration(seconds: 10)})
    : _client = client ?? http.Client();

  /// Mantém apenas dígitos e valida que o CEP contém exatamente oito.
  static String sanitizarCep(String cep) => cep.replaceAll(RegExp(r'\D'), '');

  /// Busca o CEP; retorna `null` somente quando não há CEP informado.
  Future<AddressModel?> buscarCep(String cep) async {
    final digits = sanitizarCep(cep);
    if (digits.isEmpty) return null;
    if (digits.length != 8) {
      throw const CepException('Digite um CEP válido com 8 dígitos.');
    }

    try {
      final response = await _client
          .get(Uri.https('viacep.com.br', '/ws/$digits/json/'))
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw const CepException(
          'Não foi possível consultar o CEP. Tente novamente.',
        );
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) {
        throw const CepException('A resposta do serviço de CEP é inválida.');
      }
      if (data['erro'] == true) throw const CepNaoEncontradoException();

      return AddressModel(
        cep: sanitizarCep(data['cep']?.toString() ?? digits),
        street: data['logradouro']?.toString() ?? '',
        number: '',
        district: data['bairro']?.toString() ?? '',
        city: data['localidade']?.toString() ?? '',
        uf: data['uf']?.toString() ?? '',
        complement: data['complemento']?.toString() ?? '',
      );
    } on CepException {
      rethrow;
    } on TimeoutException {
      throw const CepException(
        'A consulta do CEP demorou muito. Tente novamente.',
      );
    } on http.ClientException {
      throw const CepException(
        'Sem conexão com a internet para consultar o CEP.',
      );
    } on FormatException {
      throw const CepException(
        'Não foi possível interpretar a resposta do CEP.',
      );
    } catch (_) {
      throw const CepException(
        'Sem conexão com a internet para consultar o CEP.',
      );
    }
  }
}
