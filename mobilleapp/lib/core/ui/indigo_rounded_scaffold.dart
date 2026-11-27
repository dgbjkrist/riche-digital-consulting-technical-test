import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Indigo app-bar zone + light content sheet whose **top-left / top-right**
/// corners are rounded and overlap the indigo header.
class IndigoRoundedScaffold extends StatelessWidget {
  const IndigoRoundedScaffold({
    super.key,
    required this.header,
    required this.body,
    this.headerPadding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
    this.bodyPadding = const EdgeInsets.fromLTRB(20, 28, 20, 24),
    this.sheetRadius = 32,
    this.overlap = 8,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget header;
  final Widget body;
  final EdgeInsets headerPadding;
  final EdgeInsets bodyPadding;
  final double sheetRadius;
  final double overlap;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      backgroundColor: WalletColors.navy,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: headerPadding.copyWith(top: top + headerPadding.top),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [WalletColors.navy, WalletColors.navySoft],
              ),
            ),
            child: header,
          ),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Keep indigo visible under the rounded sheet corners.
                const Positioned.fill(
                  child: ColoredBox(color: WalletColors.navy),
                ),
                Positioned(
                  top: -overlap,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: WalletColors.background,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(sheetRadius),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(padding: bodyPadding, child: body),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
