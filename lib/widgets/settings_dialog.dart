import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/progress_store.dart';
import '../core/theme.dart';
import 'game_3d_button.dart';

class SettingsDialog extends StatelessWidget {
  final ProgressStore progressStore;

  const SettingsDialog({super.key, required this.progressStore});

  static Future<void> show(
    BuildContext context, {
    required ProgressStore progressStore,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogCtx, _, _) =>
          SettingsDialog(progressStore: progressStore),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 308,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            image: const DecorationImage(
              image: AssetImage('assets/ui/s1_56_242x301.png'),
              fit: BoxFit.fill,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: progressStore,
            builder: (context, _) {
              final soundOn = progressStore.soundEnabled;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SETTINGS',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.luckiestGuy(
                      color: Colors.white,
                      fontSize: 25,
                      letterSpacing: 0.9,
                      shadows: const [
                        Shadow(
                          color: Color(0xFF1E3A6D),
                          offset: Offset(0, 2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFB5C7EE),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          soundOn
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: soundOn ? AppColors.navy : AppColors.navyMuted,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Sound Effects',
                            style: GoogleFonts.fredoka(
                              color: AppColors.navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: soundOn,
                          activeTrackColor: const Color(0xFF2CB500),
                          onChanged: (val) => progressStore.setSoundEnabled(val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Game3DButton(
                    width: 170,
                    height: 48,
                    borderRadius: 18,
                    depth: 4,
                    padding: EdgeInsets.zero,
                    gradientColors: const [
                      Color(0xFF8EF022),
                      Color(0xFF2CB500),
                    ],
                    shadowColor: const Color(0xFF176600),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'DONE',
                      style: GoogleFonts.luckiestGuy(
                        color: Colors.white,
                        fontSize: 19,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
