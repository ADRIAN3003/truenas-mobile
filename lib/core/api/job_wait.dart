import '../models/job.dart';
import 'api_exception.dart';
import 'json_rpc_client.dart';

/// Waits until job [id] finishes and returns its result. Throws an
/// [ApiException] with the job's error when it fails or is aborted.
/// [onUpdate] sees the job on every look, and up to [retries] failed looks in
/// a row are forgiven (a phone drops its socket during a long job).
Future<Object?> waitForJob(
  JsonRpcClient client,
  int id, {
  Duration poll = const Duration(milliseconds: 500),
  Duration timeout = const Duration(minutes: 2),
  void Function(TrueNasJob job)? onUpdate,
  int retries = 0,
}) async {
  final deadline = DateTime.now().add(timeout);
  var failures = 0;
  while (true) {
    var result = const <dynamic>[];
    try {
      result = await client.call('core.get_jobs', [
        [
          ['id', '=', id],
        ],
      ]) as List<dynamic>;
      failures = 0;
    } catch (_) {
      if (++failures > retries) rethrow;
    }
    if (result.isNotEmpty) {
      final raw = result.first as Map<String, dynamic>;
      final job = TrueNasJob.fromJson(raw);
      onUpdate?.call(job);
      switch (job.state) {
        case JobState.success:
          return raw['result'];
        case JobState.failed || JobState.aborted:
          throw ApiException(job.error ?? job.state.name);
        case JobState.waiting || JobState.running:
          break;
      }
    }
    if (DateTime.now().isAfter(deadline)) {
      throw ApiException('Job $id did not finish in time');
    }
    await Future<void>.delayed(poll);
  }
}
