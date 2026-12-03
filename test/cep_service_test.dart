import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:restaurante_app/services/cep_service.dart';

void main() {
  group('CepService', () {
    test('sanitiza CEP com máscara', () {
      expect(CepService.sanitizarCep('84010-330'), '84010330');
    });

    test('mapeia a resposta do ViaCEP para o endereço', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/ws/84010330/json/');
        return http.Response.bytes(
          utf8.encode('''{
            "cep": "84010-330",
            "logradouro": "Rua XV de Novembro",
            "complemento": "lado par",
            "bairro": "Centro",
            "localidade": "Ponta Grossa",
            "uf": "PR"
          }'''),
          200,
        );
      });
      final service = CepService(client: client);

      final address = await service.buscarCep('84010-330');

      expect(address?.cep, '84010330');
      expect(address?.street, 'Rua XV de Novembro');
      expect(address?.complement, 'lado par');
      expect(address?.district, 'Centro');
      expect(address?.city, 'Ponta Grossa');
      expect(address?.uf, 'PR');
    });

    test('rejeita CEP com quantidade incorreta de dígitos', () async {
      final service = CepService(
        client: MockClient((_) async {
          fail('Não deveria fazer uma requisição');
        }),
      );

      await expectLater(
        service.buscarCep('12345'),
        throwsA(isA<CepException>()),
      );
    });
  });
}
