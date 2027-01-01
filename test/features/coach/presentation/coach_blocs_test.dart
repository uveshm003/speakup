import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/voice/coach_recorder.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/features/coach/data/datasources/scenario_asset_source.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/coach_records_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/data/repositories/scenario_repository_impl.dart';
import 'package:speakup/features/coach/data/repositories/usage_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/coach_preferences.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/coach_usage.dart';
import 'package:speakup/features/coach/domain/entities/entitlement.dart';
import 'package:speakup/features/coach/domain/entities/roleplay_session.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_event.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_state.dart';
import 'package:speakup/features/coach/presentation/bloc/paywall_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/roleplay_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/scenario_library_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_event.dart';
import 'package:speakup/features/coach/presentation/bloc/take_state.dart';

import '../domain/generate_feedback_test.dart' show ScriptedGenerator, scenario;
import '../domain/generate_scenario_test.dart' show scenarioJson;
import '../fakes.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late Box<String> box;
  late FakeAiServices ai;
  late FakeEntitlements pro;
  late CoachBloc coach;
  late UsageRepositoryImpl usage;
  late CoachRecordsRepositoryImpl records;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('coach_blocs');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('coach_test');
    ai = FakeAiServices();
    pro = FakeEntitlements();
    usage = UsageRepositoryImpl(box);
    records = CoachRecordsRepositoryImpl(box);
    coach = CoachBloc(
      ai: Future<FakeAiServices>.value(ai),
      profiles: CoachProfileRepositoryImpl(box),
      takes: MemoryTakeRepository(),
      records: records,
      usage: usage,
      entitlements: pro,
    );
  });

  tearDown(() async {
    await coach.close();
    await box.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  Future<void> start({CoachProfile? profile, bool consent = true}) async {
    if (profile != null) coach.add(CoachProfileSaved(profile));
    if (consent) coach.add(const CoachPreferencesChanged(CoachPreferences(cloudConsentVersion: CoachPreferences.currentCloudConsentVersion)));
    coach.add(const CoachStarted());
    await settle();
  }

  group('CoachBloc', () {
    test('starts ready with the device, models and allowances', () async {
      ai.models.set(ModelCatalog.whisperTiny.id, const ModelState(ModelPhase.installed));
      await start();
      expect(coach.state.status, CoachStatus.ready);
      expect(coach.state.available, isTrue);
      expect(coach.state.hasSpeechModel, isTrue);
      expect(coach.state.cloudFeedbackAllowance, 3);
    });

    test('asks before downloading off Wi-Fi, then downloads when confirmed', () async {
      await start();
      ai.models.onWifi = false;
      coach.add(CoachModelInstallRequested(ModelCatalog.gemma));
      await settle();
      expect(coach.state.prompt?.spec?.id, ModelCatalog.gemma.id);
      expect(ai.models.installed, isEmpty);
      coach.add(CoachModelInstallRequested(ModelCatalog.gemma, confirmed: true));
      await settle();
      expect(ai.models.installed, <String>[ModelCatalog.gemma.id]);
      expect(coach.state.hasCoachModel, isTrue);
    });

    test('refuses a download without room', () async {
      await start();
      ai.models.enoughSpace = false;
      coach.add(CoachModelInstallRequested(ModelCatalog.whisperBase, confirmed: true));
      await settle();
      expect(coach.state.prompt?.message, contains('Not enough free space'));
      expect(ai.models.installed, isEmpty);
    });

    test('deleting the coach model frees it from memory first', () async {
      await start();
      coach.add(CoachModelDeleteRequested(ModelCatalog.gemma.id));
      await settle();
      expect(ai.released, isTrue);
    });

    test('follows Pro changes from the store', () async {
      await start();
      pro.set(const Entitlement(source: EntitlementSource.store, productId: 'speakup_pro_yearly'));
      await settle();
      expect(coach.state.isPro, isTrue);
      expect(coach.state.cloudFeedbackAllowance, 150);
    });

    test('deleting all data clears the profile and consent but keeps usage', () async {
      await start(profile: const CoachProfile(track: CoachTrack.professional));
      await usage.addCloudFeedback(DateTime.now());
      coach.add(const CoachAllDataDeleteRequested());
      coach.add(const CoachUsageRefreshRequested());
      await settle();
      expect(coach.state.profile, isNull);
      expect(coach.state.preferences.hasCloudConsent, isFalse);
      expect(coach.state.usage.cloudFeedback, 1);
    });
  });

  group('ScenarioLibraryBloc', () {
    ScenarioLibraryBloc library() => ScenarioLibraryBloc(
      scenarios: ScenarioRepositoryImpl(ScenarioAssetSource(rootBundle), box),
      usage: usage,
      ai: Future<FakeAiServices>.value(ai),
      coach: () => coach.state,
      onUsageChanged: () => coach.add(const CoachUsageRefreshRequested()),
    );

    test('loads the packs for the track, core packs first', () async {
      await start(profile: const CoachProfile(track: CoachTrack.student));
      final ScenarioLibraryBloc b = library()..add(const ScenarioLibraryLoadRequested(CoachTrack.student));
      await settle();
      expect(b.state.status, ScenarioLibraryStatus.ready);
      expect(b.state.packs.first.isCore, isTrue);
      expect(b.state.packs.every((p) => p.track == CoachTrack.student), isTrue);
      await b.close();
    });

    test('says what to download when nothing can write a scenario', () async {
      await start(profile: const CoachProfile(track: CoachTrack.student));
      final ScenarioLibraryBloc b = library()..add(const ScenarioGenerateRequested());
      await settle();
      expect(b.state.message, contains('coach model'));
      await b.close();
    });

    test('writes a scenario on the phone and saves it', () async {
      ai.models.set(ModelCatalog.gemma.id, const ModelState(ModelPhase.installed));
      ai.generators[AiRoute.onDevice] = ScriptedGenerator('gemma', <Object>[scenarioJson()]);
      await start(profile: const CoachProfile(track: CoachTrack.professional));
      final ScenarioLibraryBloc b = library()..add(const ScenarioLibraryLoadRequested(CoachTrack.professional));
      await settle();
      b.add(const ScenarioGenerateRequested());
      await settle();
      expect(b.state.newScenarioId, isNotNull);
      expect(b.state.generated.single.isGenerated, isTrue);
      expect((await usage.month(DateTime.now())).getOrElse((_) => throw StateError('')).cloudScenarios, 0);
      await b.close();
    });

    test('a Pro scenario written in the cloud counts against the month', () async {
      ai.generators[AiRoute.cloud] = ScriptedGenerator('gemini', <Object>[scenarioJson()]);
      pro.set(const Entitlement(source: EntitlementSource.debug));
      await start(profile: const CoachProfile(track: CoachTrack.professional));
      final ScenarioLibraryBloc b = library()..add(const ScenarioGenerateRequested());
      await settle();
      expect(b.state.generated, hasLength(1));
      final CoachUsage u = (await usage.month(DateTime.now())).getOrElse((_) => throw StateError(''));
      expect(u.cloudScenarios, 1);
      await b.close();
    });
  });

  group('RoleplayBloc', () {
    RoleplayBloc roleplay() => RoleplayBloc(
      scenario: scenario,
      ai: Future<FakeAiServices>.value(ai),
      records: records,
      usage: usage,
      coach: () => coach.state,
      onUsageChanged: () {},
    );

    test('explains what is missing when roleplay cannot run', () async {
      await start();
      final RoleplayBloc b = roleplay()..add(const RoleplayStartRequested());
      await settle();
      expect(b.state.route, RoleplayRoute.unavailable);
      expect(b.state.unavailableReason, contains('Download'));
      await b.close();
    });

    test('a push-to-talk roleplay is saved when it ends', () async {
      ai.models
        ..set(ModelCatalog.gemma.id, const ModelState(ModelPhase.installed))
        ..set(ModelCatalog.whisperTiny.id, const ModelState(ModelPhase.installed));
      ai.partner = FakePartner();
      await start();
      final RoleplayBloc b = roleplay()..add(const RoleplayStartRequested());
      await settle();
      expect(ai.partnerRoute, RoleplayRoute.pushToTalk);
      ai.partner!.push(
        const RoleplayState(
          status: RoleplayStatus.ready,
          seconds: 40,
          lines: <RoleplayLine>[RoleplayLine(RoleplaySpeaker.partner, 'Hello'), RoleplayLine(RoleplaySpeaker.user, 'Hi, thanks for having me')],
        ),
      );
      b.add(const RoleplayEndRequested());
      await settle();
      expect(b.state.saved, isTrue);
      final List<RoleplaySession> saved = (await records.roleplays()).getOrElse((_) => throw StateError(''));
      expect(saved.single.live, isFalse);
      expect((await usage.month(DateTime.now())).getOrElse((_) => throw StateError('')).liveSeconds, 0, reason: 'push-to-talk is free');
      await b.close();
    });

    test('Pro on the cloud gets a live call, and its minutes count', () async {
      ai.partner = FakePartner(live: true);
      pro.set(const Entitlement(source: EntitlementSource.debug));
      await start();
      final RoleplayBloc b = roleplay()..add(const RoleplayStartRequested());
      await settle();
      expect(ai.partnerRoute, RoleplayRoute.live);
      ai.partner!.push(
        const RoleplayState(status: RoleplayStatus.ready, seconds: 90, lines: <RoleplayLine>[RoleplayLine(RoleplaySpeaker.user, 'Hello')]),
      );
      b.add(const RoleplayEndRequested());
      await settle();
      expect((await usage.month(DateTime.now())).getOrElse((_) => throw StateError('')).liveSeconds, 90);
      await b.close();
    });

    test('a live call left without ending it is saved and counted once', () async {
      ai.partner = FakePartner(live: true);
      pro.set(const Entitlement(source: EntitlementSource.debug));
      await start();
      final RoleplayBloc b = roleplay()..add(const RoleplayStartRequested());
      await settle();
      ai.partner!.push(
        const RoleplayState(status: RoleplayStatus.ready, seconds: 90, lines: <RoleplayLine>[RoleplayLine(RoleplaySpeaker.user, 'Hello')]),
      );
      await settle();
      await b.close();
      await settle();
      expect((await usage.month(DateTime.now())).getOrElse((_) => throw StateError('')).liveSeconds, 90);
      expect((await records.roleplays()).getOrElse((_) => throw StateError('')), hasLength(1));
    });
  });

  group('PaywallBloc', () {
    test('lists the plans and turns Pro on after a purchase', () async {
      pro.offered = const <ProProduct>[
        ProProduct(id: 'speakup_pro_yearly', plan: ProPlan.yearly, title: 'Yearly', price: '₹1,499'),
        ProProduct(id: 'speakup_pro_monthly', plan: ProPlan.monthly, title: 'Monthly', price: '₹199'),
      ];
      final PaywallBloc b = PaywallBloc(entitlements: pro)..add(const PaywallLoadRequested());
      await settle();
      expect(b.state.products, hasLength(2));
      b.add(PaywallBuyRequested(pro.offered.first));
      await settle();
      expect(b.state.entitlement.isPro, isTrue);
      await b.close();
    });
  });

  test('a microphone that will not start leaves the take ready, with a message', () async {
    final TakeBloc bloc = TakeBloc(
      scenario: scenario,
      ai: Future<FakeAiServices>.value(ai),
      takes: MemoryTakeRepository(),
      usage: usage,
      coach: () => coach.state,
      onUsageChanged: () {},
      recorder: _BrokenRecorder(),
    );
    addTearDown(bloc.close);

    bloc.add(const TakeStartRequested());
    await settle();

    expect(bloc.state.phase, TakePhase.ready);
    expect(bloc.state.message, contains('microphone could not start'));
  });
}

/// A recorder with permission whose start fails, as when another app holds the microphone.
class _BrokenRecorder extends CoachRecorder {
  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> startWav(String path) async => throw Exception('busy');
}
