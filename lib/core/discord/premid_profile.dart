import 'discord_presence.dart';

/// Official brand spoofing profiles modeled after `roxy-plus-main`:
/// - Crunchyroll uses Discord's official Crunchyroll Integration app ID
///   (`981509069309354054`), so Discord renders the Crunchyroll header logo and
///   brand styling directly.
/// - Netflix uses `926541425682829352` (verified on Discord's API with the
///   Netflix name, icon, and cover image) with the exact same payload shape.
enum PreMiDProfile {
  netflix(
    id: 'netflix',
    appName: 'Netflix',
    clientId: '926541425682829352',
    brandColorValue: 0xFFDB0000,
    appIconUrl:
        'https://cdn.discordapp.com/app-icons/926541425682829352/5f0df1d2e4b78a1c8fa5eba23fda5992.png?size=512',
    stillLogoUrl: 'https://cdn.rcd.gg/PreMiD/websites/N/Netflix/assets/1.png',
    nobackLogoUrl: 'https://cdn.rcd.gg/PreMiD/websites/N/Netflix/assets/2.png',
    animatedLogoUrl:
        'https://cdn.rcd.gg/PreMiD/websites/N/Netflix/assets/0.gif',
    browsingFallback: 'Browsing Netflix',
    privacyWatchingText: 'Watching a series',
  ),
  crunchyroll(
    id: 'crunchyroll',
    appName: 'Crunchyroll',
    clientId: '981509069309354054',
    brandColorValue: 0xFFF47521,
    appIconUrl:
        'https://cdn.discordapp.com/app-icons/981509069309354054/dd1e7c707eb05e410ee8462c6beccf14.png?size=512',
    stillLogoUrl:
        'https://cdn.discordapp.com/app-icons/981509069309354054/dd1e7c707eb05e410ee8462c6beccf14.png?size=512',
    nobackLogoUrl:
        'https://cdn.discordapp.com/app-icons/981509069309354054/dd1e7c707eb05e410ee8462c6beccf14.png?size=512',
    animatedLogoUrl:
        'https://cdn.discordapp.com/app-icons/981509069309354054/dd1e7c707eb05e410ee8462c6beccf14.png?size=512',
    browsingFallback: 'Browsing Crunchyroll',
    privacyWatchingText: 'Watching anime',
  );

  const PreMiDProfile({
    required this.id,
    required this.appName,
    required this.clientId,
    required this.brandColorValue,
    required this.appIconUrl,
    required this.stillLogoUrl,
    required this.nobackLogoUrl,
    required this.animatedLogoUrl,
    required this.browsingFallback,
    required this.privacyWatchingText,
  });

  final String id;
  final String appName;
  final String clientId;
  final int brandColorValue;
  final String appIconUrl;
  final String stillLogoUrl;
  final String nobackLogoUrl;
  final String animatedLogoUrl;
  final String browsingFallback;
  final String privacyWatchingText;

  static PreMiDProfile fromId(String? raw) =>
      raw == crunchyroll.id ? crunchyroll : netflix;

  /// Selects the brand logo URL used when cover art is disabled or unavailable.
  /// [netflixLogoType]: 0 = Official Discord icon, 1 = Animated, 2 = Still,
  /// 3 = Still, no background.
  String logoUrl({int netflixLogoType = 0}) {
    if (this == crunchyroll) return appIconUrl;
    return switch (netflixLogoType) {
      1 => animatedLogoUrl,
      2 => stillLogoUrl,
      3 => nobackLogoUrl,
      _ => appIconUrl,
    };
  }
}

/// Playback or browsing snapshot collected from Zangetsu's built-in activity
/// hooks and forwarded solely via the selected official spoof app ID.
sealed class PreMiDSnapshot {
  const PreMiDSnapshot();
}

class PreMiDWatchingSnapshot extends PreMiDSnapshot {
  const PreMiDWatchingSnapshot({
    required this.title,
    this.episodeLabel,
    this.posterUrl,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.playing = true,
  });

  final String title;
  final String? episodeLabel;
  final String? posterUrl;
  final Duration position;
  final Duration duration;
  final bool playing;
}

class PreMiDBrowsingSnapshot extends PreMiDSnapshot {
  const PreMiDBrowsingSnapshot({
    this.title,
    this.posterUrl,
    required this.startedAtMs,
  });

