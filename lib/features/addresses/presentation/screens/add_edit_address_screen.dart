import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../data/models/address_model.dart';
import '../providers/addresses_controller.dart';

/// Add / Edit Address screen strictly matching Figma `238:4055`.
///
/// Wires `Delivery instructions` to the API v1.14.0 `instructions` field
/// (optional text, max 500 characters).
class AddEditAddressScreen extends ConsumerStatefulWidget {
  const AddEditAddressScreen({super.key, this.existing});

  final AddressModel? existing;

  @override
  ConsumerState<AddEditAddressScreen> createState() =>
      _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends ConsumerState<AddEditAddressScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _line1Ctrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _zipCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _line2Ctrl;
  late final TextEditingController _gateCodeCtrl;
  late final TextEditingController _instructionsCtrl;

  String _selectedLabel = 'Home';
  bool _isDefault = false;
  bool _isSaving = false;
  String? _errorMessage;

  static const _labels = ['Home', 'Work', 'Other'];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _line1Ctrl = TextEditingController(text: e?.line1 ?? '');
    _cityCtrl = TextEditingController(text: e?.city ?? '');
    _stateCtrl = TextEditingController(text: e?.state ?? '');
    _zipCtrl = TextEditingController(text: e?.zip ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _line2Ctrl = TextEditingController(text: e?.line2 ?? '');
    _gateCodeCtrl = TextEditingController(text: e?.gateCode ?? '');
    _instructionsCtrl = TextEditingController(text: e?.instructions ?? '');
    if (e?.label != null && _labels.contains(e!.label)) {
      _selectedLabel = e.label!;
    }
    _isDefault = e?.isDefault ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _line1Ctrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _zipCtrl.dispose();
    _phoneCtrl.dispose();
    _line2Ctrl.dispose();
    _gateCodeCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    FocusScope.of(context).unfocus();
    if (_nameCtrl.text.trim().isEmpty ||
        _line1Ctrl.text.trim().isEmpty ||
        _cityCtrl.text.trim().isEmpty ||
        _stateCtrl.text.trim().isEmpty ||
        _zipCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Please complete all required fields.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final payload = AddressModel(
      id: widget.existing?.id ?? 0,
      label: _selectedLabel,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      line1: _line1Ctrl.text.trim(),
      line2: _line2Ctrl.text.trim().isEmpty ? null : _line2Ctrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      zip: _zipCtrl.text.trim(),
      gateCode: _gateCodeCtrl.text.trim().isEmpty
          ? null
          : _gateCodeCtrl.text.trim(),
      instructions: _instructionsCtrl.text.trim().isEmpty
          ? null
          : _instructionsCtrl.text.trim(),
      isDefault: _isDefault,
    ).toPayload();

    try {
      final ctrl = ref.read(addressesControllerProvider.notifier);
      if (_isEdit) {
        await ctrl.updateAddress(widget.existing!.id, payload);
      } else {
        await ctrl.addAddress(payload);
      }
      if (!mounted) return;
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      size: 28,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  Text(
                    _isEdit ? 'Edit address' : 'Add address',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  const _SectionLabel('REQUIRED'),
                  const SizedBox(height: 10),
                  _LabeledInput(
                    label: 'Recipient name *',
                    hint: 'Name',
                    controller: _nameCtrl,
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    label: 'Street address *',
                    hint: 'e.g. 2118 Thornridge Cir.',
                    controller: _line1Ctrl,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledInput(
                          label: 'City *',
                          hint: 'Austin',
                          controller: _cityCtrl,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 78,
                        child: _LabeledInput(
                          label: 'State *',
                          hint: 'TX',
                          controller: _stateCtrl,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    label: 'ZIP code *',
                    hint: '78701',
                    controller: _zipCtrl,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    label: 'Contact phone *',
                    hint: '(555) 123-4567',
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(color: AppColors.separatorVibrant),
                  ),

                  const _SectionLabel('OPTIONAL DETAILS'),
                  const SizedBox(height: 10),
                  _LabeledInput(
                    label: 'Apartment / unit / building',
                    hint: 'e.g. Apt 4B, Building C',
                    controller: _line2Ctrl,
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    label: 'Gate / access code',
                    hint: 'e.g. #4521',
                    controller: _gateCodeCtrl,
                  ),
                  const SizedBox(height: 12),
                  _LabeledInput(
                    label: 'Delivery instructions',
                    hint: 'e.g. Leave at front desk, call when outside',
                    controller: _instructionsCtrl,
                    maxLength: 500,
                  ),

                  const SizedBox(height: 18),
                  const _SectionLabel('SAVE AS'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (int i = 0; i < _labels.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        _LabelChip(
                          label: _labels[i],
                          selected: _selectedLabel == _labels[i],
                          onTap: () =>
                              setState(() => _selectedLabel = _labels[i]),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Set as default address',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                      Switch(
                        value: _isDefault,
                        activeTrackColor: AppColors.actionPrimary,
                        onChanged: (v) => setState(() => _isDefault = v),
                      ),
                    ],
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    AuthErrorBanner(message: _errorMessage!),
                  ],

                  const SizedBox(height: 18),
                  AuthPrimaryButton(
                    label: 'Save address',
                    isLoading: _isSaving,
                    onPressed: _onSave,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: AppColors.labelSecondary,
      ),
    );
  }
}

class _LabeledInput extends StatelessWidget {
  const _LabeledInput({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.maxLength,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.legalText.copyWith(
            fontSize: 13,
            color: AppColors.textSecondaryAccessible,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF2F2F7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: maxLength,
            style: const TextStyle(fontSize: 15, color: AppColors.labelPrimary),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              counterText: '',
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 15,
                color: AppColors.labelVibrantSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.actionPrimary : AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected
                ? AppColors.actionPrimary
                : AppColors.buttonOutlineBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}
