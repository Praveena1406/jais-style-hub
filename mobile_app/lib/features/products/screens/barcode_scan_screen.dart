
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// One result per visit, even when the camera reports repeated frames.
/// Keyboard-wedge USB scanners also work through the manual field.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  static Future<String?> open(BuildContext context) =>
      Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => const BarcodeScanScreen(),
        ),
      );

  @override
  State<BarcodeScanScreen> createState() =>
      _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  final _manual = TextEditingController();

  bool _completed = false;
  String? _error;

  bool get _cameraSupported =>
      kIsWeb ||
      const [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ].contains(defaultTargetPlatform);

  void _finish(String input) {
    if (_completed || !mounted) return;

    final value = input.trim();

    if (!RegExp(r'^[ -~]{1,48}$').hasMatch(value)) {
      setState(() {
        _error =
            'Enter a valid barcode (1–48 printable characters).';
      });
      return;
    }

    _completed = true;
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan barcode'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                if (_cameraSupported)
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          onDetect: (capture) {
                            for (final barcode
                                in capture.barcodes) {
                              final value = barcode.rawValue;

                              if (value != null &&
                                  value.trim().isNotEmpty) {
                                _finish(value);
                                break;
                              }
                            }
                          },

                          errorBuilder: (context, error, child) {
  debugPrint('Barcode Scanner Error: ${error.errorCode}');

  return Container(
    color: Colors.black,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline,
          color: Colors.white,
          size: 40,
        ),
        const SizedBox(height: 16),
        const Text(
          'Camera initialization failed',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Error: ${error.errorCode}\n'
          'Please check camera permission and try again.',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
},
                        ),

                        IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 260,
                              height: 130,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Camera unavailable on this platform. '
                        'Use the barcode field below.',
                      ),
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Point the camera at the label, '
                        'or enter the barcode manually.',
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: _manual,
                        decoration: InputDecoration(
                          labelText: 'Barcode',
                          errorText: _error,
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        onSubmitted: _finish,
                      ),

                      const SizedBox(height: 8),

                      FilledButton.icon(
                        onPressed: () =>
                            _finish(_manual.text),
                        icon: const Icon(Icons.search),
                        label: const Text('Use barcode'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
