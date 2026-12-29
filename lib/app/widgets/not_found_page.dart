import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DEUX LAPINS',
                    style: AppTypography.label(
                      fontSize: 12,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Text(
                    'Page Not Found',
                    textAlign: TextAlign.center,
                    style: AppTypography.serif(
                      fontSize: 42,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '페이지를 찾을 수 없습니다.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '주소가 변경되었거나 존재하지 않는 페이지입니다.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 220,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        context.go(AppRoutePath.home);
                      },
                      child: const Text('홈으로 이동'),
                    ),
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