import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cep_provider.dart';
import '../providers/location_provider.dart';
import '../utils/validators.dart';
import 'address_form_fields.dart';

/// Botão compartilhado para localizar o usuário e preencher o endereço.
class CurrentLocationButton extends StatefulWidget {
  final AddressControllers controllers;
  final ValueChanged<String?> onUfChanged;

  const CurrentLocationButton({
    super.key,
    required this.controllers,
    required this.onUfChanged,
  });

  @override
  State<CurrentLocationButton> createState() => _CurrentLocationButtonState();
}

class _CurrentLocationButtonState extends State<CurrentLocationButton> {
  Future<void> _useLocation() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entre na sua conta para usar a localização.'),
        ),
      );
      return;
    }

    final locationProvider = context.read<LocationProvider>();
    var address = await locationProvider.detectar(uid);
    if (!mounted) return;
    if (address == null) {
      await _showLocationError(locationProvider);
      return;
    }

    if (address.cep.length == 8) {
      final cepProvider = context.read<CepProvider>();
      final cepAddress = await cepProvider.buscarCep(address.cep);
      if (!mounted) return;
      if (cepAddress == null && cepProvider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cepProvider.error!),
            backgroundColor: Colors.red,
          ),
        );
      } else if (cepAddress != null) {
        address = address.copyWith(
          cep: cepAddress.cep,
          street: cepAddress.street.isNotEmpty
              ? cepAddress.street
              : address.street,
          district: cepAddress.district.isNotEmpty
              ? cepAddress.district
              : address.district,
          city: cepAddress.city.isNotEmpty ? cepAddress.city : address.city,
          uf: cepAddress.uf.isNotEmpty ? cepAddress.uf : address.uf,
          complement: cepAddress.complement.isNotEmpty
              ? cepAddress.complement
              : address.complement,
        );
      }
    }

    final fields = widget.controllers;
    if (address.cep.isNotEmpty) fields.cep.text = address.cep;
    if (address.street.isNotEmpty) fields.street.text = address.street;
    if (address.number.isNotEmpty) fields.number.text = address.number;
    if (address.complement.isNotEmpty) {
      fields.complement.text = address.complement;
    }
    if (address.district.isNotEmpty) fields.district.text = address.district;
    if (address.city.isNotEmpty) fields.city.text = address.city;
    fields.latitude = address.latitude;
    fields.longitude = address.longitude;
    fields.uf = Validators.ufs.contains(address.uf) ? address.uf : null;
    widget.onUfChanged(fields.uf);
  }

  Future<void> _showLocationError(LocationProvider provider) async {
    if (provider.permanentlyDenied || provider.serviceDisabled) {
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            provider.serviceDisabled
                ? 'Localização desativada'
                : 'Permissão necessária',
          ),
          content: Text(
            provider.error ?? 'Verifique as configurações do aparelho.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Agora não'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Abrir configurações'),
            ),
          ],
        ),
      );
      if (!mounted || openSettings != true) return;
      if (provider.serviceDisabled) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.openAppSettings();
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          provider.error ?? 'Não foi possível obter a localização.',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final isCepLoading = context.watch<CepProvider>().isLoading;
    final address = location.address;
    final isLoading = location.isLoading || isCepLoading;
    final summary = address == null
        ? ''
        : [
            address.street,
            address.district,
            [
              address.city,
              address.uf,
            ].where((part) => part.isNotEmpty).join('/'),
          ].where((part) => part.isNotEmpty).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: isLoading ? null : _useLocation,
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: Text(
            isLoading
                ? 'Obtendo localização...'
                : 'Usar minha localização atual',
          ),
        ),
        if (address != null) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Localização atual'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.isEmpty
                        ? 'Endereço não disponível; preencha os campos manualmente.'
                        : summary,
                  ),
                  if (kIsWeb)
                    const Text(
                      'Dados cartográficos © OpenStreetMap contributors (Photon).',
                      style: TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
