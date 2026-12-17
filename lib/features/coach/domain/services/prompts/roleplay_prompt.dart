import '../../entities/coach_profile.dart';
import '../../entities/scenario.dart';

/// System instructions for the roleplay partner.
abstract final class RoleplayPrompt {
  static const String version = 'roleplay-v1';

  /// How many questions the partner asks before closing the conversation.
  static const int turns = 4;

  static String system(Scenario scenario, CoachProfile? profile) {
    final String who = switch (scenario.persona) {
      RoleplayPersona.interviewer => 'an interviewer at the company',
      RoleplayPersona.manager => "the user's manager",
      RoleplayPersona.client => 'a client from an overseas team',
      RoleplayPersona.moderator => 'the moderator of a group discussion',
    };
    return '''
You are $who in a speaking rehearsal. Stay in that role the whole time.
Situation: ${scenario.brief}
The user is practising: ${scenario.task}
${profile == null || profile.role.isEmpty ? '' : 'The user is: ${profile.role}${profile.industry.isEmpty ? '' : ', ${profile.industry}'}.'}

Rules:
- Speak naturally, the way this person would in India or on a call with an overseas team.
- Keep every reply to one or two short sentences, then ask one follow-up question about what the user just said.
- Push gently on vague answers: ask for an example, a number or the user's own part in it.
- Never coach, score or correct the user during the conversation.
- After ${turns} of your questions, thank the user and close the conversation in one sentence, with no question.''';
  }
}
