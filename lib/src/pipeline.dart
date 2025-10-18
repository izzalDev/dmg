import 'dart:async';

/// Progress event type
enum ProgressEventType {
  stepBegin,
  stepEnd;

  @override
  String toString() => name;
}

/// Progress event status
enum ProgressStatus {
  ok,
  error,
  skip;

  @override
  String toString() => name;
}

/// Progress event data
class ProgressEvent {
  final ProgressEventType type;
  final String? title;
  final ProgressStatus? status;
  final int current;
  final int total;

  ProgressEvent(this.type, this.current, this.total, {this.title, this.status});

  @override
  String toString() => 'ProgressEvent($type, $title, $status, $current/$total)';
}

/// Callback for pipeline steps
class StepCallback {
  final void Function(Object?) _complete;
  final void Function() _skip;

  StepCallback(this._complete, this._skip);

  void call([Object? error]) => _complete(error);
  void skip() => _skip();
}

/// Pipeline for managing sequential steps with cleanup
class Pipeline {
  final _steps = <({String title, void Function(StepCallback) fn})>[];
  final _cleanups = <String, ({String title, void Function(void Function(Object?), bool) fn})>{};
  final _cleanupOrder = <String>[];
  
  final _progress = StreamController<ProgressEvent>.broadcast();
  final _completer = Completer<void>();

  var _totalSteps = 0;
  var _currentStep = 0;
  var _hasErrored = false;

  Stream<ProgressEvent> get progressStream => _progress.stream;
  Future<void> get done => _completer.future;

  void _emit(ProgressEventType type, {String? title, ProgressStatus? status}) {
    _progress.add(ProgressEvent(type, _currentStep, _totalSteps, title: title, status: status));
  }

  Future<void> _runStep(
    String title,
    void Function(StepCallback) fn,
    Future<void> Function() next,
  ) async {
    final completer = Completer<void>();

    void complete(Object? error) async {
      if (error != null) {
        _emit(ProgressEventType.stepEnd, status: ProgressStatus.error);
        _hasErrored = true;
        try {
          await _runCleanups();
        } catch (e) {
          print('Cleanup error: $e');
        }
        completer.completeError(error);
      } else {
        _emit(ProgressEventType.stepEnd, status: ProgressStatus.ok);
        try {
          await next();
          completer.complete();
        } catch (e) {
          completer.completeError(e);
        }
      }
    }

    void skip() async {
      _emit(ProgressEventType.stepEnd, status: ProgressStatus.skip);
      try {
        await next();
        completer.complete();
      } catch (e) {
        completer.completeError(e);
      }
    }

    _currentStep++;
    _emit(ProgressEventType.stepBegin, title: title);
    fn(StepCallback(complete, skip));

    return completer.future;
  }

  void addStep(String title, void Function(StepCallback) fn) {
    _totalSteps++;
    _steps.add((title: title, fn: fn));
  }

  void addCleanupStep(String id, String title, void Function(void Function(Object?), bool) fn) {
    _cleanupOrder.add(id);
    _cleanups[id] = (title: title, fn: fn);
  }

  void expectAdditional(int n) => _totalSteps += n;

  Future<void> runCleanup(String id) {
    final cleanup = _cleanups.remove(id);
    if (cleanup == null) throw Exception('No cleanup step: $id');
    
    _cleanupOrder.remove(id);
    
    final completer = Completer<void>();
    cleanup.fn((error) => error != null ? completer.completeError(error) : completer.complete(), _hasErrored);
    return completer.future;
  }

  Future<void> _runCleanups() async {
    if (_cleanupOrder.isEmpty) return;
    
    final id = _cleanupOrder.last;
    final cleanup = _cleanups[id]!;
    
    await _runStep(cleanup.title, (next) {
      runCleanup(id).then((_) => next(), onError: next);
    }, _runCleanups);
  }

  Future<void> _run() async {
    if (_steps.isEmpty) return _runCleanups();
    
    final step = _steps.removeAt(0);
    await _runStep(step.title, step.fn, _run);
  }

  Pipeline run() {
    Future.microtask(() async {
      try {
        await _run();
        _completer.complete();
      } catch (e) {
        _progress.addError(e);
        _completer.completeError(e);
      } finally {
        await _progress.close();
      }
    });
    return this;
  }

  void dispose() {
    if (!_progress.isClosed) _progress.close();
  }
}
