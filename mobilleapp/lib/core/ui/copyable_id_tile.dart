import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// List tile that copies [value] to the clipboard and shows a SnackBar tip.
class CopyableIdTile extends StatelessWidget {
  const CopyableIdTile({
    super.key,
    required this.label,
    required this.value,
    this.tip,
  });

  final String label;
  final String value;
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final empty = value.trim().isEmpty;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(label, style: const TextStyle(color: WalletColors.muted)),
        subtitle: Text(
          empty ? '—' : value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: WalletColors.navy,
            fontSize: 14,
          ),
        ),
        trailing: empty
            ? null
            : IconButton(
                tooltip: 'Copier',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tip ?? '$label copié — colle-le dans Swagger',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
        onLongPress: empty
            ? null
            : () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copié')),
                );
              },
      ),
    );
  }
}
