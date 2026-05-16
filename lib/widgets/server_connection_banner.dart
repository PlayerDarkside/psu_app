import 'package:flutter/material.dart';

import '../services/server_connection_monitor.dart';

class ServerConnectionBanner extends StatelessWidget {
  final Widget child;

  const ServerConnectionBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ServerConnectionStatus>(
      valueListenable: ServerConnectionMonitor.instance,
      builder: (context, status, _) {
        final bannerData = _bannerData(status);

        return Stack(
          children: [
            child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offsetAnimation = Tween<Offset>(
                      begin: const Offset(0, -1),
                      end: Offset.zero,
                    ).animate(animation);

                    return SlideTransition(
                      position: offsetAnimation,
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: bannerData == null
                      ? const SizedBox.shrink(key: ValueKey('empty'))
                      : _ConnectionBannerContent(
                          key: ValueKey(status),
                          data: bannerData,
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  _ConnectionBannerData? _bannerData(ServerConnectionStatus status) {
    switch (status) {
      case ServerConnectionStatus.disconnected:
        return const _ConnectionBannerData(
          icon: Icons.cloud_off_rounded,
          message: 'Соединение с сервером потеряно',
          isError: true,
        );
      case ServerConnectionStatus.restored:
        return const _ConnectionBannerData(
          icon: Icons.cloud_done_rounded,
          message: 'Соединение с сервером восстановлено',
          isError: false,
        );
      case ServerConnectionStatus.unknown:
      case ServerConnectionStatus.connected:
        return null;
    }
  }
}

class _ConnectionBannerData {
  final IconData icon;
  final String message;
  final bool isError;

  const _ConnectionBannerData({
    required this.icon,
    required this.message,
    required this.isError,
  });
}

class _ConnectionBannerContent extends StatelessWidget {
  final _ConnectionBannerData data;

  const _ConnectionBannerContent({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor = colorScheme.surfaceContainerHighest;
    final foregroundColor = colorScheme.onSurface;
    final accentColor = data.isError
        ? colorScheme.error
        : (isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32));
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.28)
        : Colors.black.withValues(alpha: 0.12);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(
              alpha: isDark ? 0.22 : 0.5,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4,
              height: 24,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Icon(data.icon, color: accentColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                data.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: foregroundColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
