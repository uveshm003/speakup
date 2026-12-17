import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_button.dart';

import '../../domain/entities/coach_profile.dart';
import '../../domain/entities/coach_track.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_event.dart';

/// Track and profile (T-14). Only the track is needed; the rest makes scenarios and feedback fit the user.
class CoachSetupScreen extends StatefulWidget {
  const CoachSetupScreen({super.key});

  @override
  State<CoachSetupScreen> createState() => _CoachSetupScreenState();
}

class _CoachSetupScreenState extends State<CoachSetupScreen> {
  late CoachTrack _track;
  late final TextEditingController _role;
  late final TextEditingController _industry;
  late final TextEditingController _event;
  late Set<String> _goals;
  DateTime? _eventDate;

  @override
  void initState() {
    super.initState();
    final CoachProfile? p = context.read<CoachBloc>().state.profile;
    _track = p?.track ?? CoachTrack.student;
    _role = TextEditingController(text: p?.role ?? '');
    _industry = TextEditingController(text: p?.industry ?? '');
    _event = TextEditingController(text: p?.upcomingEvent ?? '');
    _goals = <String>{...?p?.goals};
    _eventDate = p?.eventDate;
  }

  @override
  void dispose() {
    _role.dispose();
    _industry.dispose();
    _event.dispose();
    super.dispose();
  }

  void _save() {
    context.read<CoachBloc>().add(
      CoachProfileSaved(
        CoachProfile(
          track: _track,
          role: _role.text.trim(),
          industry: _industry.text.trim(),
          goals: CoachGoals.all.where(_goals.contains).toList(),
          upcomingEvent: _event.text.trim(),
          eventDate: _event.text.trim().isEmpty ? null : _eventDate,
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool student = _track == CoachTrack.student;
    return Scaffold(
      appBar: AppBar(title: const Text('About you')),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: <Widget>[
          Text('Which fits you best?', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<CoachTrack>(
            segments: <ButtonSegment<CoachTrack>>[
              for (final CoachTrack t in CoachTrack.values) ButtonSegment<CoachTrack>(value: t, label: Text(t.label)),
            ],
            selected: <CoachTrack>{_track},
            onSelectionChanged: (Set<CoachTrack> s) => setState(() => _track = s.first),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(_track.description, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _role,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: student ? 'What you study (optional)' : 'Your role (optional)'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _industry,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: student ? 'Where you want to work (optional)' : 'Your industry (optional)'),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('What do you want to get better at?', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              for (final String g in CoachGoals.all)
                FilterChip(
                  label: Text(g),
                  selected: _goals.contains(g),
                  onSelected: (bool on) => setState(() => on ? _goals.add(g) : _goals.remove(g)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _event,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Something coming up? (optional)', hintText: 'Campus placement at an IT firm'),
            onChanged: (_) => setState(() {}),
          ),
          if (_event.text.trim().isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(_eventDate == null ? 'Add the date' : MaterialLocalizations.of(context).formatMediumDate(_eventDate!)),
              onTap: () async {
                final DateTime now = DateTime.now();
                final DateTime? d = await showDatePicker(
                  context: context,
                  firstDate: DateTime(now.year, now.month, now.day),
                  lastDate: now.add(const Duration(days: 365)),
                  initialDate: _eventDate ?? now.add(const Duration(days: 7)),
                );
                if (d != null) setState(() => _eventDate = d);
              },
            ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(label: 'Save', fullWidth: true, onPressed: _save),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
