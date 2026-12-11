import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/inquiries/domain/models/product_inquiry.dart';
import 'package:deux_lapins/features/inquiries/presentation/viewmodels/product_inquiries_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
class ProductInquiriesSection extends ConsumerStatefulWidget {
  const ProductInquiriesSection({
    super.key,
    required this.productId,
  });

  final String productId;

  @override
  ConsumerState<ProductInquiriesSection> createState() =>
      _ProductInquiriesSectionState();
}

class _ProductInquiriesSectionState
    extends ConsumerState<ProductInquiriesSection> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _question = TextEditingController();

  bool _showEditor = false;
  bool _secret = false;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _question.dispose();
    super.dispose();
  }

  void _openEditor() {
    if (!ref.read(authViewModelProvider).isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상품 문의 작성은 로그인이 필요합니다.')),
      );
      return;
    }
    setState(() => _showEditor = true);
  }

  Future<void> _submit() async {
    if (_saving || _formKey.currentState?.validate() != true) return;

    setState(() => _saving = true);

    try {
      await ref.read(productInquiryActionsProvider).create(
        productId: widget.productId,
        title: _title.text,
        question: _question.text,
        secret: _secret,
      );

      if (!mounted) return;

      _title.clear();
      _question.clear();

      setState(() {
        _showEditor = false;
        _secret = false;
      });

      ref.invalidate(productInquiriesProvider(widget.productId));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상품 문의가 등록되었습니다.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('상품 문의 등록 실패: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(
      authViewModelProvider.select((auth) => auth.isLoggedIn),
    );
    final result = ref.watch(productInquiriesProvider(widget.productId));
    final inquiries = result.isLoading
        ? null
        : result.asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'PRODUCT INQUIRY',
                style: AppTypography.label(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: _saving || _showEditor ? null : _openEditor,
              child: const Text('상품 문의 작성'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (_showEditor) ...[
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('문의 제목'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _title,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    hintText: '문의 제목을 입력해주세요.',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(16),
                  ),
                  validator: (value) =>
                  (value?.trim().length ?? 0) < 2
                      ? '제목을 2자 이상 입력해주세요.'
                      : null,
                ),
                const SizedBox(height: 12),
                const Text('문의 내용'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _question,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: '상품에 대해 궁금한 내용을 입력해주세요.',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(16),
                  ),
                  validator: (value) =>
                  (value?.trim().length ?? 0) < 2
                      ? '내용을 2자 이상 입력해주세요.'
                      : null,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('비밀 문의로 등록'),
                  value: _secret,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _secret = value ?? false),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => setState(() => _showEditor = false),
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? '등록 중...' : '문의 등록'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
        ],

        if (result.isLoading)
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),

        if (result.hasError) ...[
          Text(
            '상품 문의 조회 실패: ${result.error}',
            style: const TextStyle(color: Colors.red),
          ),
          TextButton(
            onPressed: () =>
                ref.invalidate(productInquiriesProvider(widget.productId)),
            child: const Text('다시 조회'),
          ),
        ],

        if (inquiries != null && inquiries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              '등록된 상품 문의가 없습니다.',
              style: TextStyle(color: AppTheme.muted),
            ),
          ),

        for (final inquiry in inquiries ?? <ProductInquiry>[])
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: AppTheme.line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ExpansionTile(
              key: ValueKey(inquiry.id),
              title: Text(inquiry.title),
              subtitle: Text(
                '${inquiry.secret ? "비밀글 · " : ""}'
                    '${inquiry.status == "answered" ? "답변 완료" : "답변 대기"}'
                    ' · ${inquiry.createdAt.toLocal().toString().substring(0, 16)}',
                style: const TextStyle(fontSize: 11),
              ),
              childrenPadding: const EdgeInsets.all(16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (inquiry.secret && !(loggedIn && inquiry.mine))
                  const Text('작성자와 관리자만 볼 수 있는 문의입니다.')
                else ...[
                  Text(
                    inquiry.question ?? '문의 내용을 확인할 수 없습니다.',
                  ),
                  if (inquiry.answer != null) ...[
                    const Divider(height: 28),
                    Text('답변: ${inquiry.answer}'),
                  ],
                ],
              ],
            ),
          ),
      ],
    );
  }
}