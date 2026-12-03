import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/address_model.dart';
import '../providers/cep_provider.dart';
import '../utils/validators.dart';
import 'custom_text_field.dart';

/// Agrupa os controllers dos campos de endereço.
/// É usado tanto no checkout quanto no cadastro de endereços salvos.
class AddressControllers {
  final cep = TextEditingController();
  final street = TextEditingController();
  final number = TextEditingController();
  final complement = TextEditingController();
  final district = TextEditingController();
  final city = TextEditingController();
  String? uf;
  double? latitude;
  double? longitude;

  /// Preenche os campos com um endereço existente.
  void fill(AddressModel address) {
    cep.text = address.cep;
    street.text = address.street;
    number.text = address.number;
    complement.text = address.complement;
    district.text = address.district;
    city.text = address.city;
    // O dropdown só aceita um valor que esteja na lista de UFs
    uf = Validators.ufs.contains(address.uf) ? address.uf : null;
    latitude = address.latitude;
    longitude = address.longitude;
  }

  /// Monta o modelo com o que foi digitado (chamar após validar o Form).
  AddressModel toModel({String? id, String label = ''}) {
    return AddressModel(
      id: id,
      label: label,
      cep: Validators.onlyDigits(cep.text),
      street: street.text.trim(),
      number: number.text.trim().toUpperCase(),
      complement: complement.text.trim(),
      district: district.text.trim(),
      city: city.text.trim(),
      uf: uf ?? '',
      latitude: latitude,
      longitude: longitude,
    );
  }

  void dispose() {
    cep.dispose();
    street.dispose();
    number.dispose();
    complement.dispose();
    district.dispose();
    city.dispose();
  }
}

/// Campos de endereço com validação. Deve ficar dentro de um `Form`.
class AddressFormFields extends StatefulWidget {
  final AddressControllers controllers;
  final ValueChanged<String?> onUfChanged;

  const AddressFormFields({
    super.key,
    required this.controllers,
    required this.onUfChanged,
  });

  @override
  State<AddressFormFields> createState() => _AddressFormFieldsState();
}

class _AddressFormFieldsState extends State<AddressFormFields> {
  final FocusNode _numberFocus = FocusNode();
  String? _lastLookedUpCep;

  @override
  void dispose() {
    _numberFocus.dispose();
    super.dispose();
  }

  Future<void> _lookupCep({bool showError = true}) async {
    final cep = Validators.onlyDigits(widget.controllers.cep.text);
    if (cep.length != 8 || cep == _lastLookedUpCep) return;
    _lastLookedUpCep = cep;
    final provider = context.read<CepProvider>();
    final address = await provider.buscarCep(cep);
    if (!mounted || Validators.onlyDigits(widget.controllers.cep.text) != cep) {
      return;
    }
    if (address == null) {
      _lastLookedUpCep = null;
      if (showError && provider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.error!), backgroundColor: Colors.red),
        );
      }
      return;
    }
    final fields = widget.controllers;
    // A resposta não substitui dados já digitados manualmente.
    if (address.street.isNotEmpty && fields.street.text.trim().isEmpty) {
      fields.street.text = address.street;
    }
    if (address.district.isNotEmpty && fields.district.text.trim().isEmpty) {
      fields.district.text = address.district;
    }
    if (address.city.isNotEmpty && fields.city.text.trim().isEmpty) {
      fields.city.text = address.city;
    }
    if (address.complement.isNotEmpty &&
        fields.complement.text.trim().isEmpty) {
      fields.complement.text = address.complement;
    }
    if (Validators.ufs.contains(address.uf)) {
      fields.uf = address.uf;
      widget.onUfChanged(address.uf);
    }
    setState(() {});
    _numberFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<CepProvider>().isLoading;
    return Column(
      children: [
        CustomTextField(
          controller: widget.controllers.cep,
          label: 'CEP',
          hint: 'Somente números',
          prefixIcon: Icons.markunread_mailbox_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          validator: Validators.cep,
          suffixIcon: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Buscar CEP',
                  onPressed: () => _lookupCep(),
                  icon: const Icon(Icons.search),
                ),
          onChanged: (value) {
            final digits = Validators.onlyDigits(value);
            if (digits.length < 8) _lastLookedUpCep = null;
            if (digits.length == 8) _lookupCep();
          },
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: widget.controllers.street,
          label: 'Rua',
          prefixIcon: Icons.signpost_outlined,
          textCapitalization: TextCapitalization.words,
          validator: (v) => Validators.requiredField(v, 'a rua'),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: CustomTextField(
                controller: widget.controllers.number,
                focusNode: _numberFocus,
                label: 'Número',
                hint: 'Ex.: 410 ou S/N',
                prefixIcon: Icons.tag,
                validator: Validators.houseNumber,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: CustomTextField(
                controller: widget.controllers.complement,
                label: 'Complemento',
                hint: 'Opcional',
                prefixIcon: Icons.apartment_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: widget.controllers.district,
          label: 'Bairro',
          prefixIcon: Icons.location_city_outlined,
          textCapitalization: TextCapitalization.words,
          validator: (v) => Validators.requiredField(v, 'o bairro'),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: CustomTextField(
                controller: widget.controllers.city,
                label: 'Cidade',
                prefixIcon: Icons.map_outlined,
                textCapitalization: TextCapitalization.words,
                validator: (v) => Validators.requiredField(v, 'a cidade'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                // A key muda quando o endereço é preenchido por código,
                // para o campo exibir o novo estado.
                key: ValueKey('uf-${widget.controllers.uf}'),
                initialValue: widget.controllers.uf,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'UF'),
                items: Validators.ufs
                    .map((uf) => DropdownMenuItem(value: uf, child: Text(uf)))
                    .toList(),
                validator: Validators.uf,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: widget.onUfChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
