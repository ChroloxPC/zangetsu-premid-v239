import 'package:flutter_test/flutter_test.dart';
import 'package:watch_app/core/discord/discord_presence.dart';
import 'package:watch_app/core/discord/premid_profile.dart';
import 'package:watch_app/core/update/update_service.dart';

void main() {
  group('PreMiDProfile', () {
    test('uses official Crunchyroll (roxy-plus) and Netflix Discord app IDs', () {
      expect(PreMiDProfile.crunchyroll.clientId, '981509069309354054');
      expect(PreMiDProfile.netflix.clientId, '926541425682829352');
      expect(PreMiDProfile.fromId('crunchyroll'), PreMiDProfile.crunchyroll);
      expect(PreMiDProfile.fromId('netflix'), PreMiDProfile.netflix);
      expect(PreMiDProfile.fromId(null), PreMiDProfile.netflix);
    });

    test('selects Netflix fallback logo variants', () {
      expect(
        PreMiDProfile.netflix.logoUrl(netflixLogoType: 0),
        PreMiDProfile.netflix.appIconUrl,
      );
      expect(
        PreMiDProfile.netflix.logoUrl(netflixLogoType: 1),
        PreMiDProfile.netflix.animatedLogoUrl,
      );
      expect(
        PreMiDProfile.netflix.logoUrl(netflixLogoType: 2),
        PreMiDProfile.netflix.stillLogoUrl,
      );
      expect(
        PreMiDProfile.netflix.logoUrl(netflixLogoType: 3),
        PreMiDProfile.netflix.nobackLogoUrl,
      );
    });
  });

  group('buildPreMiDActivity', () {
    final fixedNow = DateTime.utc(2026, 12, 31, 12, 0, 0);
    const watching = PreMiDWatchingSnapshot(
      title: 'Bleach: TYBW',
      episodeLabel: 'Episode 1 • The Blood Warfare',
      posterUrl: 'https://example.com/poster.jpg',
      position: Duration(minutes: 5),
      duration: Duration(minutes: 24),
      playing: true,
    );

    test('spoofs official Crunchyroll header without small image', () {
      final activity = buildPreMiDActivity(
        profile: PreMiDProfile.crunchyroll,
        snapshot: watching,
        options: const PreMiDOptions(),
        resolvedLargeImage: 'mp:external/cr',
        now: fixedNow,
      )!;

      expect(activity.applicationId, '981509069309354054');
      expect(activity.type, 3);
      expect(activity.statusDisplayType, 0);
      expect(activity.name, 'Crunchyroll');
      expect(activity.details, 'Bleach: TYBW');
      expect(activity.state, 'Episode 1 • The Blood Warfare');
      expect(activity.largeImage, 'mp:external/cr');
      expect(activity.smallImage, isNull);
      expect(activity.smallText, isNull);
      expect(activity.buttons, isEmpty);
      expect(activity.startMs, isNotNull);
      expect(activity.endMs, isNotNull);

      final payload = discordPresenceUpdate(activity, 'fallback-id');
      final sent = (payload['activities'] as List).single as Map;
      expect(sent['application_id'], '981509069309354054');
      expect(sent['status_display_type'], 0);
      expect((sent['assets'] as Map).containsKey('small_image'), isFalse);
      expect((sent['assets'] as Map).containsKey('small_text'), isFalse);
    });

    test('spoofs official Netflix header identically without small image', () {
      final activity = buildPreMiDActivity(
        profile: PreMiDProfile.netflix,
        snapshot: watching,
        options: const PreMiDOptions(),
        resolvedLargeImage: 'mp:external/nf',
        now: fixedNow,
      )!;

      expect(activity.applicationId, '926541425682829352');
      expect(activity.type, 3);
      expect(activity.statusDisplayType, 0);
      expect(activity.name, 'Netflix');
      expect(activity.details, 'Bleach: TYBW');
      expect(activity.state, 'Episode 1 • The Blood Warfare');
      expect(activity.smallImage, isNull);
      expect(activity.smallText, isNull);
      expect(activity.buttons, isEmpty);
    });

    test('omits timestamps when paused and hides activity when showWhenPaused is false', () {
      const paused = PreMiDWatchingSnapshot(
        title: 'Bleach: TYBW',
        episodeLabel: 'Episode 1',
        position: Duration(minutes: 5),
        duration: Duration(minutes: 24),
        playing: false,
      );

      final shown = buildPreMiDActivity(
        profile: PreMiDProfile.netflix,
        snapshot: paused,
        options: const PreMiDOptions(showWhenPaused: true),
        now: fixedNow,
      )!;
      expect(shown.startMs, isNull);
      expect(shown.endMs, isNull);
      expect(shown.smallImage, isNull);

      final hidden = buildPreMiDActivity(
        profile: PreMiDProfile.netflix,
        snapshot: paused,
        options: const PreMiDOptions(showWhenPaused: false),
        now: fixedNow,
      );
      expect(hidden, isNull);
    });

    test('respects privacy mode and hides browsing when disabled', () {
      final priv = buildPreMiDActivity(
        profile: PreMiDProfile.crunchyroll,
        snapshot: watching,
        options: const PreMiDOptions(privacyMode: true),
        resolvedLargeImage: 'mp:external/logo',
        now: fixedNow,
      )!;
      expect(priv.name, 'Crunchyroll');
      expect(priv.statusDisplayType, 0);
      expect(priv.details, 'Watching anime');
      expect(priv.state, isNull);
      expect(priv.smallImage, isNull);
      expect(priv.startMs, isNull);

      final browsing = PreMiDBrowsingSnapshot(
        title: 'Frieren',
        startedAtMs: fixedNow.millisecondsSinceEpoch,
      );
      expect(
        buildPreMiDActivity(
          profile: PreMiDProfile.netflix,
          snapshot: browsing,
          options: const PreMiDOptions(showBrowsing: false),
        ),
        isNull,
      );
    });
  });

  group('UpdateService freeze', () {
    test('freezes app updates and returns null without hitting network', () async {
      expect(UpdateService.appUpdatesFrozen, isTrue);
      expect(UpdateService.isSupported, isFalse);
      final service = UpdateService();
      expect(await service.checkForUpdate(), isNull);
      expect(await service.checkForUpdate(respectSkip: true), isNull);
      // Semver comparison stays active for source/extension updates.
      expect(UpdateService.compareVersions('2.0.0', '1.9.9'), greaterThan(0));
    });
  });
}
