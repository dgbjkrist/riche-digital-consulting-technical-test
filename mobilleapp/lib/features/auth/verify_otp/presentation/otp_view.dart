import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../../core/theme/app_theme.dart';
import 'verify_otp_view_model.dart';

class OtpView extends ConsumerWidget {
  const OtpView({super.key, required this.phone, this.devCode});

  final String phone;
  final String? devCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(verifyOtpProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Vérification')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Code envoyé au $phone',
                        style: const TextStyle(color: WalletColors.muted),
                      ),
                      if (devCode != null && devCode!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: WalletColors.navy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            // Demo / technical test: no real SMS. Code comes from API `devCode`.
                            'Code de test : $devCode',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: WalletColors.navy,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      TextField(
                        keyboardType: TextInputType.number,
                        maxLength: 8,
                        decoration: const InputDecoration(
                          labelText: 'Code OTP',
                          counterText: '',
                        ),
                        onChanged: ref.read(verifyOtpProvider.notifier).setCode,
                      ),
                      if (state.error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          state.error!,
                          style: const TextStyle(color: WalletColors.danger),
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: state.busy
                            ? null
                            : () async {
                                final ok = await ref
                                    .read(verifyOtpProvider.notifier)
                                    .submit(phone);
                                if (!ok || !context.mounted) return;
                                final hasPin = await ref
                                    .read(localLockServiceProvider)
                                    .hasPin();
                                if (!context.mounted) return;
                                context.go(
                                  hasPin ? '/app/home' : '/lock/setup',
                                );
                              },
                        child: state.busy
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Valider'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
