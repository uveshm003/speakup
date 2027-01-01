import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/constants/app_strings.dart';
import 'package:speakup/core/widgets/app_sheet.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_event.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';
import 'package:speakup/features/practice/presentation/widgets/duration_picker.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_event.dart';
import 'package:speakup/features/settings/presentation/bloc/settings_state.dart';

/// Settings, opened from the practice page: practice default, backups, and what the app is.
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
    final int? seconds = await showAppSheet<int>(context, (_) => _DefaultTimerSheet(initialSeconds: current));
    if (seconds != null && mounted) context.read<SettingsBloc>().add(DefaultTimerChanged(seconds));
  }

  void _backUp() => context.read<SettingsBloc>().add(DatabaseExportRequested(origin: centreOf(context)));

  Future<void> _restore() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: <String>['json'],
        dialogTitle: 'Choose a SpeakUp backup',
      );
      if (file == null || !mounted) return;
      final String? path = file.path;
      if (path == null) return _say('That file could not be read. Copy it to this phone first, then try again.');
      context.read<SettingsBloc>().add(DatabaseRestoreRequested(path));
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
          return Scaffold(
            appBar: AppBar(),
            body: const LoadingWidget(message: 'Opening settings…'),
          );
        }
        final bool busy = state.dbActionStatus == DbActionStatus.loading;
        bool running(DbAction action) => busy && state.activeDbAction == action;

        return Scaffold(
          appBar: AppBar(),
          body: PageBody(
            children: <Widget>[
              Semantics(header: true, child: Text('Settings', style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(height: AppSpacing.xl),
              const SectionTitle(title: 'Practice'),
              RuledRow(
                title: 'Default timer',
                subtitle: formatPracticeDurationLabel(state.settings.defaultTimerSeconds),
                action: 'Change',
                onTap: () => _pickTimer(state.settings.defaultTimerSeconds),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const SectionTitle(title: 'Your data'),
              RuledRow(
                title: 'Back up',
                subtitle: running(DbAction.export)
                    ? 'Writing the file…'
                    : 'Save your cards, sessions and saved list to a file. Recordings are not included.',
                onTap: busy ? null : _backUp,
              ),
              RuledRow(
                title: 'Restore',
                subtitle: running(DbAction.restore) ? 'Reading the file…' : 'Add everything from a backup file.',
                onTap: busy ? null : _restore,
              ),
              RuledRow(
                title: 'Delete all data',
                titleColor: Theme.of(context).colorScheme.error,
                subtitle: running(DbAction.delete) ? 'Deleting…' : null,
                onTap: busy ? null : _deleteAll,
              ),
              const SizedBox(height: AppSpacing.xxl),
              const SectionTitle(title: 'About'),
              RuledRow(title: 'Privacy', onTap: _showPrivacy),
              RuledRow(
                title: 'Licences',
                onTap: () => showLicensePage(context: context, applicationName: AppStrings.appTitle, applicationVersion: _version),
              ),
              RuledRow(
                title: 'Version',
                trailing: _version == null ? null : Text(_version!, style: Theme.of(context).textTheme.labelMedium),
              ),
            ],
          ),
        );
      },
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
    return AppSheet(
      title: 'Default timer',
      children: <Widget>[
        Text('Each session starts with this. You can still change it before you speak.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        DurationPicker(initialSeconds: widget.initialSeconds, onChanged: (int? s) => setState(() => _seconds = s)),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: _seconds == null ? null : () => Navigator.of(context).pop(_seconds), child: const Text('Save')),
      ],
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
            'This deletes your own cards, saved list, sessions, recordings, challenges and coach data, and resets your settings. '
            'It cannot be undone. The cards that come with the app stay.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('Type DELETE to confirm.'),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _typed,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'DELETE'),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: AppTheme.destructiveButton(context),
          onPressed: canDelete ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Delete all'),
        ),
      ],
    );
  }
}
