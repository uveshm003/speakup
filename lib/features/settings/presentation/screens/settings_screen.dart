import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/constants/app_strings.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/page_header.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/shimmer_widget.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_event.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';
import 'package:speakup/features/practice/presentation/widgets/duration_picker.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_event.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_state.dart';

/// Settings tab: practice default, backups, and what the app is.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (_) {
      // The row simply stays without a number.
    }
  }

  Future<void> _pickTimer(int current) async {
    final int? seconds = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _DefaultTimerSheet(initialSeconds: current),
    );
    if (seconds != null && mounted) context.read<SettingsBloc>().add(DefaultTimerChanged(seconds));
  }

  Future<void> _restore() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: <String>['json'],
        dialogTitle: 'Choose a SpeakUp backup',
      );
      final String? path = file?.path;
      if (path != null && mounted) context.read<SettingsBloc>().add(DatabaseRestoreRequested(path));
    } catch (_) {
      if (mounted) _say('Could not open the file picker');
    }
  }

  Future<void> _deleteAll() async {
    final bool? confirmed = await showDialog<bool>(context: context, builder: (_) => const _DeleteConfirmDialog());
    if (confirmed != true || !mounted) return;
    context.read<SettingsBloc>().add(const DatabaseDeleteRequested());
    context.read<CoachBloc?>()?.add(const CoachAllDataDeleteRequested());
  }

  void _showPrivacy() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Privacy'),
        content: const Text(
          'Your cards, sessions and recordings are stored on this device. There is no account, and nothing is sent anywhere.\n\n'
          'The one exception is the speaking coach\'s cloud feedback. It is off until you turn it on in the coach\'s settings, '
          'where you can also turn it off again.',
        ),
        actions: <Widget>[TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
      ),
    );
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsBloc, SettingsState>(
      listenWhen: (SettingsState p, SettingsState c) =>
          (c.errorMessage != null && c.errorMessage != p.errorMessage) ||
          (c.dbActionStatus != p.dbActionStatus && (c.dbActionStatus == DbActionStatus.success || c.dbActionStatus == DbActionStatus.failure)),
      listener: (BuildContext context, SettingsState state) {
        final String? message = state.dbActionMessage ?? state.errorMessage;
        if (message != null) _say(message);
      },
      builder: (BuildContext context, SettingsState state) {
        if (state.status == SettingsStatus.initial || state.status == SettingsStatus.loading) {
          return const Scaffold(body: SafeArea(child: ShimmerListPlaceholder(itemCount: 6, itemHeight: 56)));
        }
        final ColorScheme scheme = Theme.of(context).colorScheme;
        final bool busy = state.dbActionStatus == DbActionStatus.loading;

        Widget? spinner(DbAction action) =>
            busy && state.activeDbAction == action ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null;

        return Scaffold(
          body: CustomScrollView(
            slivers: <Widget>[
              const PageHeader(title: 'Settings'),
              SliverPadding(
                padding: AppLayout.pagePadding(context).copyWith(bottom: AppSpacing.huge),
                sliver: SliverList.list(
                  children: <Widget>[
                    const SectionTitle(title: 'Practice'),
                    _Group(
                      children: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.timer_outlined),
                          title: const Text('Default timer'),
                          subtitle: Text(formatPracticeDurationLabel(state.settings.defaultTimerSeconds)),
                          onTap: () => _pickTimer(state.settings.defaultTimerSeconds),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    const SectionTitle(title: 'Your data'),
                    _Group(
                      children: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.upload_outlined),
                          title: const Text('Back up'),
                          subtitle: const Text('Save your cards, sessions and favorites to a file. Recordings are not included.'),
                          trailing: spinner(DbAction.export),
                          onTap: busy ? null : () => context.read<SettingsBloc>().add(const DatabaseExportRequested()),
                        ),
                        ListTile(
                          leading: const Icon(Icons.download_outlined),
                          title: const Text('Restore'),
                          subtitle: const Text('Add everything from a backup file'),
                          trailing: spinner(DbAction.restore),
                          onTap: busy ? null : _restore,
                        ),
                        ListTile(
                          leading: Icon(Icons.delete_outline, color: scheme.error),
                          title: Text('Delete all data', style: TextStyle(color: scheme.error)),
                          trailing: spinner(DbAction.delete),
                          onTap: busy ? null : _deleteAll,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    const SectionTitle(title: 'About'),
                    _Group(
                      children: <Widget>[
                        ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Privacy'), onTap: _showPrivacy),
                        ListTile(
                          leading: const Icon(Icons.description_outlined),
                          title: const Text('Licences'),
                          onTap: () => showLicensePage(context: context, applicationName: AppStrings.appTitle, applicationVersion: _version),
                        ),
                        ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: const Text('Version'),
                          trailing: _version == null ? null : Text(_version!, style: Theme.of(context).textTheme.labelMedium),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: ListTile.divideTiles(context: context, tiles: children).toList(),
      ),
    );
  }
}

class _DefaultTimerSheet extends StatefulWidget {
  const _DefaultTimerSheet({required this.initialSeconds});

  final int initialSeconds;

  @override
  State<_DefaultTimerSheet> createState() => _DefaultTimerSheetState();
}

class _DefaultTimerSheetState extends State<_DefaultTimerSheet> {
  late int? _seconds = widget.initialSeconds;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SectionTitle(title: 'Default timer', subtitle: 'Each session starts with this. You can still change it before you speak.'),
          const SizedBox(height: AppSpacing.sm),
          DurationPicker(initialSeconds: widget.initialSeconds, onChanged: (int? s) => setState(() => _seconds = s)),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(onPressed: _seconds == null ? null : () => Navigator.of(context).pop(_seconds), child: const Text('Save')),
        ],
      ),
    );
  }
}

/// Pops `true` only after the user types DELETE and confirms.
class _DeleteConfirmDialog extends StatefulWidget {
  const _DeleteConfirmDialog();

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  final TextEditingController _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canDelete = _typed.text.trim().toUpperCase() == 'DELETE';
    return AlertDialog(
      scrollable: true,
      title: const Text('Delete all data?'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'This deletes your own cards, favorites, sessions, recordings, challenges and coach data, and resets your settings. '
            'It cannot be undone. The cards that come with the app stay.',
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _typed,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: AppTheme.destructiveButton(context),
          onPressed: canDelete ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Delete everything'),
        ),
      ],
    );
  }
}
