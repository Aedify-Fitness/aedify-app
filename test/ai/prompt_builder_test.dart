import 'dart:io';

import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/instruction_set/instruction_set_repository.dart';
import 'package:aedify/ai/instruction_set/instruction_set_version.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/privacy/ai_privacy_guard.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/prompts/prompt_template.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/reference/reference_selection_policy.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ai_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final builder = AiTestSupport.promptBuilder();
  const guard = AiPrivacyGuard();
  final startable = AiOperationId.values.where(
    AiOperationRegistry.isUserStartable,
  );

  Matcher failsWith(AiErrorCode code) =>
      throwsA(isA<AiFailure>().having((f) => f.code, 'code', code));

  group('bundled assets', () {
    test('match the locked reference documents byte for byte', () {
      final name = InstructionSetVersion.assetPath.split('/').last;
      expect(
        File(InstructionSetVersion.assetPath).readAsBytesSync(),
        File('references/$name').readAsBytesSync(),
      );
      for (final file in ReferenceFile.values) {
        expect(
          File(file.assetPath).readAsBytesSync(),
          File('references/${file.fileName}').readAsBytesSync(),
          reason: file.fileName,
        );
      }
    });

    test('every section and template exists in the instruction set', () async {
      final set = await InstructionSetRepository().load();
      for (final section in InstructionSection.values) {
        expect(set.section(section), isNotEmpty, reason: section.name);
      }
      for (final template in PromptTemplate.values) {
        expect(set.template(template), isNotEmpty, reason: template.name);
      }
    });
  });

  group('operation registry', () {
    test('covers every operation and rejects unknown ones', () {
      for (final id in AiOperationId.values) {
        final spec = AiOperationRegistry.of(id);
        expect(spec.id, id);
        expect(spec.consents, contains(AiConsentType.byokTerms));
        expect(AiOperationRegistry.lookup(id.category, id.subtype)?.id, id);
        if (spec.isStructured && AiOperationRegistry.isUserStartable(id)) {
          expect(spec.repairOperation, isNotNull, reason: id.key);
        }
        if (!spec.isStructured) expect(spec.repairOperation, isNull);
      }
      expect(AiOperationRegistry.lookup('DAILY_WORKOUT', 'other'), isNull);
    });

    test('media and imports need their own consent every time', () {
      for (final (id, type) in [
        (AiOperationId.importParse, AiConsentType.externalImport),
        (AiOperationId.importImageParse, AiConsentType.imageImport),
        (AiOperationId.physiqueAnalyze, AiConsentType.progressMedia),
        (AiOperationId.physiqueCompare, AiConsentType.progressMedia),
      ]) {
        expect(AiOperationRegistry.of(id).consents, contains(type));
        expect(type.isPerOperation, isTrue);
      }
    });
  });

  group('every prompt', () {
    for (final id in startable) {
      test('${id.key} is complete, scoped and safe to send', () async {
        final spec = AiOperationRegistry.of(id);
        final prompt = await builder.build(spec, AiTestSupport.inputsFor(id));
        final text = AiTestSupport.allText(prompt);
        expect(text, isNot(contains('{{')));
        expect(prompt.messages.last.role, AiMessageRole.user);
        expect(
          prompt.estimatedInputTokens,
          lessThanOrEqualTo(AiOperationSpec.maxInputTokens),
        );
        expect(prompt.references.length, lessThanOrEqualTo(3));
        expect(prompt.responseTypes, spec.responseTypes);
        final isAthlete = spec.contextPolicy == AiContextPolicy.athlete;
        if (!isAthlete) {
          expect(text, isNot(contains('## ATHLETE PROFILE')));
          expect(text, isNot(contains('## LIFT LOG')));
        }
        // These two name their exercises in app-supplied programme JSON.
        const inlined = {
          AiOperationId.swapApplyUpdate,
          AiOperationId.deloadWeek,
        };
        if (spec.requiresCandidates && !inlined.contains(id)) {
          expect(text, contains('"id":101'));
        }
        if (spec.isStructured) {
          for (final type in spec.responseTypes) {
            expect(text, contains(type.code), reason: 'schema for $type');
          }
        }
        guard.check(prompt, origin: spec, consents: spec.consents);

        if (spec.repairOperation == null) return;
        final repair = await builder.buildRepair(
          spec,
          RepairInputs(
            expectedTypes: spec.responseTypes,
            errorsJson: '[{"code":"invalid_json"}]',
            invalidJson: '{"broken"',
            candidates: spec.requiresCandidates
                ? AiFixtureAnswers.candidates
                : const [],
            isBeginner: false,
          ),
          profileValues: const {'profile.name': AiTestSupport.profileMarker},
        );
        final repairText = AiTestSupport.allText(repair);
        expect(repairText, isNot(contains('{{')));
        expect(repairText, contains('{"broken"'));
        expect(repairText, isNot(contains(AiTestSupport.logMarker)));
        expect(repair.images, isEmpty);
        expect(
          repairText.contains(AiTestSupport.profileMarker),
          isAthlete,
          reason: 'only athlete flows may repeat the profile',
        );
        guard.check(repair, origin: spec, consents: spec.consents);
      });
    }
  });

  group('fails closed', () {
    final daily = AiOperationRegistry.of(AiOperationId.dailyWorkout);

    test('on unknown, missing or forbidden inputs', () async {
      await expectLater(
        builder.build(daily, const PromptInputs(values: {'request.x': 'y'})),
        failsWith(AiErrorCode.unknown),
      );
      await expectLater(
        builder.build(
          AiOperationRegistry.of(AiOperationId.programmeGeneral),
          const PromptInputs(candidates: AiFixtureAnswers.candidates),
        ),
        failsWith(AiErrorCode.unknown),
      );
      await expectLater(
        builder.build(
          AiOperationRegistry.of(AiOperationId.importParse),
          const PromptInputs(
            values: {
              'import.file_type': 'csv',
              'import.extracted_content': 'Bench 3x8',
              'profile.name': 'A',
            },
          ),
        ),
        failsWith(AiErrorCode.privacyGuardBlocked),
      );
      await expectLater(
        builder.build(daily, PromptInputs(images: [AiTestSupport.image])),
        failsWith(AiErrorCode.privacyGuardBlocked),
      );
    });

    test('user text cannot inject placeholders', () async {
      final prompt = await builder.build(
        daily,
        const PromptInputs(
          values: {'request.focus': '{{profile.injuries}}'},
          candidates: AiFixtureAnswers.candidates,
        ),
      );
      expect(prompt.messages.last.text, contains('{{profile.injuries}}'));
    });

    test('trims old chat first, then stops when still too large', () async {
      final chat = AiOperationRegistry.of(AiOperationId.chat);
      final prompt = await builder.build(
        chat,
        PromptInputs(
          userMessage: 'Latest question',
          history: [
            for (var i = 0; i < 40; i++) ...[
              AiPromptMessage.user('q$i ${'word ' * 900}'),
              AiPromptMessage(AiMessageRole.assistant, 'a$i'),
            ],
          ],
        ),
      );
      expect(prompt.trimmedMessageCount, greaterThan(0));
      expect(prompt.messages.first.role, AiMessageRole.user);
      expect(prompt.messages.last.text, 'Latest question');
      await expectLater(
        builder.build(chat, PromptInputs(userMessage: 'word ' * 90000)),
        failsWith(AiErrorCode.payloadTooLarge),
      );
    });
  });

  group('privacy guard', () {
    final chat = AiOperationRegistry.of(AiOperationId.chat);

    test('blocks a prompt without consent', () async {
      final prompt = await builder.build(
        chat,
        const PromptInputs(userMessage: 'Hello'),
      );
      expect(
        () => guard.check(prompt, origin: chat, consents: const {}),
        failsWith(AiErrorCode.consentRequired),
      );
    });

    for (final secret in [
      'sk-test-privacy-sentinel-123456',
      'AIzaSyA-1234567890abcdefghij',
      'Bearer abcdefghijklmnop.qrst',
      'ai_provider_api_key:abc',
      'file:///private/x.jpg',
      '/var/mobile/Containers/x',
      '/data/user/0/app',
      'INSERT INTO user_profile',
    ]) {
      test('blocks "${secret.substring(0, 8)}"', () async {
        final prompt = await builder.build(
          chat,
          PromptInputs(userMessage: 'look: $secret'),
        );
        expect(
          () => guard.check(prompt, origin: chat, consents: chat.consents),
          failsWith(AiErrorCode.privacyGuardBlocked),
        );
      });
    }

    test('blocks a prompt built for another operation', () async {
      final prompt = await builder.build(
        chat,
        const PromptInputs(userMessage: 'Hello'),
      );
      final import = AiOperationRegistry.of(AiOperationId.importParse);
      expect(
        () => guard.check(prompt, origin: import, consents: import.consents),
        failsWith(AiErrorCode.privacyGuardBlocked),
      );
    });
  });

  group('reference selection', () {
    const policy = ReferenceSelectionPolicy();
    const hybrid = {GoalTag.increaseStrength, GoalTag.buildMuscle};
    List<ReferenceFile> select(
      AiOperationId id, {
      bool isBeginner = false,
      Set<GoalTag> goals = hybrid,
      String text = '',
      Set<ReferenceFile> excluded = const {},
    }) => policy.select(
      spec: AiOperationRegistry.of(id),
      isBeginner: isBeginner,
      goals: goals,
      requestText: text,
      excluded: excluded,
    );

    test('file 09 is for eligible non-beginners only', () {
      const file = ReferenceFile.powerbuilding;
      expect(select(AiOperationId.programmeGeneral), contains(file));
      expect(select(AiOperationId.dailyWorkout), [file]);
      expect(
        select(AiOperationId.programmeGeneral, isBeginner: true),
        isNot(contains(file)),
      );
      expect(
        select(
          AiOperationId.dailyWorkout,
          isBeginner: true,
          text: 'powerbuilding',
        ),
        isEmpty,
      );
      expect(
        select(AiOperationId.dailyWorkout, goals: const {GoalTag.loseWeight}),
        isEmpty,
      );
      expect(select(AiOperationId.dailyWorkout, text: 'knee pain'), isEmpty);
    });

    test('files switched off in Settings are never sent', () {
      final all = ReferenceFile.values.toSet();
      for (final id in AiOperationId.values) {
        expect(
          select(id, text: 'powerbuilding protein', excluded: all),
          isEmpty,
          reason: id.name,
        );
      }
      expect(
        select(
          AiOperationId.programmeGeneral,
          excluded: const {ReferenceFile.programming},
        ),
        isNot(contains(ReferenceFile.programming)),
      );
    });

    test('programmes always carry the programming file, imports none', () {
      expect(
        select(AiOperationId.programmeBeginnerPathA, isBeginner: true),
        containsAll([ReferenceFile.programming, ReferenceFile.gettingStarted]),
      );
      expect(select(AiOperationId.importParse), isEmpty);
      expect(select(AiOperationId.physiqueAnalyze), isEmpty);
    });

    test('chat picks by topic and never more than three files', () {
      expect(
        select(AiOperationId.chat, text: 'which supplements like creatine?'),
        contains(ReferenceFile.supplements),
      );
      expect(
        select(
          AiOperationId.chat,
          text:
              'protein diet supplements creatine beginner weight loss muscle '
              'strength programme faq',
        ).length,
        lessThanOrEqualTo(3),
      );
    });
  });
}
