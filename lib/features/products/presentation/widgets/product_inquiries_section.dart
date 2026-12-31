import 'package:deux_lapins/core/responsive/app_breakpoints.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/inquiries/domain/models/product_inquiry.dart';
import 'package:deux_lapins/features/inquiries/presentation/viewmodels/product_inquiries_view_model.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProductInquiriesSection extends ConsumerStatefulWidget {
  const ProductInquiriesSection({
    super.key,
    required this.product,
  });

  final Product product;

  String get productId => product.id;

  @override
  ConsumerState<ProductInquiriesSection> createState() =>
      _ProductInquiriesSectionState();
}

class _ProductInquiriesSectionState
    extends ConsumerState<ProductInquiriesSection> {
  static const _pageSize = 5;

  int _page = 0;

  @override
  void didUpdateWidget(
      covariant ProductInquiriesSection oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.productId != widget.productId) {
      _page = 0;
    }
  }

  Future<void> _openEditor() async {
    final saved = await openProductInquiryEditor(
      context,
      ref,
      product: widget.product,
    );

    if (!mounted || !saved) return;

    setState(() => _page = 0);
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authViewModelProvider.select((auth) => auth.user?.id),
    );

    ref.listen(
      authViewModelProvider.select((auth) => auth.user?.id),
          (previous, next) {
        if (previous != next && mounted) {
          setState(() => _page = 0);
        }
      },
    );

    final ProductInquiryQuery query = (
    productId: widget.productId,
    userId: userId,
    page: _page,
    size: _pageSize,
    );

    final provider = productInquiriesProvider(query);
    final result = ref.watch(provider);

    final data = result.isLoading
        ? null
        : result.asData?.value;

    final mobile =
        MediaQuery.sizeOf(context).width < AppBreakpoints.mobile;

    return Padding(
      padding: EdgeInsets.only(
        top: 6,
        bottom: mobile ? 36 : 52,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CUSTOMER SERVICE',
            style: AppTypography.label(
              fontSize: 10,
              letterSpacing: 2,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Product Q&A',
                      style: AppTypography.serif(
                        fontSize: mobile ? 32 : 42,
                      ),
                    ),
                    if (data != null)
                      Text(
                        '${data.totalElements}',
                        style: AppTypography.label(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _openEditor,
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(
                    mobile ? 0 : 136,
                    44,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: mobile ? 12 : 22,
                    vertical: 12,
                  ),
                  side: const BorderSide(
                    color: AppTheme.text,
                  ),
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(
                  '문의하기',
                  style: AppTypography.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '상품의 사이즈, 소재 및 착용감에 대해 문의해주세요.',
            style: AppTypography.body(
              fontSize: mobile ? 12 : 13,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 24),
          if (!mobile)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 104,
                    child: Text(
                      '답변 상태',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '문의 내용',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 104,
                    child: Text(
                      '작성일',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  SizedBox(width: 40),
                ],
              ),
            ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppTheme.text,
          ),
          if (result.isLoading)
            const SizedBox(
              height: 144,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: AppTheme.text,
                ),
              ),
            )
          else if (result.hasError)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppTheme.muted,
                    size: 24,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '상품 문의를 불러오지 못했습니다.',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    CustomerError.message(
                      result.error,
                      fallback: '잠시 후 다시 시도해주세요.',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('다시 불러오기'),
                  ),
                ],
              ),
            )
          else if (data != null) ...[
              if (data.inquiries.isEmpty)
                _InquiryEmptyState(
                  onWrite: _openEditor,
                  onFirstPage: _page > 0
                      ? () => setState(() => _page = 0)
                      : null,
                )
              else
                for (final inquiry in data.inquiries)
                  _ProductInquiryRow(
                    key: ValueKey(
                      '${widget.productId}:'
                          '$userId:'
                          '${inquiry.id}',
                    ),
                    inquiry: inquiry,
                    loggedIn: userId != null,
                    mobile: mobile,
                  ),
              if (data.totalPages > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: _InquiryPagination(
                    page: _page,
                    totalPages: data.totalPages,
                    onChanged: (page) {
                      setState(() => _page = page);
                    },
                  ),
                ),
            ],
        ],
      ),
    );
  }
}

class _InquiryEmptyState extends StatelessWidget {
  const _InquiryEmptyState({
    required this.onWrite,
    this.onFirstPage,
  });

