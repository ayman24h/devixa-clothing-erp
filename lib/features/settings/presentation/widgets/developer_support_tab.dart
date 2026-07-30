import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';

/// تبويب المطور والدعم الفني — شركة Devixa.
class DeveloperSupportTab extends StatelessWidget {
  const DeveloperSupportTab({super.key});

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم نسخ $label بنجاح! ($text)'),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openUrl(BuildContext context, String url, String label) {
    try {
      if (Platform.isWindows) {
        Process.run('cmd', ['/c', 'start', '', url]);
      } else {
        _copyToClipboard(context, url, label);
      }
    } catch (_) {
      _copyToClipboard(context, url, label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Card - Devixa Brand
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xFF0F172A),
                        Color(0xFF1E293B),
                        Color(0xFF0F2027),
                      ]
                    : const [
                        Color(0xFF1E293B),
                        Color(0xFF0F2027),
                        Color(0xFF203A43),
                      ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                // Logo Glowing Container
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF00E676)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                // Brand Text & Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'شركة Devixa',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.neonAccent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Developer & Support',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'تطوير ورعاية الأنظمة البرمجية والحلول الذكية المتكاملة',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Devixa ERP System — الإصدار ${AppConstants.appVersion}',
                        style: TextStyle(
                          color: AppColors.primary.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Section Title: Support Contact
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'مسؤولي الدعم الفني والتواصل السريع',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Phone Numbers & Email Grid
          Row(
            children: [
              Expanded(
                child: _ContactCard(
                  icon: Icons.phone_in_talk_rounded,
                  iconColor: const Color(0xFF10B981),
                  title: 'الدعم الفني 1',
                  value: '01092355791',
                  actionLabel: 'نسخ الرقم',
                  onTap: () =>
                      _copyToClipboard(context, '01092355791', 'رقم الدعم 1'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _ContactCard(
                  icon: Icons.phone_forwarded_rounded,
                  iconColor: const Color(0xFF2563EB),
                  title: 'الدعم الفني 2',
                  value: '01557119574',
                  actionLabel: 'نسخ الرقم',
                  onTap: () =>
                      _copyToClipboard(context, '01557119574', 'رقم الدعم 2'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _ContactCard(
                  icon: Icons.email_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'البريد الإلكتروني',
                  value: 'devvixaa@gmail.com',
                  actionLabel: 'نسخ البريد',
                  onTap: () => _copyToClipboard(
                    context,
                    'devvixaa@gmail.com',
                    'البريد الإلكتروني',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Section Title: Official Links
          Row(
            children: [
              const Icon(
                Icons.public_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'الروابط والقنوات الرسمية لشركة Devixa',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Social Links Row
          Row(
            children: [
              Expanded(
                child: _LinkTileCard(
                  icon: Icons.facebook_rounded,
                  iconColor: const Color(0xFF1877F2),
                  title: 'صفحة فيسبوك',
                  subtitle: 'تابع آخر التحديثات والخدمات البرمجية',
                  url: 'https://www.facebook.com/profile.php?id=61591931221024',
                  onOpen: () => _openUrl(
                    context,
                    'https://www.facebook.com/profile.php?id=61591931221024',
                    'رابط فيسبوك',
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _LinkTileCard(
                  icon: Icons.camera_alt_rounded,
                  iconColor: const Color(0xFFE4405F),
                  title: 'حساب انستجرام',
                  subtitle: '@devixa.tech',
                  url: 'https://www.instagram.com/devixa.tech',
                  onOpen: () => _openUrl(
                    context,
                    'https://www.instagram.com/devixa.tech',
                    'رابط انستجرام',
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _LinkTileCard(
                  icon: Icons.language_rounded,
                  iconColor: const Color(0xFF00E676),
                  title: 'الموقع الإلكتروني',
                  subtitle: 'devixa.tech',
                  url: 'https://devixa.base44.app/',
                  onOpen: () => _openUrl(
                    context,
                    'https://devixa.base44.app/',
                    'رابط الموقع الإلكتروني',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // About Services Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.primary.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تطوير وتخصيص الأنظمة البرمجية',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'نقدم خدمات تطوير وتأمين وتخصيص أنظمة الـ ERP ومحلات التجارة ومتابعة التقسيط وفق متطلبات نشاطك تجاريًا.',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.white70
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: isDark ? Colors.white38 : AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkTileCard extends StatelessWidget {
  const _LinkTileCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.onOpen,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String url;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white60
                            : AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
