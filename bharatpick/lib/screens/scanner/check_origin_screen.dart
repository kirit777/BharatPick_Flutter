import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/origin_badge.dart';
import '../../widgets/product_image_box.dart';

class CheckOriginScreen extends StatefulWidget {
  final int initialMode; // 0 = Scan Barcode, 1 = Paste Link
  final bool showBackButton;

  const CheckOriginScreen({
    super.key,
    this.initialMode = 0,
    this.showBackButton = false,
  });

  @override
  State<CheckOriginScreen> createState() => _CheckOriginScreenState();
}

class _CheckOriginScreenState extends State<CheckOriginScreen>
    with SingleTickerProviderStateMixin {
  late int _mode;
  late final MobileScannerController _scannerController;
  late final AnimationController _laserController;
  final TextEditingController _manualBarcodeController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  bool _torchOn = false;
  bool _isBusy = false;
  String? _lastScannedCode;
  ProductModel? _detectedProduct;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      autoStart: true,
    );
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _laserController.dispose();
    _scannerController.dispose();
    _manualBarcodeController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isBusy || _mode != 0) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);
    if (raw == null) return;

    final clean = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length < 8 || clean == _lastScannedCode) return;

    HapticFeedback.mediumImpact();
    await _lookupBarcode(clean);
  }

  Future<void> _lookupBarcode(String barcode) async {
    final clean = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length < 8) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _lastScannedCode = clean;
      _statusMessage = null;
    });

    final product = await context.read<ProductProvider>().lookupBarcode(clean);
    if (!mounted) return;

    setState(() {
      _isBusy = false;
      _detectedProduct = product;
      if (product == null) {
        _statusMessage = context.trRead('no_results');
      }
    });
  }

  Future<void> _lookupUrl() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    final product = await context.read<ProductProvider>().lookupShoppingUrl(url);
    if (!mounted) return;

    setState(() {
      _isBusy = false;
      _detectedProduct = product;
      if (product == null) {
        _statusMessage = context.trRead('no_results');
      }
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _urlController.text = text;
      setState(() {});
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {}
  }

  void _openAlternatives(ProductModel product) {
    Navigator.pushNamed(
      context,
      AppRoutes.alternatives,
      arguments: product,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Responsive.constrainedBody(
          context: context,
          maxWidth: 720,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 10),
                child: Row(
                  children: [
                    if (widget.showBackButton)
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: AppColors.textPrimary,
                      )
                    else
                      const SizedBox(width: 40),
                    Expanded(
                      child: Text(
                        context.tr('check_product_origin'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (_mode == 0)
                      IconButton(
                        onPressed: _toggleTorch,
                        icon: Icon(
                          _torchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: _torchOn
                              ? AppColors.primary
                              : AppColors.textPrimary,
                          size: 22,
                        ),
                      )
                    else
                      const SizedBox(width: 40),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _ModePill(
                        label: context.tr('scan_barcode'),
                        active: _mode == 0,
                        onTap: () => setState(() => _mode = 0),
                      ),
                      _ModePill(
                        label: context.tr('paste_link'),
                        active: _mode == 1,
                        onTap: () => setState(() => _mode = 1),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: _mode == 0
                      ? _buildScannerView(hPad)
                      : _buildPasteLinkView(hPad),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScannerView(double hPad) {
    return SingleChildScrollView(
      key: const ValueKey('scanner_mode'),
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 245,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    tapToFocus: true,
                    onDetect: _onBarcodeDetected,
                    errorBuilder: (context, error) {
                      return Container(
                        color: AppColors.textPrimary,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.videocam_off_rounded,
                              color: Colors.white70,
                              size: 36,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              context.tr('enter_barcode_manually'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Center(
                    child: Container(
                      width: 240,
                      height: 126,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2.2,
                        ),
                      ),
                      child: AnimatedBuilder(
                        animation: _laserController,
                        builder: (context, _) {
                          return Align(
                            alignment: Alignment(
                              0,
                              -0.85 + (_laserController.value * 1.7),
                            ),
                            child: Container(
                              height: 2.2,
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.indiaGreenPill,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.indiaGreenPill
                                        .withValues(alpha: 0.8),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _lastScannedCode != null
                              ? 'EAN · $_lastScannedCode'
                              : context.tr('align_barcode_hint'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualBarcodeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _lookupBarcode,
                  decoration: InputDecoration(
                    hintText: context.tr('enter_barcode_manually'),
                    prefixIcon: const Icon(
                      Icons.dialpad_rounded,
                      size: 19,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _isBusy
                    ? null
                    : () => _lookupBarcode(_manualBarcodeController.text),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(context.tr('lookup')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isBusy) _buildLoadingCard(),
          if (!_isBusy && _detectedProduct != null)
            AnimatedEntrance(child: _buildDetectedCard(_detectedProduct!)),
          if (!_isBusy && _statusMessage != null) _buildMessageCard(_statusMessage!),
          const SizedBox(height: 18),
          Text(
            context.tr('powered_by_apis'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasteLinkView(double hPad) {
    const stores = ['Amazon.in', 'Flipkart', 'Nykaa', 'BigBasket'];

    return SingleChildScrollView(
      key: const ValueKey('paste_link_mode'),
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('paste_shopping_url'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('paste_url_desc'),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _lookupUrl(),
                  decoration: InputDecoration(
                    hintText: 'https://www.amazon.in/dp/...',
                    prefixIcon: const Icon(
                      Icons.link_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    suffixIcon: IconButton(
                      onPressed: _pasteFromClipboard,
                      tooltip: context.tr('paste_link'),
                      icon: const Icon(
                        Icons.content_paste_rounded,
                        size: 19,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${context.tr('supported')}:',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    ...stores.map(
                      (store) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          store,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isBusy ? null : _lookupUrl,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(context.tr('check_origin_alternatives')),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_isBusy) _buildLoadingCard(),
          if (!_isBusy && _detectedProduct != null)
            AnimatedEntrance(
              child: _buildDetectedCard(
                _detectedProduct!,
                headerLabel: context.tr('detected_from_link'),
              ),
            ),
          if (!_isBusy && _statusMessage != null) _buildMessageCard(_statusMessage!),
          const SizedBox(height: 18),
          Text(
            context.tr('supports_direct_links'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              context.tr('loading_live'),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        msg,
        style: const TextStyle(
          fontSize: 13.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildDetectedCard(ProductModel product, {String? headerLabel}) {
    final isIndian = product.isMadeInIndia;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isIndian ? AppColors.indiaGreenBorder : AppColors.border,
          width: isIndian ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headerLabel != null) ...[
            Text(
              headerLabel,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Flexible(
                child: OriginBadge(
                  status: product.originStatus,
                  originPlace: product.manufacturingOrigin,
                ),
              ),
              const SizedBox(width: 8),
              if (product.displayPrice.isNotEmpty)
                Text(
                  product.displayPrice,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ProductImageBox(
                imageUrl: product.imageUrl,
                width: 60,
                height: 60,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        product.brand,
                        if (product.quantity != null) product.quantity!,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: isIndian
                  ? AppColors.indiaGreenSurface
                  : AppColors.importedBg.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isIndian
                  ? context.tr('indian_product_banner')
                  : context.tr('imported_product_banner'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isIndian
                    ? AppColors.indiaGreenDeep
                    : AppColors.importedRed,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _openAlternatives(product),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isIndian ? AppColors.indiaGreen : AppColors.primary,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      isIndian
                          ? context.tr('compare_similar_indian')
                          : context.tr('compare_indian_alternatives'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
