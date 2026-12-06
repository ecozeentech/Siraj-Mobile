import 'package:material_ui/material_ui.dart';

import '../utils/app_constants.dart';

/// A real indeterminate indicator. It does not invent download progress.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0x66042616),
      child: Center(
        child: SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: SirajColors.gold,
          ),
        ),
      ),
    );
  }
}
