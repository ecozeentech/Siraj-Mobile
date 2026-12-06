import 'package:material_ui/material_ui.dart';

import '../utils/app_constants.dart';

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key, required this.onRetry});

  final VoidCallback onRetry;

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
              Image.asset(AppAssets.mark, width: 96, height: 96),
              const SizedBox(height: 28),
              const Text(
                'No internet connection',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SirajColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'SIRAJ MUSLIM needs an internet connection to open sirajmuslim.com. '
                'Reconnect and try again. You do not need to restart the app.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xE6F7F3E8),
                  fontSize: 16,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SirajColors.gold,
                    foregroundColor: SirajColors.green,
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
