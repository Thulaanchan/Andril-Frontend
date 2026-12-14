import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../../chat/domain/module_config.dart';
import '../../domain/gift_catalogs.dart';
import '../widgets/gift_picker_sheet.dart';

/// Uses only exact catalogue IDs with approved artwork. Unknown server assets
/// cannot be silently relabelled as an approved gift or priced from demo data.
class VerifiedGiftPicker extends StatefulWidget {
  const VerifiedGiftPicker({
    super.key,
    required this.api,
    required this.owner,
    required this.module,
    required this.recipientProfile,
    required this.changes,
    required this.isAuthorized,
    required this.onBuyCoins,
  });
  final AndrilApiClient api;
  final BackendSession owner;
  final AndrilModuleConfig module;
  final String recipientProfile;
  final Listenable changes;
  final bool Function() isAuthorized;
  final VoidCallback onBuyCoins;
  @override
  State<VerifiedGiftPicker> createState() => _VerifiedGiftPickerState();
}

class _VerifiedGiftPickerState extends State<VerifiedGiftPicker> {
  // Session-owned uncertain writes survive sheet dismissal. Never generate a
  // replacement key for a submission whose settlement is still unknown.
  static final _uncertain = Expando<Map<String, String>>();
  String get _scope =>
      '${widget.owner.epoch}/${widget.module.type.name}/${widget.recipientProfile}';
  Map<String, String> get _pending =>
      _uncertain[widget.api] ??= <String, String>{};
  int? _balance;
  bool _empty = false;
  List<AndrilGift> _gifts = [];
  bool _busy = true, _denied = false, _unconfirmed = false, _confirming = false;
  String? _message;
  String? _receiptReference;
  String? _receiptId;
  int? _receiptCoins;
  int _epoch = 0;
  final Map<String, String> _requests = {};
  NotificationModuleWireValue get _wire =>
      NotificationModuleWireValue.values.byName(widget.module.type.name);
  bool get _current => !_denied && widget.isAuthorized();
  void _authorize() {
    if (!_current) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  @override
  void initState() {
    super.initState();
    _unconfirmed = _pending.containsKey(_scope);
    widget.changes.addListener(_changed);
    _load();
  }

  void _changed() {
    if (!mounted || _current) return;
    setState(() {
      _denied = true;
      _epoch++;
      _balance = null;
      _gifts = [];
      _requests.clear();
      _receiptReference = null;
      _receiptId = null;
      _receiptCoins = null;
      _busy = false;
    });
  }

  bool _accept(int e) => mounted && e == _epoch && _current;
  @override
  void didUpdateWidget(covariant VerifiedGiftPicker old) {
    super.didUpdateWidget(old);
    if (old.changes != widget.changes) {
      old.changes.removeListener(_changed);
      widget.changes.addListener(_changed);
    }
    if (old.api != widget.api ||
        old.owner != widget.owner ||
        old.module.type != widget.module.type ||
        old.recipientProfile != widget.recipientProfile) {
      _denied = true;
      _epoch++;
      _gifts = [];
      _balance = null;
      _requests.clear();
      _receiptReference = null;
      _receiptId = null;
      _receiptCoins = null;
      _busy = false;
    }
  }

  Future<void> _load() async {
    if (!_current) {
      _changed();
      return;
    }
    final e = ++_epoch;
    setState(() {
      _busy = true;
      _balance = null;
      _gifts = [];
      _message = null;
      _empty = false;
    });
    try {
      final rows = await widget.api.getVirtualGiftCatalog(
        widget.owner,
        module: _wire,
        authorizeAccess: _authorize,
      );
      _authorize();
      final wallet = await widget.api.getEconomyWallet(widget.owner);
      _authorize();
      final coins = wallet['coins'];
      if (coins is! int || coins < 0)
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      final gifts = <AndrilGift>[];
      for (final row in rows) {
        if (row['isActive'] != true ||
            (row['category'] as String).toLowerCase() != _wire.value)
          continue;
        for (final approved in widget.module.giftCatalog) {
          if (approved.id == row['giftId'])
            gifts.add(
              AndrilGift(
                id: approved.id,
                name: approved.name,
                coins: row['coinCost'] as int,
                assetPath: approved.assetPath,
                stickerOverride: approved.stickerOverride,
              ),
            );
        }
      }
      if (!_accept(e)) return;
      setState(() {
        _empty = rows.isEmpty;
        _balance = coins;
        _gifts = gifts;
        _busy = false;
        if (_unconfirmed) {
          _message =
              'Gift result is not confirmed. Check wallet history before another gift.';
        }
      });
    } catch (error) {
      _fail(e, error);
    }
  }

  void _fail(int e, Object error) {
    if (!_accept(e)) return;
    final denied =
        error is HandoffFailure &&
        (error.issue == HandoffIssue.forbidden ||
            error.issue == HandoffIssue.reauthenticationRequired ||
            error.issue == HandoffIssue.sessionChanged);
    setState(() {
      _busy = false;
      _balance = null;
      _gifts = [];
      _denied = denied;
      _message = _unconfirmed
          ? 'Gift result is not confirmed. Check wallet history before another gift.'
          : 'Gifts could not be loaded. Please retry.';
    });
  }

  String _deliveryText(String state) => switch (state) {
    'pending' => 'Delivery is pending.',
    'delivering' => 'Delivery is in progress.',
    'delivered' => 'Gift delivered.',
    'retryable_failure' => 'Delivery failed and may be retried by the service.',
    'reconciliation_required' => 'Delivery status requires reconciliation.',
    _ => 'Delivery status is unavailable.',
  };

  Future<void> _refreshDelivery() async {
    final id = _receiptId;
    final coins = _receiptCoins;
    if (_busy || !_current || _unconfirmed || id == null || coins == null)
      return;
    final e = ++_epoch;
    setState(() => _busy = true);
    try {
      final state = await widget.api.readSentGiftDeliveryState(
        widget.owner,
        module: _wire,
        transactionId: id,
        recipientProfile: widget.recipientProfile,
        coins: coins,
        authorizeAccess: _authorize,
      );
      if (!_accept(e)) return;
      setState(() {
        _busy = false;
        _message = state == null
            ? 'Transaction not found in recent history. Check wallet history.'
            : 'Gift transaction confirmed: $coins coins. ${_deliveryText(state)}';
      });
    } catch (error) {
      _fail(e, error);
    }
  }

  Future<void> _select(AndrilGift gift) async {
    if (_busy || _confirming || !_current || _unconfirmed) return;
    if (_balance! < gift.coins) {
      setState(() => _message = 'Insufficient balance for this gift.');
      return;
    }
    _confirming = true;
    final e = _epoch;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Send ${gift.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(gift.assetPath, height: 110),
            Text('${gift.coins} coins'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send gift'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!_accept(e)) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    setState(() => _busy = true);
    final key = _requests.putIfAbsent(gift.id, () => const Uuid().v4());
    _pending[_scope] = key;
    _unconfirmed = true;
    try {
      final receipt = await widget.api.sendVirtualGift(
        widget.owner,
        module: _wire,
        recipientProfile: widget.recipientProfile,
        product: gift.id,
        requestKey: key,
        authorizeAccess: _authorize,
      );
      if (!_accept(e)) return;
      _unconfirmed = false;
      _pending.remove(_scope);
      _receiptReference = 'Transaction ${receipt['id']} · Request $key';
      _receiptId = receipt['id'] as String;
      _receiptCoins = receipt['coins'] as int;
      _requests.remove(gift.id);
      // No local coin deduction or sticker/receipt fabrication.
      await _load();
      if (mounted && _current) {
        final delivery = _deliveryText(receipt['deliveryState'] as String);
        setState(
          () => _message =
              'Gift transaction confirmed: ${receipt['coins']} coins. $delivery',
        );
      }
    } catch (error) {
      if (error is InsufficientGiftBalanceFailure && _accept(e)) {
        _unconfirmed = false;
        _pending.remove(_scope);
        await _load();
        if (mounted && _current)
          setState(
            () => _message =
                'Insufficient coin balance. Buy Coins or choose another gift.',
          );
      } else {
        _fail(e, error);
      }
    }
  }

  @override
  void dispose() {
    _epoch++;
    widget.changes.removeListener(_changed);
    _requests.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current)
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Gifts are unavailable for this conversation.'),
        ),
      );
    if (_busy)
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_receiptReference != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: SelectableText(_receiptReference!),
            ),
          if (_receiptId != null && !_unconfirmed)
            TextButton(
              onPressed: _busy ? null : _refreshDelivery,
              child: const Text('Refresh delivery status'),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_message!, textAlign: TextAlign.center),
            ),
          if (_gifts.isNotEmpty && !_unconfirmed)
            Flexible(
              child: GiftPickerSheet(
                balance: _balance!,
                giftCatalog: _gifts,
                theme: widget.module.theme,
                onGiftTap: _select,
                onBuyCoins: widget.onBuyCoins,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_balance != null) Text('Balance: $_balance coins'),
                  Text(
                    _empty
                        ? 'No gifts available right now.'
                        : 'Gift catalogue is unavailable for this module.',
                    textAlign: TextAlign.center,
                  ),
                  if (!_unconfirmed)
                    OutlinedButton(
                      onPressed: _load,
                      child: const Text('Retry'),
                    ),
                  TextButton(
                    onPressed: widget.onBuyCoins,
                    child: const Text('Buy Coins'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
