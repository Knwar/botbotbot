import '../../../data/db/app_database.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/repositories/inbox_repository.dart';

/// What the user can do with an inbox item. Answers go to the outbox through
/// [InboxRepository.resolve] (optimistic, replayed when online); Retry is a
/// direct call, because it only makes sense online.
class InboxActions {
  InboxActions({required this.inbox, required this.gateway, this.runAsTask});

  final InboxRepository inbox;
  final CompanionGateway gateway;

  /// Starts an unanswerable request as a task (spec §6 "Run as task").
  final Future<void> Function(InboxItem item)? runAsTask;

  Future<void> allowOnce(String id) => inbox.resolve(id, {'choice': 'once'});

  Future<void> alwaysAllow(String id) =>
      inbox.resolve(id, {'choice': 'always'});

  Future<void> deny(String id) => inbox.resolve(id, {'choice': 'deny'});

  Future<void> answer(String id, String text) =>
      inbox.resolve(id, {'answer': text});

  Future<void> choose(String id, String choiceId) =>
      inbox.resolve(id, {'choiceId': choiceId});

  Future<void> dismiss(String id) => inbox.resolve(id, {'dismiss': true});

  /// Re-asks an expired item. The old item is replaced by a new one that
  /// arrives through `/events` and reconcile; here it becomes `superseded`.
  /// Throws the gateway's [RemoteError] when the server cannot be reached.
  Future<void> retry(String id) async {
    await gateway.retryInboxItem(id);
    await inbox.setStatus(id, InboxStatus.superseded);
  }
}
