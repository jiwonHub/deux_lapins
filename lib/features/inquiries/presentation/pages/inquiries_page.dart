import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/inquiries/domain/models/customer_inquiry.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/inquiries/presentation/viewmodels/inquiries_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final inquiryDetailProvider =
FutureProvider.autoDispose.family<CustomerInquiry, String>(
      (ref, inquiryId) {
    final userId = ref.watch(
      authViewModelProvider.select(
            (auth) => auth.user?.id,
      ),
    );

    if (userId == null) {
      throw StateError('로그인이 필요합니다.');
    }

    return ref.watch(inquiryRepositoryProvider)
        .getInquiry(inquiryId);
  },
);

class InquiriesPage extends ConsumerStatefulWidget {
  const InquiriesPage({super.key, this.productId});

  final String? productId;

  @override
  ConsumerState<InquiriesPage> createState() =>
      _InquiriesPageState();
}

class _InquiriesPageState extends ConsumerState<InquiriesPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _question = TextEditingController();

  late CustomerInquiryType _type;
  CustomerInquiryType? _listType;
  String? _productId;
  bool _secret = false;
  final Set<String> _expandedInquiryIds = {};

  @override
  void initState() {
    super.initState();

    _productId = widget.productId;
    _type = _productId == null
        ? CustomerInquiryType.oneToOne
        : CustomerInquiryType.product;

    Future<void>.microtask(() {
      if (mounted) {
        ref.read(customerInquiriesViewModelProvider.notifier).refresh();
      }
    });
  }

  @override
  void didUpdateWidget(covariant InquiriesPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.productId != widget.productId &&
        widget.productId != null) {
      setState(() {
        _productId = widget.productId;
        _type = CustomerInquiryType.product;
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _question.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;

    try {
      await ref.read(customerInquiriesViewModelProvider.notifier).create(
        type: _type,
        title: _title.text,
        question: _question.text,
        secret: _secret,
        productId: _type == CustomerInquiryType.product
            ? _productId
            : null,
      );

      if (!mounted) return;

      _title.clear();
      _question.clear();
      setState(() => _secret = false);

      AppNotice.success('문의가 접수되었습니다.');
    } catch (error) {
      if (!mounted) return;

      AppNotice.error(
        error,
        fallback: '문의를 등록하지 못했습니다. 다시 시도해주세요.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerInquiriesViewModelProvider);
    final products = ref.watch(catalogViewModelProvider).products;

    final visibleInquiries = state.inquiries.where(
          (inquiry) =>
      _listType == null ||
          inquiry.type == _listType,
    ).toList();

    final productOptions = <String, String>{
      for (final product in products.where((p) => p.isVisible))
        product.id: product.name,
      if (_productId != null &&
          !products.any((p) => p.id == _productId))
        _productId!: '선택한 상품',
    };

    final mobile = MediaQuery.sizeOf(context).width < 720;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 20 : 40,
        34,
        mobile ? 20 : 40,
        76,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CUSTOMER SERVICE / DEUX LAPINS',
                style: AppTypography.label(
                  fontSize: 9,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Customer Inquiry',
                style: AppTypography.serif(
                  fontSize: mobile ? 36 : 48,
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 20),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<CustomerInquiryType>(
                      value: _type,
                      decoration: const InputDecoration(
                        labelText: '문의 유형',
                      ),
                      items: CustomerInquiryType.values.map(
                            (type) => DropdownMenuItem<CustomerInquiryType>(
                          value: type,
                          child: Text(type.label),
                        ),
                      ).toList(),
                      onChanged: state.saving
                          ? null
                          : (value) => setState(() {
                        _type = value ??
                            CustomerInquiryType.oneToOne;

                        if (_type !=
                            CustomerInquiryType.product) {
                          _productId = null;
                        }
                      }),
                    ),

                    if (_type == CustomerInquiryType.product) ...[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: productOptions.containsKey(_productId)
                            ? _productId
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: '문의할 상품',
                        ),
                        items: productOptions.entries.map(
                              (entry) => DropdownMenuItem<String>(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ).toList(),
                        onChanged: state.saving
                            ? null
                            : (value) => setState(
                              () => _productId = value,
                        ),
                        validator: (value) => value == null
                            ? '상품을 선택해주세요.'
                            : null,
                      ),
                    ],

                    const SizedBox(height: 24),
                    Text(
                      '문의 제목',
                      style: AppTypography.label(
                        fontSize: 12,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _title,
                      style: const TextStyle(fontFamily: 'NotoSansKR'),
                      maxLength: 200,
                      decoration: const InputDecoration(
                        hintText: '문의 제목을 입력해주세요.',
                        filled: true,
                        fillColor: AppTheme.surface,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                        border: OutlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: AppTheme.text,
                            width: 1.4,
                          ),
                        ),
                      ),
                      validator: (value) =>
                      (value?.trim().length ?? 0) < 2
                          ? '제목을 2자 이상 입력해주세요.'
                          : null,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '문의 내용',
                      style: AppTypography.label(
                        fontSize: 12,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _question,
                      style: const TextStyle(fontFamily: 'NotoSansKR'),
                      minLines: 6,
                      maxLines: 10,
                      maxLength: 5000,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: const InputDecoration(
                        hintText: '문의하실 내용을 자세히 입력해주세요.',
                        filled: true,
                        fillColor: AppTheme.surface,
                        contentPadding: EdgeInsets.all(16),
                        border: OutlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: AppTheme.text,
                            width: 1.4,
                          ),
                        ),
                      ),
                      validator: (value) =>
                      (value?.trim().length ?? 0) < 2
                          ? '문의 내용을 2자 이상 입력해주세요.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: state.saving
                          ? null
                          : () => setState(() => _secret = !_secret),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Checkbox(
                            value: _secret,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                            onChanged: state.saving
                                ? null
                                : (value) => setState(
                                  () => _secret = value ?? false,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              '비밀 문의로 등록',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '비밀 문의는 작성자와 관리자만 내용을 확인할 수 있습니다.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: state.saving ? null : _submit,
                        child: Text(
                          state.saving ? '접수 중...' : '문의 등록',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 38),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '내 문의내역',
                      style: AppTypography.serif(fontSize: 27),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: state.loading || state.saving
                        ? null
                        : () => ref
                        .read(
                      customerInquiriesViewModelProvider.notifier,
                    )
                        .refresh(),
                    icon: const Icon(Icons.refresh, size: 17),
                    label: const Text('새로고침'),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('전체'),
                    selected: _listType == null,
                    onSelected: (_) {
                      setState(() {
                        _listType = null;
                        _expandedInquiryIds.clear();
                      });
                    },
                  ),
                  for (final type in CustomerInquiryType.values)
                    ChoiceChip(
                      label: Text(type.label),
                      selected: _listType == type,
                      onSelected: (_) {
                        setState(() {
                          _listType = type;
                          _expandedInquiryIds.clear();
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),

              if (state.loading)
                const LinearProgressIndicator(minHeight: 2),

              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    state.error ?? '문의 내역을 불러오지 못했습니다.',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              if (!state.loading && visibleInquiries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text('등록된 문의가 없습니다.'),
                ),

              ...visibleInquiries.map(
                    (inquiry) => Container(
                  key: ValueKey(inquiry.id),
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: ExpansionTile(
                    key: ValueKey(inquiry.id),
                    onExpansionChanged: (expanded) {
                      if (expanded) {
                        ref.invalidate(inquiryDetailProvider(inquiry.id));
                      }
                      setState(() {
                        if (expanded) {
                          _expandedInquiryIds.add(inquiry.id);
                        } else {
                          _expandedInquiryIds.remove(inquiry.id);
                        }
                      });
                    },
                        title: Text(inquiry.title),
                        subtitle: Text(
                          '${inquiry.type.label} · '
                              '${inquiry.secret ? "비밀 문의 · " : ""}'
                              '${inquiry.createdAt.toLocal().toString().substring(0, 16)} · '
                              '${inquiry.isAnswered ? "답변완료" : "답변대기"}',
                        ),
                    childrenPadding:
                    const EdgeInsets.fromLTRB(16, 8, 16, 18),
                    expandedCrossAxisAlignment:
                    CrossAxisAlignment.start,
                        children: [
                          if (_expandedInquiryIds.contains(inquiry.id))
                            Consumer(builder: (context, ref, _) {
                            final detail = ref.watch(inquiryDetailProvider(inquiry.id));
                            final current = detail.asData?.value ?? inquiry;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (detail.isLoading)
                                  const LinearProgressIndicator(minHeight: 2),
                                if (detail.hasError)
                                  Text(CustomerError.message(
                                    detail.error,
                                    fallback: '문의 상세 내용을 불러오지 못했습니다.',
                                  ),
                                      style: const TextStyle(color: Colors.red)),
                                if (current.productName != null)
                                  Text('상품: ${current.productName}'),
                                const SizedBox(height: 8),
                                Text('문의: ${current.question}'),
                                const Divider(height: 28),
                                Text(current.isAnswered
                                    ? '답변: ${current.answer}'
                                    : '관리자 답변을 기다리고 있습니다.'),
                              ],
                            );
                          }),
                        ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}