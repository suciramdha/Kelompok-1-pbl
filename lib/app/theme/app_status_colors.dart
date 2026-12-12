import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Token hijau sukses dan WhatsApp; Material ColorScheme tidak punya slot keduanya.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.successBright,
    required this.whatsApp,
    required this.onWhatsApp,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  // Untuk teks/ikon di atas inverseSurface; success gelap tidak lolos kontras di sana.
  final Color successBright;

  // Teks putih di atas whatsApp hanya ±2:1; onWhatsApp wajib dipakai di atasnya.
  final Color whatsApp;
  final Color onWhatsApp;

  static const standard = AppStatusColors(
    success: AppColors.success,
    onSuccess: AppColors.onSuccess,
    successContainer: AppColors.successContainer,
    onSuccessContainer: AppColors.onSuccessContainer,
    successBright: AppColors.successBright,
    whatsApp: AppColors.whatsApp,
    onWhatsApp: AppColors.onWhatsApp,
  );

  static AppStatusColors of(BuildContext context) =>
      Theme.of(context).extension<AppStatusColors>() ?? standard;

  @override
  AppStatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? successBright,
    Color? whatsApp,
    Color? onWhatsApp,
  }) {
    return AppStatusColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      successBright: successBright ?? this.successBright,
      whatsApp: whatsApp ?? this.whatsApp,
      onWhatsApp: onWhatsApp ?? this.onWhatsApp,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      successBright: Color.lerp(successBright, other.successBright, t)!,
      whatsApp: Color.lerp(whatsApp, other.whatsApp, t)!,
      onWhatsApp: Color.lerp(onWhatsApp, other.onWhatsApp, t)!,
    );
  }
}