  final VoidCallback onWrite;
  final VoidCallback? onFirstPage;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 42),
            child: Column(
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 27,
                  color: AppTheme.muted,
                ),
                const SizedBox(height: 16),
                Text(
                  onFirstPage == null
                      ? '등록된 상품 문의가 없습니다.'
                      : '현재 페이지에 문의가 없습니다.',
                  style: AppTypography.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (onFirstPage == null)
                  Text(
                    '궁금한 점이 있다면 문의해주세요.',
                    style: AppTypography.body(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: onFirstPage ?? onWrite,
                  child: Text(
                    onFirstPage == null
                        ? '첫 문의 작성하기'
                        : '첫 페이지로 이동',
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(
          height: 1,
          color: AppTheme.line,
        ),
      ],
    );
  }
}

class _ProductInquiryRow extends StatefulWidget {
  const _ProductInquiryRow({
    super.key,
    required this.inquiry,
    required this.loggedIn,
    required this.mobile,
  });

  final ProductInquiry inquiry;
  final bool loggedIn;
  final bool mobile;

  @override
  State<_ProductInquiryRow> createState() =>
      _ProductInquiryRowState();
}

class _ProductInquiryRowState
    extends State<_ProductInquiryRow> {
  bool _expanded = false;

  String _formatDate(DateTime value) {
    final date = value.toLocal();

    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}.$month.$day';
  }

  @override
  Widget build(BuildContext context) {
    final inquiry = widget.inquiry;

    final answered = inquiry.status == 'answered';

    final canRead =
        !inquiry.secret ||
            (widget.loggedIn && inquiry.mine);

    final status = _InquiryStatusLabel(
      answered: answered,
    );

    final title = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (inquiry.secret) ...[
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(
              Icons.lock_outline,
              size: 14,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(width: 7),
        ],
        Expanded(
          child: Text(
            inquiry.title,
            style: AppTypography.body(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              hoverColor: AppTheme.soft.withOpacity(0.45),
              onTap: () {
                setState(() => _expanded = !_expanded);
              },
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: widget.mobile ? 18 : 22,
                ),
                child: Row(
                  children: [
                    if (widget.mobile)
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              crossAxisAlignment:
                              WrapCrossAlignment.center,
                              children: [
                                status,
                                Text(
                                  _formatDate(inquiry.createdAt),
                                  style: AppTypography.body(
                                    fontSize: 11,
                                    color: AppTheme.muted,
                                  ),
                                ),
                                if (inquiry.mine && widget.loggedIn)
                                  Text(
                                    '내 문의',
                                    style: AppTypography.body(
                                      fontSize: 10,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            title,
                          ],
                        ),
                      )
                    else ...[
                      SizedBox(
                        width: 104,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: status,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            title,
                            if (inquiry.mine && widget.loggedIn)
                              Padding(
                                padding:
                                const EdgeInsets.only(top: 4),
                                child: Text(
                                  '내 문의',
                                  style: AppTypography.body(
                                    fontSize: 10,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 104,
                        child: Text(
                          _formatDate(inquiry.createdAt),
                          textAlign: TextAlign.center,
                          style: AppTypography.body(
                            fontSize: 11,
                            color: AppTheme.muted,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(
                      width: 40,
                      child: AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: AppMotion.resolve(
                          context,
                          AppMotion.standard,
                        ),
                        curve: AppMotion.standardCurve,
                        child: const Icon(
                          Icons.keyboard_arrow_down,
                          size: 20,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: AppMotion.resolve(
              context,
              AppMotion.moderate,
            ),
            curve: AppMotion.standardCurve,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Container(
              width: double.infinity,
              color: AppTheme.surface,
              padding: EdgeInsets.all(
                widget.mobile ? 18 : 26,
              ),
              child: canRead
                  ? Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q. CUSTOMER',
                    style: AppTypography.label(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    inquiry.question ??
                        '문의 내용을 확인할 수 없습니다.',
                    style: AppTypography.body(),
                  ),
                  const SizedBox(height: 22),
                  const Divider(
                    height: 1,
                    color: AppTheme.line,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'A. DEUX LAPINS',
                    style: AppTypography.label(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    inquiry.answer?.trim().isNotEmpty ==
                        true
                        ? inquiry.answer!
                        : answered
                        ? '답변 내용을 확인할 수 없습니다.'
                        : '담당자의 답변을 기다리고 있습니다.',
                    style: AppTypography.body(
                      color: answered
                          ? AppTheme.text
                          : AppTheme.muted,
                    ),
                  ),
                ],
              )
                  : Row(
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 17,
                    color: AppTheme.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '작성자와 관리자만 볼 수 있는 문의입니다.',
                      style: AppTypography.body(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            )
                : const SizedBox(
              width: double.infinity,
              height: 0,
            ),
          ),
        ),
        const Divider(
          height: 1,
          color: AppTheme.line,
        ),
      ],
    );
  }
}

class _InquiryStatusLabel extends StatelessWidget {
  const _InquiryStatusLabel({
    required this.answered,
  });

  final bool answered;

  @override
  Widget build(BuildContext context) {
    final color = answered
        ? const Color(0xFF4D6855)
        : const Color(0xFF80694E);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          answered ? '답변 완료' : '답변 대기',
          style: AppTypography.body(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _InquiryPagination extends StatelessWidget {
  const _InquiryPagination({
    required this.page,
    required this.totalPages,
    required this.onChanged,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final start = (page ~/ 5) * 5;

    final end = start + 5 < totalPages
        ? start + 5
        : totalPages;

    return Center(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          IconButton(
            tooltip: '이전 페이지',
            onPressed: page > 0
                ? () => onChanged(page - 1)
                : null,
            icon: const Icon(
              Icons.chevron_left,
              size: 19,
            ),
          ),
          for (var index = start; index < end; index++)
            Semantics(
              selected: index == page,
              label: '${index + 1} 페이지',
              child: Material(
                color: index == page
                    ? AppTheme.darkBrown
                    : Colors.transparent,
                child: InkWell(
                  onTap: index == page
                      ? null
                      : () => onChanged(index),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: AppTypography.body(
                          fontSize: 12,
                          color: index == page
                              ? AppTheme.background
                              : AppTheme.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: '다음 페이지',
            onPressed: page + 1 < totalPages
                ? () => onChanged(page + 1)
                : null,
            icon: const Icon(
              Icons.chevron_right,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> openProductInquiryEditor(
    BuildContext context,
    WidgetRef ref, {
      required Product product,
    }) async {
  final userId = ref.read(authViewModelProvider).user?.id;

  if (userId == null) {
    AppNotice.warning('상품 문의 작성은 로그인이 필요합니다.');

    return false;
  }

  final mobile =
      MediaQuery.sizeOf(context).width < AppBreakpoints.mobile;

  final bool? saved;

  if (mobile) {
    saved = await Navigator.of(
      context,
      rootNavigator: true,
    ).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            backgroundColor: AppTheme.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              '상품 문의하기',
              style: AppTypography.body(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            child: _ProductInquiryEditor(
              product: product,
              userId: userId,
              mobile: true,
            ),
          ),
        ),
      ),
    );
  } else {
    saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      animationStyle: AppMotion.dialogStyle(context),
      builder: (_) => Dialog(
        backgroundColor: AppTheme.background,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        shape: const RoundedRectangleBorder(),
        child: SizedBox(
          width: 560,
          child: _ProductInquiryEditor(
            product: product,
            userId: userId,
            mobile: false,
          ),
        ),
      ),
    );
  }

  if (saved == true && context.mounted) {
    AppNotice.success('상품 문의가 등록되었습니다.');
  }

  return saved == true;
}

class _ProductInquiryEditor extends ConsumerStatefulWidget {
  const _ProductInquiryEditor({
    required this.product,
    required this.userId,
    required this.mobile,
  });

  final Product product;
  final String userId;
  final bool mobile;

  @override
  ConsumerState<_ProductInquiryEditor> createState() =>
      _ProductInquiryEditorState();
}

class _ProductInquiryEditorState
    extends ConsumerState<_ProductInquiryEditor> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _question = TextEditingController();

  bool _secret = false;
  bool _saving = false;

  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _question.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving ||
        _formKey.currentState?.validate() != true) {
      return;
    }

    if (ref.read(authViewModelProvider).user?.id !=
        widget.userId) {
      setState(() {
        _error = '로그인 정보가 변경되었습니다. 다시 문의해주세요.';
      });

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(productInquiryActionsProvider).create(
        productId: widget.product.id,
        title: _title.text,
        question: _question.text,
        secret: _secret,
      );

      if (!mounted) return;

      if (ref.read(authViewModelProvider).user?.id !=
          widget.userId) {
        setState(() {
          _error = '로그인 정보가 변경되었습니다. 문의 내역에서 등록 결과를 확인해주세요.';
        });

        return;
      }

      ref.invalidate(productInquiriesProvider);

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = CustomerError.report(
          error,
          fallback: '문의를 등록하지 못했습니다. 다시 시도해주세요.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.body(
        fontSize: 12,
        color: AppTheme.muted,
      ),
      filled: true,
      fillColor: AppTheme.surface,
      contentPadding: const EdgeInsets.all(16),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: AppTheme.line,
        ),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: AppTheme.line,
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: AppTheme.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(
      authViewModelProvider.select((auth) => auth.user?.id),
    );

    final sameUser = currentUserId == widget.userId;
    final enabled = !_saving && sameUser;

    return PopScope(
      canPop: !_saving,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          widget.mobile ? 20 : 34,
          widget.mobile ? 16 : 28,
          widget.mobile ? 20 : 34,
          widget.mobile ? 28 : 34,
        ),
        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.mobile) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Product Inquiry',
                        style: AppTypography.serif(
                          fontSize: 34,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '닫기',
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(
                        Icons.close,
                        size: 21,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppTheme.line,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      height: 84,
                      child: AppImage(
                        url: widget.product.imageUrl,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.product.brand,
                            style: AppTypography.label(
                              fontSize: 9,
                              letterSpacing: 1.5,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.product.name,
                            style: AppTypography.body(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (widget.product.productCode.isNotEmpty)
                            Padding(
                              padding:
                              const EdgeInsets.only(top: 4),
                              child: Text(
                                widget.product.productCode,
                                style: AppTypography.body(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '문의 제목 *',
                style: AppTypography.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _title,
                style: const TextStyle(fontFamily: 'NotoSansKR'),
                enabled: enabled,
                maxLength: 200,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  '문의 제목을 입력해주세요.',
                ),
                validator: (value) {
                  if ((value?.trim().length ?? 0) < 2) {
                    return '제목을 2자 이상 입력해주세요.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                '문의 내용 *',
                style: AppTypography.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _question,
                style: const TextStyle(fontFamily: 'NotoSansKR'),
                enabled: enabled,
                minLines: widget.mobile ? 6 : 5,
                maxLines: 10,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                decoration: _decoration(
                  '상품에 대해 궁금한 내용을 입력해주세요.',
                ),
                validator: (value) {
                  if ((value?.trim().length ?? 0) < 2) {
                    return '내용을 2자 이상 입력해주세요.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 14),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  '비밀 문의로 등록',
                  style: AppTypography.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  '작성자와 관리자만 본문 및 답변을 볼 수 있습니다.',
                  style: AppTypography.body(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
                value: _secret,
                onChanged: enabled
                    ? (value) {
                  setState(
                        () => _secret = value ?? false,
                  );
                }
                    : null,
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                color: AppTheme.soft,
                padding: const EdgeInsets.all(14),
                child: Text(
                  '상품 문의에는 연락처, 주소, 주문번호 등 개인정보를 입력하지 마세요. '
                      '주문 및 배송에 관한 내용은 1:1 문의를 이용해주세요. '
                      '비밀 문의로 등록하더라도 제목은 공개됩니다.',
                  style: AppTypography.body(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
              ),
              if (_error != null || !sameUser) ...[
                const SizedBox(height: 16),
                Text(
                  !sameUser
                      ? '로그인 정보가 변경되었습니다. 작성 화면을 닫아주세요.'
                      : _error!,
                  style: AppTypography.body(
                    fontSize: 12,
                    color: Colors.red.shade800,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: const RoundedRectangleBorder(),
                      ),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: enabled ? _submit : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: AppTheme.darkBrown,
                        shape: const RoundedRectangleBorder(),
                      ),
                      child: AnimatedSwitcher(
                        duration: AppMotion.resolve(
                          context,
                          AppMotion.fast,
                        ),
                        child: _saving
                            ? const SizedBox(
                          key: ValueKey('saving'),
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppTheme.background,
                            strokeWidth: 1.6,
                          ),
                        )
                            : const Text(
                          '문의 등록',
                          key: ValueKey('submit'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}