  final String? title;
  final String? posterUrl;
  final int startedAtMs;
}

/// User-facing spoofing presentation options (small image is always omitted).
class PreMiDOptions {
  const PreMiDOptions({
    this.privacyMode = false,
    this.showCover = true,
    this.showBrowsing = true,
    this.showWhenPaused = true,
    this.showTimestamps = true,
    this.netflixLogoType = 0,
  });

  final bool privacyMode;
  final bool showCover;
  final bool showBrowsing;
  final bool showWhenPaused;
  final bool showTimestamps;
  final int netflixLogoType;
}

/// Truncates a Discord presence text field to Discord's 128-char cap.
String? _clip128(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.length <= 128) return trimmed;
  return '${trimmed.substring(0, 127)}…';
}

/// Builds a [DiscordActivity] matching `roxy-plus-main`'s official app spoof:
/// - `application_id` is always the official brand ID (`981509069309354054` for
///   Crunchyroll, `926541425682829352` for Netflix).
/// - `name` is always the official brand name (`Crunchyroll` / `Netflix`) with
///   `status_display_type: 0` (Name), so Discord displays the official header
///   logo and brand identity instead of relegating the brand to small text.
/// - `smallImage` and `smallText` are always omitted.
DiscordActivity? buildPreMiDActivity({
  required PreMiDProfile profile,
  required PreMiDSnapshot snapshot,
  required PreMiDOptions options,
  String? resolvedLargeImage,
  DateTime? now,
}) {
  if (snapshot is PreMiDWatchingSnapshot) {
    if (!snapshot.playing && !options.showWhenPaused) return null;

    if (options.privacyMode) {
      return DiscordActivity(
        applicationId: profile.clientId,
        name: profile.appName,
        type: 3, // Watching
        statusDisplayType: 0, // Display official brand name as header
        details: profile.privacyWatchingText,
        largeImage: resolvedLargeImage,
        largeText: profile.appName,
      );
    }

    final ts = options.showTimestamps
        ? discordPlaybackTimestamps(
            position: snapshot.position,
            duration: snapshot.duration,
            playing: snapshot.playing,
            now: now,
          )
        : (startMs: null, endMs: null);

    final title = _clip128(snapshot.title) ?? profile.appName;
    final episode = _clip128(snapshot.episodeLabel);
    final largeText = _clip128(
      episode != null ? '$title • $episode' : title,
    );

    return DiscordActivity(
      applicationId: profile.clientId,
      name: profile.appName,
      type: 3, // Watching
      statusDisplayType: 0, // Display official brand name as header
      details: title,
      state: episode ?? (snapshot.playing ? null : 'Paused'),
      largeImage: resolvedLargeImage,
      largeText: largeText,
      startMs: ts.startMs,
      endMs: ts.endMs,
    );
  }

  final browsing = snapshot as PreMiDBrowsingSnapshot;
  if (!options.showBrowsing) return null;

  if (options.privacyMode) {
    return DiscordActivity(
      applicationId: profile.clientId,
      name: profile.appName,
      type: 3,
      statusDisplayType: 0,
      details: 'Browsing',
      largeImage: resolvedLargeImage,
      largeText: profile.appName,
      startMs: options.showTimestamps ? browsing.startedAtMs : null,
    );
  }

  final title = _clip128(browsing.title);
  return DiscordActivity(
    applicationId: profile.clientId,
    name: profile.appName,
    type: 3,
    statusDisplayType: 0,
    details: title != null ? 'Viewing $title' : profile.browsingFallback,
    largeImage: resolvedLargeImage,
    largeText: title ?? profile.appName,
    startMs: options.showTimestamps ? browsing.startedAtMs : null,
  );
}

/// Picks the URL to resolve for `largeImage` for a snapshot + profile.
String preMiDLargeImageUrl({
  required PreMiDProfile profile,
  required PreMiDSnapshot snapshot,
  required PreMiDOptions options,
}) {
  final fallback = profile.logoUrl(netflixLogoType: options.netflixLogoType);
  if (options.privacyMode || !options.showCover) return fallback;
  final poster = switch (snapshot) {
    PreMiDWatchingSnapshot(:final posterUrl) => posterUrl,
    PreMiDBrowsingSnapshot(:final posterUrl) => posterUrl,
  };
  if (poster == null || poster.trim().isEmpty) return fallback;
  return poster.trim();
}
