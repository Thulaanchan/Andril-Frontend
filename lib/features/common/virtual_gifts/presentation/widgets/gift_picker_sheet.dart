import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:andril_mobile/app/themes/common/chat_theme.dart';
import 'package:andril_mobile/features/common/virtual_gifts/domain/gift_catalogs.dart';

class CoinDot extends StatelessWidget {
  final double diameter;
  const CoinDot({super.key, this.diameter = 11});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFEE9300), width: 0.6),
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.5),
          colors: [Color(0xFFFFEAB0), Color(0xFFF5B10C), Color(0xFFE88B00)],
          stops: [0, 0.58, 1],
        ),
      ),
    );
  }
}

/// Shared five-column gift sheet. Catalogs and action colours remain module-scoped.
class GiftPickerSheet extends StatelessWidget {
  final int balance;
  final ValueChanged<AndrilGift> onGiftTap;
  final VoidCallback onBuyCoins;
  final List<AndrilGift> giftCatalog;
  final AndrilChatTheme theme;

  const GiftPickerSheet({
    super.key,
    required this.balance,
    required this.onGiftTap,
    required this.onBuyCoins,
    this.giftCatalog = socialGifts,
    this.theme = const SocialChatTheme(),
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final shortViewport = media.size.height <= 720;
    final narrowViewport = width < 365;
    final tileHeight = narrowViewport
        ? 94.0
        : shortViewport
            ? 96.0
            : 107.0;
    final maxSheetHeight = math.min(520.0, media.size.height * 0.88);
    const columns = 5;
    final rows = (giftCatalog.length / columns).ceil();
    final gridHeight =
        rows * tileHeight + (rows - 1) * (narrowViewport ? 5 : 7);

    return Container(
      key: const Key('gift_picker_sheet'),
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
        color: Colors.white,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 44,
              height: 4.5,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFD2DCD7),
                borderRadius: BorderRadius.circular(8),
              ),
            ),

            // The active module colour displays the supplied balance.
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Choose a Gift',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: theme.giftHeaderColor,
                      letterSpacing: -0.7,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  key: const Key('gift_balance_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.primary,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CoinDot(diameter: 19),
                      const SizedBox(width: 7),
                      Text(
                        '$balance',
                        key: const Key('coin_balance'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  key: const Key('close_gifts'),
                  tooltip: 'Close virtual gifts',
                  icon: Icon(Icons.close, color: theme.primary, size: 24),
                  onPressed: () => Navigator.of(context).pop(),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 36,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Exact 5-column × 2-row grid matching HTML
            SizedBox(
              height: gridHeight,
              child: GridView.builder(
                key: const Key('gift_grid'),
                physics: const ClampingScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: narrowViewport ? 5 : 7,
                  crossAxisSpacing: narrowViewport ? 5 : 7,
                  mainAxisExtent: tileHeight,
                ),
                itemCount: giftCatalog.length,
                itemBuilder: (context, index) {
                  final gift = giftCatalog[index];
                  return Semantics(
                    button: true,
                    label: 'Send ${gift.name}, ${gift.coins} coins',
                    child: Material(
                      color: Colors.transparent,
                      elevation: 0,
                      borderRadius:
                          BorderRadius.circular(narrowViewport ? 13 : 17),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('gift_tile_$index'),
                        onTap: () => onGiftTap(gift),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(narrowViewport ? 13 : 17),
                            gradient: LinearGradient(
                              colors: [Colors.white, theme.giftTile],
                            ),
                            border: Border.all(
                                color: Color.lerp(
                                    Colors.white, theme.primary, .12)!),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            narrowViewport ? 2 : 3,
                            narrowViewport ? 3 : 4,
                            narrowViewport ? 2 : 3,
                            narrowViewport ? 6 : 8,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final imageHeight = math.min(
                                narrowViewport
                                    ? 62.0
                                    : shortViewport
                                        ? 65.0
                                        : 73.0,
                                math.max(0.0, constraints.maxHeight - 22),
                              );
                              return Column(
                                children: [
                                  SizedBox(
                                    height: imageHeight,
                                    child: Image.asset(
                                      gift.assetPath,
                                      key: Key('gift_image_$index'),
                                      fit: BoxFit.contain,
                                      width: double.infinity,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CoinDot(
                                        diameter: narrowViewport ? 13 : 17,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${gift.coins}',
                                        style: TextStyle(
                                          fontSize: narrowViewport ? 13 : 14,
                                          color: const Color(0xFF151F24),
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // The module-specific purchase action stays aligned to the right.
            Padding(
              padding: const EdgeInsets.only(top: 13, bottom: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(17),
                    elevation: 0,
                    child: InkWell(
                      key: const Key('buy_coins'),
                      onTap: onBuyCoins,
                      borderRadius: BorderRadius.circular(17),
                      child: Ink(
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: theme.giftActionGradient,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: narrowViewport ? 18 : 20,
                        ),
                        child: const Center(
                          child: Text(
                            'Buy Coins',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
