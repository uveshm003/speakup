import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/device_ai_support.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/domain/entities/entitlement.dart';
import 'package:speakup/features/coach/domain/repositories/entitlement_repository.dart';

class FakeModelManager extends ModelManager {
  FakeModelManager({this.onWifi = true, this.enoughSpace = true});

  bool onWifi;
  bool enoughSpace;
  final Map<String, ModelState> states = <String, ModelState>{};
  final List<String> installed = <String>[];
  final StreamController<Map<String, ModelState>> _c = StreamController<Map<String, ModelState>>.broadcast();

  void set(String id, ModelState s) {
    states[id] = s;
    _c.add(Map<String, ModelState>.of(states));
  }

  @override
  Stream<Map<String, ModelState>> get changes => _c.stream;

  @override
  ModelState stateOf(String id) => states[id] ?? ModelState.notInstalled;

  @override
  Future<void> refresh() async {}

  @override
  Future<DownloadCheck> check(ModelSpec spec) async => DownloadCheck(onWifi: onWifi, enoughSpace: enoughSpace);

  @override
  Future<void> install(ModelSpec spec) async {
    installed.add(spec.id);
    set(spec.id, const ModelState(ModelPhase.installed));
  }

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> delete(String id) async => set(id, ModelState.notInstalled);

  @override
  String? speechModelDir(String id) => stateOf(id).isInstalled ? '/models/$id' : null;
}

/// A partner that plays a fixed script when started and records what it was told.
class FakePartner implements RoleplayPartner {
  FakePartner({this.live = false});

  final bool live;
  final StreamController<RoleplayState> _c = StreamController<RoleplayState>.broadcast();
  RoleplayState _s = const RoleplayState();

  void push(RoleplayState s) {
    _s = s;
    _c.add(s);
  }

  @override
  bool get pushToTalk => !live;

  @override
  Stream<RoleplayState> get states => _c.stream;

  @override
  RoleplayState get state => _s;

  @override
  Future<void> start() async =>
      push(const RoleplayState(status: RoleplayStatus.ready, lines: <RoleplayLine>[RoleplayLine(RoleplaySpeaker.partner, 'Hello')]));

  @override
  Future<void> startTalking() async {}

  @override
  Future<void> stopTalking() async {}

  @override
  Future<void> end() async => push(_s.copyWith(status: RoleplayStatus.ended));
}

class FakeAiServices implements AiServices {
  FakeAiServices({
    this.support = const DeviceAiSupport(speech: true, languageModel: true),
    FakeModelManager? models,
    this.online = true,
    this.cloudConfigured = true,
    this.allowances = const CloudAllowances(
      feedbackEnabled: true,
      liveEnabled: true,
      scenariosEnabled: true,
      freeFeedbackPerMonth: 3,
      proFeedbackPerMonth: 150,
      proLiveMinutesPerMonth: 60,
      liveSessionMaxMinutes: 10,
    ),
  }) : models = models ?? FakeModelManager();

  @override
  final DeviceAiSupport support;
  @override
  final FakeModelManager models;
  bool online;
  @override
  final bool cloudConfigured;
  @override
  final CloudAllowances allowances;
  final Map<AiRoute, TextGenerator> generators = <AiRoute, TextGenerator>{};
  FakePartner? partner;
  RoleplayRoute? partnerRoute;
  bool released = false;

  @override
  SpeechAnalyzer? get analyzer => null;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<TextGenerator?> generator(AiRoute route, {void Function(TokenUsage usage)? onUsage}) async => generators[route];

  @override
  Future<String> newTakePath(String takeId) async => '/tmp/$takeId.wav';

  @override
  Future<String?> finishTakeAudio(String tempPath, String takeId, {required bool keep}) async => keep ? '/kept/$takeId.wav' : null;

  @override
  Future<void> deleteAudio(String path) async {}

  @override
  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  }) async {
    partnerRoute = route;
    return partner;
  }

  @override
  Future<void> releaseModels() async => released = true;
}

class FakeEntitlements implements EntitlementRepository {
  Entitlement value = Entitlement.free;
  List<ProProduct> offered = const <ProProduct>[];
  final StreamController<Entitlement> _c = StreamController<Entitlement>.broadcast();

  @override
  Entitlement get current => value;

  @override
  Stream<Entitlement> get changes => _c.stream;

  void set(Entitlement e) {
    value = e;
    _c.add(e);
  }

  @override
  Future<void> start() async {}

  @override
  Future<Either<Failure, List<ProProduct>>> products() async => Right<Failure, List<ProProduct>>(offered);

  @override
  Future<Either<Failure, void>> buy(ProProduct product) async {
    set(Entitlement(source: EntitlementSource.store, productId: product.id, confirmedAt: DateTime(2026, 12, 17)));
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> restore() async => const Right<Failure, void>(null);

  @override
  Future<void> setDebugPro(bool on) async => set(on ? const Entitlement(source: EntitlementSource.debug) : Entitlement.free);
}

ModelSpec get speechSpec => ModelCatalog.whisperTiny;

/// The web's answer: no speech, no language model.
class DeviceAiSupportNone extends DeviceAiSupport {
  const DeviceAiSupportNone() : super(speech: false, languageModel: false, reason: 'Not available in the browser.');
}
