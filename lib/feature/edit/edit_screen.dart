import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/edit/edit_notifier.dart';
import 'package:subday/feature/edit/edit_state.dart';

/// 구독 등록·수정 화면. 값을 보여 주고, 사용자 동작을 EditNotifier에 알리기만 합니다.
/// 입력칸 컨트롤러가 필요해서 ConsumerStatefulWidget을 씁니다.
class EditScreen extends ConsumerStatefulWidget {
  const EditScreen({super.key, required this.subscriptionId});

  /// 0이면 새 구독
  final int subscriptionId;

  @override
  ConsumerState<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends ConsumerState<EditScreen> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _memo = TextEditingController();

  EditNotifier get _notifier =>
      ref.read(editNotifierProvider(widget.subscriptionId).notifier);

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _memo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = editNotifierProvider(widget.subscriptionId);
    final state = ref.watch(provider);

    ref.listen(provider, (previous, next) {
      // 수정 화면: 기존 값이 도착하면 입력칸에 채움
      if (previous?.isLoading == true && !next.isLoading) {
        _name.text = next.name;
        _amount.text = next.amountText;
        _memo.text = next.memo;
      }
      // 저장·삭제 완료 → 뒤로
      if (next.isDone && previous?.isDone != true) context.pop();
      // 입력칸 밖의 문제는 스낵바로
      final message = _snackMessage(next.error);
      if (message != null && previous?.error != next.error) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(state.isNew ? '구독 추가' : '구독 수정'),
        actions: [
          if (!state.isNew)
            IconButton(
              key: const Key('edit_delete'),
              tooltip: '삭제',
              icon: const Icon(Icons.delete_outline),
              onPressed: state.isSaving || state.isLoading
                  ? null
                  : () => _confirmDelete(context),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : _form(context, state),
    );
  }

  Widget _form(BuildContext context, EditState state) {
    final error = state.error;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const Key('edit_name'),
          controller: _name,
          onChanged: _notifier.onNameChanged,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: '이름',
            hintText: '넷플릭스',
            errorText: error is EmptyNameError ? '이름을 입력해 주세요' : null,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('edit_amount'),
                controller: _amount,
                onChanged: _notifier.onAmountChanged,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '금액',
                  errorText: error is InvalidAmountError
                      ? _amountHint(state.currency)
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 12),
            DropdownButton<Currency>(
              key: const Key('edit_currency'),
              value: state.currency,
              onChanged: (c) =>
                  c == null ? null : _notifier.onCurrencyChanged(c),
              items: [
                for (final c in Currency.values)
                  DropdownMenuItem(
                    value: c,
                    child: Text('${c.symbol} ${c.code}'),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('결제 주기', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<BillingCycle>(
          segments: [
            for (final cycle in BillingCycle.values)
              ButtonSegment(
                value: cycle,
                label: Text(DisplayFormat.cycle(cycle)),
              ),
          ],
          selected: {state.billingCycle},
          onSelectionChanged: (s) => _notifier.onCycleChanged(s.single),
        ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('첫 결제일'),
          trailing: Text(DisplayFormat.fullDate(state.firstBillingDate)),
          onTap: () async {
            final picked = await _pickDate(context, state.firstBillingDate);
            if (picked != null) _notifier.onFirstBillingDateChanged(picked);
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('무료 체험 중'),
          subtitle: const Text('체험이 끝나는 날을 첫 결제일로 계산해요'),
          value: state.freeTrialEndDate != null,
          onChanged: (on) => _notifier.onFreeTrialEndChanged(
            on ? state.firstBillingDate.plusMonths(1) : null,
          ),
        ),
        if (state.freeTrialEndDate case final trialEnd?)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('체험 종료일'),
            subtitle: error is TrialBeforeFirstBillingError
                ? Text(
                    '첫 결제일보다 뒤여야 해요',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
                : null,
            trailing: Text(DisplayFormat.fullDate(trialEnd)),
            onTap: () async {
              final picked = await _pickDate(context, trialEnd);
              if (picked != null) _notifier.onFreeTrialEndChanged(picked);
            },
          ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('edit_memo'),
          controller: _memo,
          onChanged: _notifier.onMemoChanged,
          decoration: const InputDecoration(labelText: '메모 (선택)'),
        ),
        const SizedBox(height: 32),
        FilledButton(
          key: const Key('edit_save'),
          onPressed: state.isSaving ? null : _notifier.onSaveTap,
          child: Text(state.isSaving ? '저장 중…' : '저장'),
        ),
      ],
    );
  }

  Future<LocalDate?> _pickDate(BuildContext context, LocalDate initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    return picked == null ? null : LocalDate.fromDateTime(picked);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('구독을 삭제할까요?'),
        content: const Text('삭제하면 되돌릴 수 없어요'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            key: const Key('edit_delete_confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok == true) await _notifier.onDeleteTap();
  }

  static String _amountHint(Currency currency) => currency.fractionDigits == 0
      ? '0보다 큰 숫자를 입력해 주세요'
      : '0보다 큰 숫자, 소수점 ${currency.fractionDigits}자리까지';

  static String? _snackMessage(EditError? error) => switch (error) {
    NotFoundError() => '이미 삭제된 구독이에요',
    LoadFailedError() => '구독을 불러오지 못했어요',
    SaveFailedError() => '저장하지 못했어요. 다시 시도해 주세요',
    _ => null,
  };
}
