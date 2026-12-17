import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/loading_widget.dart';

import '../../domain/entities/entitlement.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/paywall_bloc.dart';
import '../widgets/coach_style.dart';

/// SpeakUp Pro (T-30): one subscription, monthly or yearly.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  static const List<(IconData, String, String)> _benefits = <(IconData, String, String)>[
    (Icons.cloud_outlined, 'Cloud feedback on your takes', 'Sharper judgement from Gemini, within a generous monthly allowance'),
    (Icons.graphic_eq, 'Real-time roleplay', 'Talk with an interviewer, manager or client who answers back as you speak'),
    (Icons.library_books_outlined, 'Every scenario pack', 'HR rounds, classroom talks, career conversations and presenting'),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int liveMinutes = context.select((CoachBloc b) => b.state.allowances.proLiveMinutesPerMonth);
    return BlocConsumer<PaywallBloc, PaywallState>(
      listener: (BuildContext context, PaywallState state) {
        if (state.message.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
      },
      builder: (BuildContext context, PaywallState state) {
        final PaywallBloc bloc = context.read<PaywallBloc>();
        return Scaffold(
          appBar: AppBar(title: const Text('SpeakUp Pro')),
          body: state.status == PaywallStatus.loading
              ? const LoadingWidget()
              : ListView(
                  padding: AppLayout.pagePadding(context),
                  children: <Widget>[
                    if (state.entitlement.isPro)
                      AppCard(
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.check_circle, color: coachTokens(context).scoreGood),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: Text('Pro is on. Manage or cancel it in your store account.', style: theme.textTheme.bodyMedium)),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    for (final (IconData icon, String title, String detail) in _benefits)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon, color: theme.colorScheme.primary),
                        title: Text(title, style: theme.textTheme.titleMedium),
                        subtitle: Text(detail),
                      ),
                    Text(
                      'Everything that runs on your phone stays free: measurement, on-device feedback, push-to-talk roleplay and the '
                      'core scenario packs. Real-time roleplay is capped at $liveMinutes minutes a month.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (!state.entitlement.isPro) ...<Widget>[
                      if (state.products.isEmpty)
                        Text('Pro is not on sale in this build yet.', style: theme.textTheme.bodyMedium)
                      else
                        for (final ProProduct p in state.products)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: AppButton(
                              label: '${p.plan == ProPlan.yearly ? 'Yearly' : 'Monthly'} · ${p.price}',
                              variant: p.plan == ProPlan.yearly ? AppButtonVariant.primary : AppButtonVariant.secondary,
                              fullWidth: true,
                              isLoading: state.status == PaywallStatus.busy,
                              onPressed: state.status == PaywallStatus.busy ? null : () => bloc.add(PaywallBuyRequested(p)),
                            ),
                          ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Subscriptions renew until you cancel them in Google Play or the App Store.',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    TextButton(onPressed: () => bloc.add(const PaywallRestoreRequested()), child: const Text('Restore purchases')),
                  ],
                ),
        );
      },
    );
  }
}
