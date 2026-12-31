import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../../stores/presentation/providers/stores_providers.dart';
import '../../data/catalog_repository.dart';
import '../../data/models/catalog_models.dart';
import '../providers/catalog_providers.dart';
import 'conditional_product_info_screen.dart';

enum _BarcodeFlowState {
  prePermission,
  scanning,
  manualEntry,
  cameraUnavailable,
  lookingUp,
  found,
  multipleMatches,
  notFound,
  lookupError,
  saveToList,
}

/// Complete Barcode Scanner flow strictly matching Figma `411:24403`
/// (pre-permission, live scan view, product found, multiple matches,
/// lookup error retry, not found recovery, save-to-list shell, and
/// camera denied/unavailable manual entry recovery).
///
/// Wired live to `GET /products/barcode/{code}`.
/// Cart add (Phase 7) and Shopping lists (Phase 9) show honest phase notices
/// instead of fake local data.
class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  _BarcodeFlowState _state = _BarcodeFlowState.prePermission;
  MobileScannerController? _scannerController;
  final TextEditingController _manualCtrl = TextEditingController();

  bool _torchOn = false;
  bool _isLookingUp = false;
  String _lastBarcode = '';
  String? _errorMessage;
  List<ProductItemModel> _matches = const [];
  ProductItemModel? _selectedProduct;

  @override
  void dispose() {
    _scannerController?.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  String _shortStoreName(String fullName) {
    if (fullName.contains('—')) {
      return fullName.split('—').last.trim();
    }
    if (fullName.contains(' - ')) {
      return fullName.split(' - ').last.trim();
    }
    return fullName;
  }

  void _disposeScanner() {
    _scannerController?.dispose();
    _scannerController = null;
    _torchOn = false;
  }

  Future<void> _requestCameraAndScan() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (!mounted) return;

    if (!status.isGranted) {
      _disposeScanner();
      setState(() {
        _manualCtrl.text = _lastBarcode;
        _state = _BarcodeFlowState.cameraUnavailable;
      });
      return;
    }

    _disposeScanner();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    setState(() {
      _torchOn = false;
      _errorMessage = null;
      _state = _BarcodeFlowState.scanning;
    });
  }

  Future<void> _toggleTorch() async {
    final controller = _scannerController;
    if (controller == null) return;
    try {
      await controller.toggleTorch();
      if (!mounted) return;
      setState(() => _torchOn = !_torchOn);
    } catch (_) {
      // Device may lack a torch; ignore safely.
    }
  }

  void _openManualEntry() {
    _disposeScanner();
    setState(() {
      _manualCtrl.text = _lastBarcode;
      _errorMessage = null;
      _state = _BarcodeFlowState.manualEntry;
    });
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_isLookingUp || _state != _BarcodeFlowState.scanning) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _lookupBarcode(raw);
        return;
      }
    }
  }

  Future<void> _lookupBarcode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) {
      setState(() => _errorMessage = 'Please enter a valid barcode number.');
      return;
    }

    FocusScope.of(context).unfocus();
    _disposeScanner();

    setState(() {
      _isLookingUp = true;
      _lastBarcode = code;
      _errorMessage = null;
      _matches = const [];
      _selectedProduct = null;
      _state = _BarcodeFlowState.lookingUp;
    });

    try {
      final storeId = await ref.read(effectiveStoreIdProvider.future);
      if (storeId == null) {
        if (!mounted) return;
        setState(() {
          _isLookingUp = false;
          _errorMessage = 'Please select a store before checking a barcode.';
          _state = _BarcodeFlowState.lookupError;
        });
        return;
      }
      final results = await ref
          .read(catalogRepositoryProvider)
          .lookupByBarcode(code: code, storeId: storeId);

      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        if (results.isEmpty) {
          _state = _BarcodeFlowState.notFound;
        } else if (results.length == 1) {
          _selectedProduct = results.first;
          _state = _BarcodeFlowState.found;
        } else {
          _matches = results;
          _state = _BarcodeFlowState.multipleMatches;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        _errorMessage = e.message;
        _state = _BarcodeFlowState.lookupError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        _errorMessage =
            'Check your connection and try again. Nothing has been added or saved.';
        _state = _BarcodeFlowState.lookupError;
      });
    }
  }

  void _handleBack() {
    switch (_state) {
      case _BarcodeFlowState.saveToList:
        setState(() => _state = _BarcodeFlowState.found);
      case _BarcodeFlowState.manualEntry:
        setState(() => _state = _BarcodeFlowState.prePermission);
      case _BarcodeFlowState.found:
        if (_matches.length > 1) {
          setState(() => _state = _BarcodeFlowState.multipleMatches);
        } else {
          context.pop();
        }
      default:
        context.pop();
    }
  }

  String get _headerTitle {
    switch (_state) {
      case _BarcodeFlowState.prePermission:
      case _BarcodeFlowState.scanning:
      case _BarcodeFlowState.manualEntry:
      case _BarcodeFlowState.lookingUp:
      case _BarcodeFlowState.lookupError:
        return 'Scan a barcode';
      case _BarcodeFlowState.found:
        return 'Product found';
      case _BarcodeFlowState.multipleMatches:
        return 'Choose your product';
      case _BarcodeFlowState.notFound:
        return 'Barcode not found';
      case _BarcodeFlowState.saveToList:
        return 'Save to shopping list';
      case _BarcodeFlowState.cameraUnavailable:
        return 'Camera unavailable';
    }
  }

  void _showPhaseNotice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedStore = ref.watch(selectedStoreProvider);
    final storesAsync = ref.watch(storesListProvider);
    final storeName =
        selectedStore?.name ??
        storesAsync.asData?.value.firstOrNull?.name ??
        'Choose a store';
    final shortStore = _shortStoreName(storeName);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.36],
            colors: [AppColors.tileAccentYellow, AppColors.surfaceWhite],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Navigation bar
              SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      _headerTitle,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.43,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: _handleBack,
                        icon: const Icon(
                          Icons.chevron_left,
                          size: 28,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Shopping from bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shopping from',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.labelSecondary,
                            ),
                          ),
                          Text(
                            storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/stores'),
                      child: const Text(
                        'Change Store',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: _buildBody(storeName, shortStore),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(String storeName, String shortStore) {
    switch (_state) {
      case _BarcodeFlowState.prePermission:
        return _buildPrePermission();
      case _BarcodeFlowState.scanning:
        return _buildScanning(shortStore);
      case _BarcodeFlowState.manualEntry:
        return _buildManualEntry();
      case _BarcodeFlowState.cameraUnavailable:
        return _buildCameraUnavailable();
      case _BarcodeFlowState.lookingUp:
        return _buildLookingUp();
      case _BarcodeFlowState.found:
        return _buildFound(shortStore);
      case _BarcodeFlowState.multipleMatches:
        return _buildMultipleMatches();
      case _BarcodeFlowState.notFound:
        return _buildNotFound();
      case _BarcodeFlowState.lookupError:
        return _buildLookupError();
      case _BarcodeFlowState.saveToList:
        return _buildSaveToList();
    }
  }

  Widget _buildPrePermission() {
    return Column(
      children: [
        const SizedBox(height: 36),
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.successBannerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.qr_code_scanner,
            size: 30,
            color: AppColors.actionPrimary,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Find it with a scan',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Point your camera at a grocery barcode to see the product at your selected store.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Camera access is needed only to scan.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Southwest does not save your camera photos. You can search or enter the barcode instead.',
                style: AppTypography.bodySecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AuthPrimaryButton(
          label: 'Continue to camera permission',
          onPressed: _requestCameraAndScan,
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Enter barcode instead',
          onPressed: _openManualEntry,
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Not now',
          onPressed: () => context.pop(),
        ),
      ],
    );
  }

  Widget _buildScanning(String shortStore) {
    final controller = _scannerController;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Keep the barcode inside the frame.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 360,
            width: double.infinity,
            color: const Color(0xFF1E2421),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (controller != null)
                  MobileScanner(
                    controller: controller,
                    onDetect: _onBarcodeDetected,
                    errorBuilder: (context, error) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_off_outlined,
                                color: Colors.white70,
                                size: 40,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Camera preview unavailable (${error.errorCode.name}).',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                // Scan frame guide matching Figma `411:24403`
                Center(
                  child: Container(
                    width: 260,
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        5,
                        (_) => Container(
                          width: 2,
                          height: 44,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Avoid glare and hold steady. Products and prices are checked at $shortStore.',
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 18),
        _OutlinedGreenButton(
          label: _torchOn ? 'Turn off flashlight' : 'Turn on flashlight',
          onPressed: _toggleTorch,
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Enter barcode manually',
          onPressed: _openManualEntry,
        ),
      ],
    );
  }

  Widget _buildManualEntry() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Text(
          'Enter barcode number',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Type the UPC or product barcode digits printed on the package.',
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 20),
        const Text(
          'Barcode number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _manualCtrl,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.search,
          autofocus: true,
          onSubmitted: _lookupBarcode,
          decoration: InputDecoration(
            hintText: '012345678905',
            filled: true,
            fillColor: AppColors.surfaceWhite,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.actionPrimary,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(_errorMessage!, style: AppTypography.errorCaption),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Find product',
          onPressed: () => _lookupBarcode(_manualCtrl.text),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Use camera instead',
          onPressed: _requestCameraAndScan,
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Search instead',
          onPressed: () => context.push('/search'),
        ),
      ],
    );
  }

  Widget _buildCameraUnavailable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFDECEC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Camera access is off',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDangerAccessible,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Allow camera access in device Settings to scan barcodes.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textDangerAccessible,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.successBannerBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.no_photography_outlined,
              size: 26,
              color: AppColors.actionPrimary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'You can still find your item',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'Enter the barcode digits or search by product name.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySecondary,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Barcode number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _manualCtrl,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.search,
          onSubmitted: _lookupBarcode,
          decoration: InputDecoration(
            hintText: '012345678905',
            filled: true,
            fillColor: AppColors.surfaceWhite,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(_errorMessage!, style: AppTypography.errorCaption),
        ],
        const SizedBox(height: 18),
        AuthPrimaryButton(
          label: 'Find product',
          onPressed: () => _lookupBarcode(_manualCtrl.text),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Open settings',
          onPressed: () => openAppSettings(),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Search instead',
          onPressed: () => context.push('/search'),
        ),
      ],
    );
  }

  Widget _buildLookingUp() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(color: AppColors.actionPrimary),
          const SizedBox(height: 16),
          Text(
            'Checking barcode $_lastBarcode...',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.labelPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFound(String shortStore) {
    final product = _selectedProduct!;
    final subtitleParts = <String>[
      product.name,
      if (product.displaySubtitle.isNotEmpty) product.displaySubtitle,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.successBannerBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Barcode matched',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.actionPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitleParts.join(' · '),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            context.push(
              '/product-info',
              extra: ConditionalProductInfoArgs(
                item: product,
                mode: product.isMenuItem
                    ? ProductInfoMode.preparedFood
                    : ProductInfoMode.packagedReplacement,
              ),
            );
          },
          child: _BarcodeProductCard(product: product),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Available at $shortStore',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'UPC · $_lastBarcode',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Check package labels for dietary information.',
                style: AppTypography.bodySecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AuthPrimaryButton(
          label: product.isOrderable
              ? 'Add to cart · \$${product.price.toStringAsFixed(2)}'
              : 'Sold out',
          onPressed: product.isOrderable
              ? () async {
                  final isAuth = ref
                      .read(authControllerProvider)
                      .isAuthenticated;
                  if (!isAuth) {
                    context.push('/welcome');
                    return;
                  }
                  try {
                    final storeId = await ref.read(
                      effectiveStoreIdProvider.future,
                    );
                    if (storeId == null) return;
                    await ref
                        .read(cartControllerProvider.notifier)
                        .addItem(
                          storeId: storeId,
                          productId: product.id,
                          quantity: 1,
                        );
                    if (!mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    final router = GoRouter.of(context);
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 3),
                          persist: false,
                          behavior: SnackBarBehavior.floating,
                          content: Text('Added ${product.name} to cart.'),
                          action: SnackBarAction(
                            label: 'View cart',
                            textColor: AppColors.tileAccentYellow,
                            onPressed: () {
                              messenger.hideCurrentSnackBar();
                              router.push('/cart');
                            },
                          ),
                        ),
                      );
                  } on ApiException catch (e) {
                    if (!mounted) return;
                    _showPhaseNotice(e.message);
                  }
                }
              : null,
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Save to shopping list',
          onPressed: () => setState(() => _state = _BarcodeFlowState.saveToList),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Scan another product',
          onPressed: _requestCameraAndScan,
        ),
      ],
    );
  }

  Widget _buildMultipleMatches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFDF3E7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'More than one match',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF9A6525),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Compare the product type and package before choosing.',
                style: TextStyle(fontSize: 13, color: Color(0xFF9A6525)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._matches.map(
          (product) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _BarcodeProductSummaryRow(product: product),
                  const SizedBox(height: 12),
                  AuthPrimaryButton(
                    label: 'Choose ${product.name}',
                    onPressed: () {
                      setState(() {
                        _selectedProduct = product;
                        _state = _BarcodeFlowState.found;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_matches.length == 2 ? 'Both' : 'Multiple'} catalog records match this barcode. Nothing is added until you choose.',
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 16),
        _OutlinedGreenButton(
          label: 'Scan again',
          onPressed: _requestCameraAndScan,
        ),
      ],
    );
  }

  Widget _buildNotFound() {
    return Column(
      children: [
        const SizedBox(height: 36),
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.successBannerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.search_off,
            size: 30,
            color: AppColors.actionPrimary,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          "We couldn't find this item",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.labelPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "This barcode isn't linked to a Southwest product yet.",
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scanned barcode · $_lastBarcode',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try searching by name or check that you scanned the product barcode, not the shelf label.',
                style: AppTypography.bodySecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Search products',
          onPressed: () => context.push('/search'),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Scan again',
          onPressed: _requestCameraAndScan,
        ),
      ],
    );
  }

  Widget _buildLookupError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFDECEC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Couldn't check this barcode",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDangerAccessible,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _errorMessage ??
                    'Check your connection and try again. Nothing has been added or saved.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textDangerAccessible,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Barcode · $_lastBarcode',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your scan is kept while you retry.',
                style: AppTypography.bodySecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Retry lookup',
          onPressed: () => _lookupBarcode(_lastBarcode),
        ),
        const SizedBox(height: 12),
        _OutlinedGreenButton(
          label: 'Search products',
          onPressed: () => context.push('/search'),
        ),
      ],
    );
  }

  Widget _buildSaveToList() {
    final product = _selectedProduct;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (product != null) _BarcodeProductCard(product: product),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Save to a shopping list',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Open your shopping lists to manage items or add them to your cart together.',
                style: AppTypography.bodySecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AuthPrimaryButton(
          label: 'Open shopping lists',
          onPressed: () => context.push('/lists'),
        ),
        const SizedBox(height: 10),
        _OutlinedGreenButton(
          label: 'Back to product',
          onPressed: () => setState(() => _state = _BarcodeFlowState.found),
        ),
        const SizedBox(height: 10),
        const Text(
          'Saving does not add the product to your cart.',
          style: AppTypography.bodySecondary,
        ),
      ],
    );
  }
}

class _BarcodeProductCard extends StatelessWidget {
  const _BarcodeProductCard({required this.product});

  final ProductItemModel product;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: _BarcodeProductSummaryRow(product: product),
    );
  }
}

class _BarcodeProductSummaryRow extends StatelessWidget {
  const _BarcodeProductSummaryRow({required this.product});

  final ProductItemModel product;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 56,
            height: 56,
            color: AppColors.successBannerBg,
            child: product.primaryImage != null
                ? Image.network(
                    product.primaryImage!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.inventory_2_outlined,
                      size: 26,
                      color: AppColors.actionPrimary,
                    ),
                  )
                : const Icon(
                    Icons.inventory_2_outlined,
                    size: 26,
                    color: AppColors.actionPrimary,
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              if (product.displaySubtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  product.displaySubtitle,
                  style: AppTypography.bodySecondary,
                ),
              ],
              const SizedBox(height: 2),
              Text(
                '\$${product.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OutlinedGreenButton extends StatelessWidget {
  const _OutlinedGreenButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceWhite,
          side: const BorderSide(color: AppColors.cardBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.actionPrimary,
          ),
        ),
      ),
    );
  }
}
