import 'package:material_ui/material_ui.dart';

import '../utils/app_constants.dart';
import '../utils/error_classifier.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.failure,
    required this.onRetry,
    this.onBack,
  });

  final PageFailure failure;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SirajColors.green,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(AppAssets.mark, width: 88, height: 88),
              const SizedBox(height: 28),
              Text(
                failure.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: SirajColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                failure.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xE6F7F3E8),
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              _GoldButton(label: 'Retry', onPressed: onRetry),
              if (onBack != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: onBack,
                  child: const Text(
                    'Go back',
                    style: TextStyle(color: SirajColors.gold, fontSize: 16),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: SirajColors.gold,
          foregroundColor: SirajColors.green,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}
