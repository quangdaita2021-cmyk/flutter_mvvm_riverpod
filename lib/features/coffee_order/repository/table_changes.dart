import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

extension TableChangesExtension on SupabaseClient {
  /// Fires when a row of [table] that the person may see changes, and when the
  /// connection is back after changes may have been missed.
  Stream<void> tableChanges(String table) {
    RealtimeChannel? channel;
    late final StreamController<void> controller;
    controller = StreamController<void>(
      onListen: () {
        channel = this.channel('changes:$table:${identityHashCode(controller)}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (_) => controller.add(null),
          )
          ..subscribe((status, _) {
            if (status == RealtimeSubscribeStatus.subscribed &&
                !controller.isClosed) {
              controller.add(null);
            }
          });
      },
      onCancel: () async {
        await removeChannel(channel!);
      },
    );
    return controller.stream;
  }
}
