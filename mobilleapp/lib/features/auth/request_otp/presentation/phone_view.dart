import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import 'request_otp_view_model.dart';

class PhoneView extends ConsumerWidget {
  const PhoneView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(requestOtpProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      const Text(
                        'WalletApp',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: WalletColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Connectez-vous avec votre numéro',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: WalletColors.muted),
                      ),
                      const SizedBox(height: 48),
                      TextField(
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Numéro de téléphone',
                          hintText: '+225 07 00 00 00 00',
                        ),
                        onChanged: ref
                            .read(requestOtpProvider.notifier)
                            .setPhone,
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
                                    .read(requestOtpProvider.notifier)
                                    .submit();
                                if (ok && context.mounted) {
                                  final phone = ref
                                      .read(requestOtpProvider)
                                      .phone;
                                  final dev = ref
                                      .read(requestOtpProvider)
                                      .devCode;
                                  context.push(
                                    '/auth/otp',
                                    extra: {'phone': phone, 'devCode': dev},
                                  );
                                }
                              },
                        child: state.busy
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Continuer'),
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
