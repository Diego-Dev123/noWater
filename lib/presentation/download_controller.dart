import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/download_video.dart';
import '../domain/failures.dart';
import '../domain/ports.dart';
import '../domain/video.dart';
import 'providers.dart';

sealed class DownloadState {
  const DownloadState();
}

class Idle extends DownloadState {
  const Idle();
}

class Working extends DownloadState {
  const Working(this.stage, {this.received = 0, this.total});

  final DownloadStage stage;
  final int received;
  final int? total;

  double? get fraction =>
      total == null || total == 0 ? null : (received / total!).clamp(0, 1);
}

class Done extends DownloadState {
  const Done(this.video);

  final DownloadedVideo video;
}

class Failed extends DownloadState {
  const Failed(this.failure);

  final DownloadFailure failure;
}

/// Formato elegido en la pantalla (Video HD / Audio MP3).
final formatProvider =
    NotifierProvider<FormatNotifier, MediaFormat>(FormatNotifier.new);

class FormatNotifier extends Notifier<MediaFormat> {
  @override
  MediaFormat build() => MediaFormat.video;

  void select(MediaFormat f) => state = f;
}

/// Ajuste: descargar en HD (más peso) o calidad estándar (más rápido).
final hdProvider = NotifierProvider<HdNotifier, bool>(HdNotifier.new);

class HdNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool value) => state = value;
}

final downloadControllerProvider =
    NotifierProvider<DownloadController, DownloadState>(DownloadController.new);

class DownloadController extends Notifier<DownloadState> {
  Cancellation? _current;
  String _lastInput = '';
  int _lastPermille = -1;

  @override
  DownloadState build() => const Idle();

  bool get isWorking => _current != null;

  Future<void> start(String input) async {
    if (_current != null) return;
    final cancellation = Cancellation();
    _current = cancellation;
    _lastInput = input;
    _lastPermille = -1;
    state = const Working(DownloadStage.resolving);

    bool active() => identical(_current, cancellation);

    try {
      final video = await ref.read(downloadVideoProvider).call(
        input,
        format: ref.read(formatProvider),
        hd: ref.read(hdProvider),
        cancellation: cancellation,
        onStage: (stage) {
          if (active()) state = Working(stage);
        },
        onProgress: (received, total) {
          if (!active()) return;
          // Limita los rebuilds a un cambio por cada 0,1 %.
          final permille = total == null ? -1 : received * 1000 ~/ total;
          if (total != null && permille == _lastPermille) return;
          _lastPermille = permille;
          state = Working(
            DownloadStage.downloading,
            received: received,
            total: total,
          );
        },
      );
      if (active()) state = Done(video);
    } on DownloadFailure catch (f) {
      if (active()) state = Failed(f);
    } catch (_) {
      if (active()) {
        state = const Failed(
          DownloadFailure(FailureKind.provider, 'Ocurrió un error inesperado.'),
        );
      }
    } finally {
      if (active()) _current = null;
    }
  }

  void cancel() {
    final c = _current;
    if (c == null) return;
    c.cancel();
    _current = null;
    state = const Failed(
      DownloadFailure(FailureKind.cancelled, 'Descarga cancelada.'),
    );
  }

  Future<void> retry() => start(_lastInput);

  /// Vuelve a la pantalla inicial para una nueva descarga.
  void reset() {
    if (_current != null) return;
    state = const Idle();
  }
}
