import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../data/models/phase8_models.dart';
import '../data/phase8_repository.dart';
import 'order_detail_screens.dart';

enum _CurbsideStage { vehicleForm, orderReady, waiting, acknowledged, complete }

/// Complete Curbside Pickup flow matching Figma `422:8466`:
/// `Curbside Pickup` → `Order Ready` (`I'm Here`) → `Waiting for Team`
/// → `Team Acknowledged` → `Handoff Complete` (`Rate your pickup`).
///
/// Note: `PUT /orders/{id}/curbside` treats `plate_last4` as optional
/// (if provided, must be exactly 4 characters).
class CurbsideFlowScreen extends ConsumerStatefulWidget {
  const CurbsideFlowScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final int orderId;
  final OrderModel? initialOrder;

  @override
  ConsumerState<CurbsideFlowScreen> createState() => _CurbsideFlowScreenState();
}

class _CurbsideFlowScreenState extends ConsumerState<CurbsideFlowScreen> {
  final _makeCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _spotCtrl = TextEditingController();

  _CurbsideStage _stage = _CurbsideStage.vehicleForm;
  CurbsideVehicleModel? _vehicle;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialOrder?.curbside;
    if (existing != null) {
      _vehicle = existing;
      _makeCtrl.text = existing.make ?? '';
      _colorCtrl.text = existing.color ?? '';
      _plateCtrl.text = existing.plateLast4 ?? '';
      _spotCtrl.text = existing.arrivalSpot ?? '';
      if (widget.initialOrder?.isCompleted == true) {
        _stage = _CurbsideStage.complete;
      } else if (existing.acknowledgedAt != null) {
        _stage = _CurbsideStage.acknowledged;
      } else if (existing.arrivedAt != null) {
        _stage = _CurbsideStage.waiting;
      } else if (existing.make != null && existing.make!.isNotEmpty) {
        _stage = _CurbsideStage.orderReady;
      }
    }
  }

  @override
  void dispose() {
    _makeCtrl.dispose();
    _colorCtrl.dispose();
    _plateCtrl.dispose();
    _spotCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveVehicle() async {
    final make = _makeCtrl.text.trim();
    final color = _colorCtrl.text.trim();
    final plate = _plateCtrl.text.trim();
    if (make.isEmpty || color.isEmpty) {
      setState(
        () => _error = 'Enter your vehicle make/model and color.',
      );
      return;
    }
    if (plate.isNotEmpty && plate.length != 4) {
      setState(
        () => _error =
            'License plate last 4 must be exactly 4 characters (or leave blank).',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await ref
          .read(phase8RepositoryProvider)
          .updateCurbside(
            orderId: widget.orderId,
            make: make,
            color: color,
            plateLast4: plate.isNotEmpty ? plate : null,
            arrivalSpot: _spotCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _vehicle = saved;
        _busy = false;
        _stage = _CurbsideStage.orderReady;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _markArrived() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final arrivedAt = await ref
          .read(phase8RepositoryProvider)
          .markArrived(widget.orderId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _vehicle = CurbsideVehicleModel(
          make: _vehicle?.make,
          color: _vehicle?.color,
          plateLast4: _vehicle?.plateLast4,
          arrivalSpot: _vehicle?.arrivalSpot,
          arrivedAt: arrivedAt ?? 'Just now',
        );
        _stage = _CurbsideStage.waiting;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _callStore() async {
    final phone = widget.initialOrder?.storePhone;
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store phone number not available.')),
      );
      return;
    }
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isNotEmpty) {
      final uri = Uri(scheme: 'tel', path: cleaned);
      try {
        final launched = await launchUrl(uri);
        if (launched) return;
      } catch (_) {
        // Fall back to copying phone number below.
      }
    }
    if (!mounted) return;
    await Clipboard.setData(ClipboardData(text: phone.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Phone copied: ${phone.trim()}')),
    );
  }

  String get _title {
    switch (_stage) {
      case _CurbsideStage.vehicleForm:
        return 'Curbside Pickup';
      case _CurbsideStage.orderReady:
        return 'Order Ready';
      case _CurbsideStage.waiting:
        return 'Waiting for Team';
      case _CurbsideStage.acknowledged:
        return 'Team Acknowledged';
      case _CurbsideStage.complete:
        return 'Handoff Complete';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: _title,
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFC62828),
                  ),
                ),
              ),
            ],
            if (_stage == _CurbsideStage.vehicleForm) _buildVehicleForm(),
            if (_stage == _CurbsideStage.orderReady) _buildOrderReady(),
            if (_stage == _CurbsideStage.waiting ||
                _stage == _CurbsideStage.acknowledged)
              _buildProgressStage(),
            if (_stage == _CurbsideStage.complete) _buildCompleteStage(),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF3FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Tell us what you drive so we can find you quickly.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _InputField(
          label: 'Vehicle make & model',
          hint: 'Toyota Camry',
          controller: _makeCtrl,
        ),
        const SizedBox(height: 12),
        _InputField(
          label: 'Color',
          hint: 'Silver',
          controller: _colorCtrl,
        ),
        const SizedBox(height: 12),
        _InputField(
          label: 'License plate last 4 (optional)',
          hint: '1234',
          controller: _plateCtrl,
          maxLength: 4,
        ),
        const SizedBox(height: 12),
        _InputField(
          label: 'Parking spot (optional)',
          hint: 'e.g. Spot 3',
          controller: _spotCtrl,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _busy ? null : _saveVehicle,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            child: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Save & continue',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderReady() {
    final label = widget.initialOrder?.displayNumber ?? '#${widget.orderId}';
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.actionPrimary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'READY FOR CURBSIDE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Order $label',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.directions_car_outlined, color: AppColors.gray2),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _vehicle?.displayLabel ?? 'Vehicle saved',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    if (_vehicle?.arrivalSpot != null &&
                        _vehicle!.arrivalSpot!.isNotEmpty)
                      Text(
                        _vehicle!.arrivalSpot!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _stage = _CurbsideStage.vehicleForm),
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    color: AppColors.actionPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _busy ? null : _markArrived,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            child: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    "I'm Here",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Tap when you've parked so the team can bring your order out.",
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
      ],
    );
  }

  Widget _buildProgressStage() {
    final ack = _stage == _CurbsideStage.acknowledged;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ack ? AppColors.successBannerBg : const Color(0xFFEAF3FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            ack
                ? '${_vehicle?.staffName ?? 'A team member'} is bringing your order out.'
                : "We know you're here. A team member will be right out.",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ack ? AppColors.actionPrimary : const Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _StepRow(
                done: true,
                title: 'You arrived',
                subtitle: _vehicle?.arrivedAt ?? 'Recorded',
              ),
              const SizedBox(height: 12),
              _StepRow(
                done: ack,
                number: '2',
                title: 'Team member on the way',
                subtitle: ack ? 'Acknowledged' : 'Waiting...',
              ),
              const SizedBox(height: 12),
              const _StepRow(
                done: false,
                number: '3',
                title: 'Handoff',
                subtitle: 'Pending',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton(
            onPressed: _callStore,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            child: const Text(
              'Call store',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.labelPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompleteStage() {
    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.successBannerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check,
            size: 36,
            color: AppColors.actionPrimary,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Order handed off',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Thanks for picking up with us. Enjoy your order!',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Rate your pickup',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => showOrderRatingSheet(
                  context,
                  ref,
                  orderId: widget.orderId,
                  isPickup: true,
                ),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Rate',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () => context.go('/home'),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            child: const Text(
              'Done',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.label,
    required this.hint,
    required this.controller,
    this.maxLength,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLength: maxLength,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            filled: true,
            fillColor: const Color(0xFFF2F2F7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.done,
    required this.title,
    required this.subtitle,
    this.number = '1',
  });

  final bool done;
  final String title;
  final String subtitle;
  final String number;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done ? AppColors.successBannerBg : const Color(0xFFFFF8DB),
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(
                  Icons.check,
                  size: 15,
                  color: AppColors.actionPrimary,
                )
              : Text(
                  number,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandOliveHeading,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.labelVibrantSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
