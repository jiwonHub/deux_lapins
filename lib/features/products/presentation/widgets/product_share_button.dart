import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'product_share_native.dart'
if (dart.library.js_interop) 'product_share_web.dart'
as platform;

class ProductShareButton extends StatelessWidget {
  const ProductShareButton({
    super.key,
    required this.product,
  });

  final Product product;

  String get _productUrl {
    final baseUri = kIsWeb
        ? Uri.base
        : Uri.parse('https://deux-lapins-shop.web.app');

    return baseUri
        .resolve(AppRoutePath.product(product.id))
        .toString();
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _showShareDialog(context),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.muted,
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 8,
        ),
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          letterSpacing: 0,
        ),
      ),
      icon: const Icon(
        Icons.ios_share_outlined,
        size: 17,
      ),
      label: const Text('공유'),
    );
  }

  Future<void> _showShareDialog(BuildContext context) async {
    final url = _productUrl;

    final canShare = platform.canShareProduct(
      product.name,
      url,
    );

    var message = '';
    var busy = false;
    var copied = false;

    await showDialog<void>(
      context: context,
      barrierColor: const Color(0x66000000),
      animationStyle: AppMotion.dialogStyle(context),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.background,
              elevation: 0,
              scrollable: true,
              shape: const RoundedRectangleBorder(),
              titlePadding: const EdgeInsets.fromLTRB(
                24, 16, 12, 0,
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Share',
                      style: AppTypography.serif(
                        fontSize: 32,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '닫기',
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(),
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: AppImage(
                            url: product.imageUrl,
                            aspectRatio: 0.8,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.brand,
                                style: AppTypography.label(
                                  fontSize: 9,
                                  color: AppTheme.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                product.name,
                                style: AppTypography.body(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 20),
                    Text(
                      '상품 링크',
                      style: AppTypography.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(
                          color: AppTheme.line,
                          width: 0.8,
                        ),
                      ),
                      child: SelectableText(
                        url,
                        style: AppTypography.body(
                          fontSize: 12,
                          height: 1.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                          setDialogState(() {
                            busy = true;
                            copied = false;
                            message = '';
                          });

                          String result;
                          bool success = false;

                          try {
                            await Clipboard.setData(
                              ClipboardData(text: url),
                            );

                            success = true;
                            result = '링크가 복사되었습니다.';
                          } catch (_) {
                            result =
                            '위 링크를 직접 선택하여 복사해주세요.';
                          }

                          if (!context.mounted) return;

                          setDialogState(() {
                            busy = false;
                            copied = success;
                            message = result;
                          });
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.darkBrown,
                          foregroundColor: AppTheme.background,
                          minimumSize: const Size(0, 46),
                          shape: const RoundedRectangleBorder(),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                        icon: AnimatedSwitcher(
                          duration: AppMotion.resolve(
                            context,
                            AppMotion.imageFade,
                          ),
                          switchInCurve: AppMotion.standardCurve,
                          child: Icon(
                            copied ? Icons.check : Icons.link,
                            key: ValueKey(copied),
                            size: 18,
                          ),
                        ),
                        label: AnimatedSwitcher(
                          duration: AppMotion.resolve(
                            context,
                            AppMotion.imageFade,
                          ),
                          switchInCurve: AppMotion.standardCurve,
                          child: Text(
                            copied ? '복사 완료' : '링크 복사',
                            key: ValueKey(copied),
                          ),
                        ),
                      ),
                    ),
                    if (canShare) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                            setDialogState(() {
                              busy = true;
                              copied = false;
                              message = '';
                            });

                            try {
                              await platform.shareProduct(
                                context,
                                product.name,
                                url,
                              );

                              if (!context.mounted) return;

                              Navigator.of(
                                dialogContext,
                              ).pop();
                            } catch (_) {
                              if (!context.mounted) return;

                              setDialogState(() {
                                busy = false;
                                message =
                                '공유하지 않은 경우 링크를 복사할 수 있습니다.';
                              });
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.text,
                            minimumSize: const Size(0, 46),
                            shape: const RoundedRectangleBorder(),
                            side: const BorderSide(
                              color: AppTheme.line,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0,
                            ),
                          ),
                          icon: const Icon(
                            Icons.ios_share_outlined,
                            size: 17,
                          ),
                          label: const Text('다른 앱으로 공유'),
                        ),
                      ),
                    ],
                    if (message.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: AppTypography.body(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}