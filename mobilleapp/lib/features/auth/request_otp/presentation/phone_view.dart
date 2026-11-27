import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/indigo_rounded_scaffold.dart';
import 'request_otp_view_model.dart';

class PhoneView extends ConsumerWidget {
  const PhoneView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(requestOtpProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return IndigoRoundedScaffold(
      header: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WalletApp',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Connexion / inscription',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
      bodyPadding: EdgeInsets.fromLTRB(20, 28, 20, 24 + bottomInset),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Connectez-vous avec votre numéro',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E1E2D),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Un code OTP vous sera envoyé pour confirmer votre identité.',
                      style: TextStyle(color: WalletColors.muted),
                    ),
                    const SizedBox(height: 28),
                    TextField(
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Numéro de téléphone',
                        hintText: '+225 07 00 00 00 00',
                      ),
                      onChanged: ref.read(requestOtpProvider.notifier).setPhone,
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
                                color: Colors.white,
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
    );
  }
}
