import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/features/coach/data/repositories/coach_records_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/iap_entitlement_repository.dart';
import 'package:speakup/features/coach/data/repositories/usage_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/ai_output_report.dart';
import 'package:speakup/features/coach/domain/entities/coach_usage.dart';
import 'package:speakup/features/coach/domain/entities/entitlement.dart';
import 'package:speakup/features/coach/domain/entities/roleplay_session.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';

void main() {
  late Directory dir;
  late Box<String> box;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('coach_usage');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('coach_test');
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  group('usage', () {
    test('counts per calendar month', () async {
      final UsageRepositoryImpl repo = UsageRepositoryImpl(box);
      final DateTime dec = DateTime(2026, 12, 31, 23);
      await repo.addCloudFeedback(dec);
      await repo.addCloudFeedback(dec);
      await repo.addLiveSeconds(dec, 90);
      await repo.addCloudScenario(dec);
      final CoachUsage u = (await repo.month(dec)).getOrElse((_) => throw StateError('failed'));
      expect(u.month, '2026-12');
      expect(u.cloudFeedback, 2);
      expect(u.liveMinutes, 1.5);
      expect(u.cloudScenarios, 1);
      expect((await repo.month(DateTime(2027, 1, 1))).getOrElse((_) => throw StateError('failed')).cloudFeedback, 0);
    });

    test('keeps the latest 500 token entries, newest first', () async {
      final UsageRepositoryImpl repo = UsageRepositoryImpl(box);
      for (int i = 0; i < 505; i++) {
        await repo.logTokens('feedback', TokenUsage(model: 'm', inputTokens: i, outputTokens: 1, at: DateTime(2026, 12, 17)));
      }
      final List<TokenLogEntry> log = (await repo.tokenLog()).getOrElse((_) => throw StateError('failed'));
      expect(log, hasLength(500));
      expect(log.first.inputTokens, 504);
      expect(log.last.inputTokens, 5);
    });
  });

  group('records', () {
    RoleplaySession session(String id) => RoleplaySession(
      id: id,
      scenarioId: 's',
      scenarioTitle: 'Title',
      persona: RoleplayPersona.manager,
      live: false,
      createdAt: DateTime(2026, 12, 17),
      seconds: 120,
      lines: const <RoleplayLine>[RoleplayLine(RoleplaySpeaker.partner, 'Hi'), RoleplayLine(RoleplaySpeaker.user, 'Hello')],
    );

    test('keeps the latest 50 roleplays, newest first, and saving again replaces', () async {
      final CoachRecordsRepositoryImpl repo = CoachRecordsRepositoryImpl(box);
      for (int i = 0; i < 52; i++) {
        await repo.saveRoleplay(session('r$i'));
      }
      await repo.saveRoleplay(session('r51'));
      final List<RoleplaySession> all = (await repo.roleplays()).getOrElse((_) => throw StateError('failed'));
      expect(all, hasLength(50));
      expect(all.first.id, 'r51');
      expect(all.first.lines.last.speaker, RoleplaySpeaker.user);
    });

    test('reports are kept until cleared', () async {
      final CoachRecordsRepositoryImpl repo = CoachRecordsRepositoryImpl(box);
      await repo.saveReport(
        AiOutputReport(
          id: 'a',
          createdAt: DateTime(2026, 12, 17),
          kind: 'feedback',
          model: 'gemma',
          promptVersion: 'feedback-v1',
          reason: AiReportReason.wrong,
          content: 'Clarity 2/5',
        ),
      );
      final List<AiOutputReport> reports = (await repo.reports()).getOrElse((_) => throw StateError('failed'));
      expect(reports.single.reason, AiReportReason.wrong);
      expect(reports.single.toShareText(), contains('feedback-v1'));
      await repo.clear();
      expect((await repo.reports()).getOrElse((_) => throw StateError('failed')), isEmpty);
    });
  });

  group('entitlement', () {
    test('Pro lapses a week after the store last confirmed it', () async {
      DateTime now = DateTime(2026, 12, 17);
      final IapEntitlementRepository repo = IapEntitlementRepository(box, clock: () => now);
      expect(repo.current.isPro, isFalse);
      await box.put(IapEntitlementRepository.stateKey, '{"productId":"speakup_pro_monthly","confirmedAt":"2026-12-17T00:00:00.000"}');
      expect(repo.current.source, EntitlementSource.store);
      now = DateTime(2026, 12, 23);
      expect(repo.current.isPro, isTrue);
      now = DateTime(2026, 12, 25);
      expect(repo.current.isPro, isFalse);
    });

    test('debug builds can pretend to be Pro', () async {
      final IapEntitlementRepository repo = IapEntitlementRepository(box);
      await repo.setDebugPro(true);
      expect(repo.current.source, EntitlementSource.debug);
      await repo.setDebugPro(false);
      expect(repo.current.isPro, isFalse);
    });
  });
}
