import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';

import '../../domain/entities/entitlement.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/paywall_bloc.dart';

/// SpeakUp Pro (T-30): one subscription, monthly or yearly.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  static const List<(String, String)> _benefits = <(String, String)>[
    ('Cloud feedback on your takes', 'Sharper judgement from Gemini, within a generous monthly allowance'),
    ('Real-time roleplay', 'Talk with an interviewer, manager or client who answers back as you speak'),
    ('Every scenario pack', 'HR rounds, classroom talks, career conversations and presenting'),
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int liveMinutes = context.select((CoachBloc b) => b.state.allowances.proLiveMinutesPerMonth);
    return BlocConsumer<PaywallBloc, PaywallState>(
      listener: (BuildContext context, PaywallState state) {
        if (state.message.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
      },
      builder: (BuildContext context, PaywallState state) {
        final PaywallBloc bloc = context.read<PaywallBloc>();
        return Scaffold(
          appBar: AppBar(),
          body: state.status == PaywallStatus.loading
              ? const LoadingWidget(message: 'Finding prices…')
              : PageBody(
                  children: <Widget>[
                    Semantics(header: true, child: Text('SpeakUp Pro', style: text.titleLarge)),
                    const SizedBox(height: AppSpacing.md),
                    if (state.entitlement.isPro) ...<Widget>[
                      Text('Pro is on. Manage or cancel it in your store account.', style: text.bodyLarge),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    for (final (String title, String detail) in _benefits) RuledRow(title: title, subtitle: detail),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Everything that runs on your phone stays free: measurement, on-device feedback, push-to-talk roleplay and the '
                      'core scenario packs. Real-time roleplay is capped at $liveMinutes minutes a month.',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    if (!state.entitlement.isPro) ...<Widget>[
                      if (state.products.isEmpty)
                        Text('Pro is not on sale in this build yet.', style: text.titleMedium)
                      else ...<Widget>[
                        for (final ProProduct p in state.products)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: AppButton(
                              label: '${p.plan == ProPlan.yearly ? 'Yearly' : 'Monthly'}, ${p.price}',
                              variant: p.plan == ProPlan.yearly ? AppButtonVariant.primary : AppButtonVariant.secondary,
                              isLoading: state.status == PaywallStatus.busy,
                              onPressed: () => bloc.add(PaywallBuyRequested(p)),
                            ),
                          ),
                        Text('Subscriptions renew until you cancel them in Google Play or the App Store.', style: text.bodySmall),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Flush.left(
                        child: TextButton(onPressed: () => bloc.add(const PaywallRestoreRequested()), child: const Text('Restore purchases')),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
