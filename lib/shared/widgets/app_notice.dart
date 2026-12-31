import 'dart:async';

import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

enum _NoticeTone { success, warning, failure }

class _NoticeData {
  const _NoticeData(this.message, this.tone);

  final String message;
  final _NoticeTone tone;
}

abstract final class AppNotice {
  static final _current = ValueNotifier<_NoticeData?>(null);
  static Timer? _timer;

  static void success(String message) {
    _show(message, _NoticeTone.success);
  }

  static void warning(String message) {
    _show(message, _NoticeTone.warning);
  }

  static void failure(String message) {
    _show(message, _NoticeTone.failure);
  }

  static void error(
      Object error, {
        String fallback = CustomerError.defaultMessage,
      }) {
    failure(CustomerError.report(error, fallback: fallback));
  }

  static void _show(String message, _NoticeTone tone) {
    _timer?.cancel();

    final notice = _NoticeData(message, tone);
    _current.value = notice;

    _timer = Timer(
      Duration(seconds: tone == _NoticeTone.success ? 4 : 7),
          () => _dismiss(notice),
    );
  }

  static void _dismiss(_NoticeData notice) {
    if (!identical(_current.value, notice)) return;

    _timer?.cancel();
    _timer = null;
    _current.value = null;
  }
}

class AppNoticeHost extends StatelessWidget {
  const AppNoticeHost({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            minimum: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: ValueListenableBuilder<_NoticeData?>(
              valueListenable: AppNotice._current,
              builder: (context, notice, _) {
                return AnimatedSwitcher(
                  duration: AppMotion.resolve(context, AppMotion.moderate),
                  reverseDuration: AppMotion.resolve(context, AppMotion.imageFade),
                  switchInCurve: AppMotion.editorialCurve,
                  switchOutCurve: AppMotion.standardCurve,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, -0.20),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: notice == null
                      ? const SizedBox.shrink()
                      : _NoticeCard(
                    key: ObjectKey(notice),
                    notice: notice,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    super.key,
    required this.notice,
  });

  final _NoticeData notice;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (notice.tone) {
      _NoticeTone.success => (
      Icons.check_circle_outline,
      const Color(0xFF385F49),
      '완료',
      ),
      _NoticeTone.warning => (
      Icons.info_outline,
      const Color(0xFF936329),
      '확인',
      ),
      _NoticeTone.failure => (
      Icons.error_outline,
      const Color(0xFFA1453E),
      '안내',
      ),
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Semantics(
          liveRegion: true,
          container: true,
          label: label,
          child: Material(
            color: AppTheme.surface,
            elevation: 8,
            shadowColor: AppTheme.darkBrown.withValues(alpha: 0.20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppTheme.line),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
              child: Row(
                children: [
                  Icon(icon, size: 25, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      notice.message,
                      style: const TextStyle(
                        fontFamily: 'NotoSansKR',
                        color: AppTheme.text,
                        fontSize: 14,
                        height: 1.55,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '닫기',
                    onPressed: () => AppNotice._dismiss(notice),
                    icon: const Icon(Icons.close, size: 20),
                    color: AppTheme.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}