import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/word_tabs.dart';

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

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? saved = _eventDate;
    final DateTime? d = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: now.add(const Duration(days: 365)),
      // The saved date may have passed since; the picker refuses to open on a day before its first.
      initialDate: saved == null || saved.isBefore(today) ? now.add(const Duration(days: 7)) : saved,
    );
    if (d != null && mounted) setState(() => _eventDate = d);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool student = _track == CoachTrack.student;
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: <Widget>[
          Semantics(header: true, child: Text('About you', style: text.titleLarge)),
          const SizedBox(height: AppSpacing.xl),
          Text('Which fits you best?', style: text.titleMedium),
          WordOptions<CoachTrack>(
            options: <(CoachTrack, String)>[for (final CoachTrack t in CoachTrack.values) (t, t.label)],
            selected: _track,
            onSelected: (CoachTrack t) => setState(() => _track = t),
          ),
          Text(_track.description, style: text.bodySmall),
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
          const SizedBox(height: AppSpacing.xxl),
          const SectionTitle(title: 'What do you want to get better at?', subtitle: 'Pick as many as you like.'),
          Wrap(
            spacing: AppSpacing.xl,
            children: <Widget>[
              for (final String g in CoachGoals.all)
                WordOption(
                  label: g,
                  selected: _goals.contains(g),
                  exclusive: false,
                  onTap: () => setState(() => _goals.contains(g) ? _goals.remove(g) : _goals.add(g)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          const SectionTitle(title: 'Is something coming up?'),
          TextField(
            controller: _event,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'What it is (optional)', hintText: 'Campus placement at an IT firm'),
            onChanged: (_) => setState(() {}),
          ),
          if (_event.text.trim().isNotEmpty)
            RuledRow(
              title: _eventDate == null ? 'No date yet' : MaterialLocalizations.of(context).formatFullDate(_eventDate!),
              action: _eventDate == null ? 'Add' : 'Change',
              onTap: _pickDate,
            ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(onPressed: _save, child: const Text('Save')),
      ),
    );
  }
}
