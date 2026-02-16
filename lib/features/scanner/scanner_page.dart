import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../tickets/tickets_provider.dart';
import '../../core/widgets/custom_alert_dialog.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  late final AnimationController _scanAnimation;

  @override
  void initState() {
    super.initState();
    _scanAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scanAnimation.dispose();
    super.dispose();
  }

  Future<void> _handleScan(String? code) async {
    if (code == null || _isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      await _controller.stop();

      if (!mounted) return;

      final provider = context.read<TicketProvider>();
      final success = await provider.scanTicket(code);

      if (!mounted) return;

      if (success) {
        await _showDialog(
          title: 'Success',
          content: 'Ticket Redeemed Successfully!',
          isError: false,
        );
      } else {
        await _showDialog(
          title: 'Error',
          content: provider.error ?? 'Invalid Ticket',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        _controller.start();
      }
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image == null) return;

    final bool success = await _controller.analyzeImage(image.path);

    if (!success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No QR Code found in image')),
      );
    }
  }

  Future<void> _showDialog({
    required String title,
    required String content,
    required bool isError,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CustomAlertDialog(
        title: title,
        content: content,
        type: isError ? AlertType.error : AlertType.success,
        confirmText: 'OK',
        onConfirm: () {
          Navigator.of(ctx).pop();
          if (!isError) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cutOutSize = (size.width * 0.72).clamp(250.0, 420.0);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Scan Ticket'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.image_outlined),
            onPressed: _pickImage,
          ),
          IconButton(
            icon: const Icon(Icons.flash_on_outlined),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                _handleScan(barcode.rawValue);
                break;
              }
            },
          ),

          // soft rounded cutout
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Container(
                  width: cutOutSize,
                  height: cutOutSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.6),
                        blurRadius: 20,
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withOpacity(0.12),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        // animated scan line
                        AnimatedBuilder(
                          animation: _scanAnimation,
                          builder: (context, child) {
                            final y = (_scanAnimation.value * (cutOutSize - 6));
                            return Positioned(
                              top: y,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white.withOpacity(0.0),
                                      Colors.white.withOpacity(0.18),
                                      Colors.white.withOpacity(0.0),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        // subtle rounded border corners
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CornerPainter(
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          if (_isProcessing)
            const Center(child: CircularProgressIndicator.adaptive()),

          // hint text
          Positioned(
            bottom: 80,
            child: Column(
              children: [
                Text(
                  'Point camera at the QR code',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  'Or upload an image',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;

    // four corners
    // top-left
    canvas.drawLine(Offset(8, 8 + cornerLen), Offset(8, 8), paint);
    canvas.drawLine(Offset(8, 8), Offset(8 + cornerLen, 8), paint);

    // top-right
    canvas.drawLine(
      Offset(size.width - 8 - cornerLen, 8),
      Offset(size.width - 8, 8),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 8, 8),
      Offset(size.width - 8, 8 + cornerLen),
      paint,
    );

    // bottom-left
    canvas.drawLine(
      Offset(8, size.height - 8 - cornerLen),
      Offset(8, size.height - 8),
      paint,
    );
    canvas.drawLine(
      Offset(8, size.height - 8),
      Offset(8 + cornerLen, size.height - 8),
      paint,
    );

    // bottom-right
    canvas.drawLine(
      Offset(size.width - 8 - cornerLen, size.height - 8),
      Offset(size.width - 8, size.height - 8),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - 8, size.height - 8 - cornerLen),
      Offset(size.width - 8, size.height - 8),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
