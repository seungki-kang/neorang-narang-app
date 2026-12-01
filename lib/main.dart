import 'dart:convert';

import 'main_common_auth.dart' as common_auth;
import 'common_auth/neorang_narang_dev_login.dart';
import 'mobile/mobile_page.dart';
import 'mobile/mobile_sync.dart' show randomSecret;
import 'mobile/record_backup_session.dart';
import 'common_auth/neorang_cloud_backup_session.dart';
import 'package:flutter/services.dart';

import 'dart:async';

import 'package:crypto/crypto.dart' as crypto;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path_util;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'models/participation_mode.dart';
import 'models/chapter_progress.dart';
import 'models/question_item.dart';
import 'utils/name_utils.dart';
import 'utils/text_utils.dart';

export 'models/participation_mode.dart';
export 'models/chapter_progress.dart';
export 'models/question_item.dart';
export 'utils/name_utils.dart';
export 'utils/text_utils.dart';

part 'app.dart';
part 'models/question_draft.dart';
part 'models/completion_record.dart';
part 'models/completion_recovery.dart';
part 'repositories/completion_editing_store.dart';
part 'repositories/legacy_recovery_repository.dart';
part 'services/completion_actions.dart';
part 'services/completion_recovery_context.dart';
part 'pages/completion_detail_page.dart';
part 'pages/unsaved_records_page.dart';
part 'pages/deleted_records_page.dart';
part 'repositories/question_draft_repository.dart';
part 'repositories/completion_repository.dart';
part 'repositories/storage_contracts.dart';
part 'repositories/repositories.dart';
part 'repositories/participant_preferences.dart';
part 'repositories/grace_draft_repository.dart';
part 'data/storage_schema.dart';
part 'database/app_database.dart';
part 'repositories/sqlite_question_draft_repository.dart';
part 'repositories/sqlite_completion_repository.dart';
part 'services/storage_initializer.dart';
part 'services/app_logger.dart';
part 'services/storage_failure.dart';
part 'data/question_data.dart';
part 'pages/home_page.dart';
part 'pages/record_backup_page.dart';
part 'pages/completion_history_page.dart';
part 'pages/usage_guide_page.dart';
part 'pages/participant_setup_page.dart';
part 'pages/course_selection_page.dart';
part 'pages/preparation_page.dart';
part 'pages/grace_reflection_page.dart';
part 'pages/pending_grace_page.dart';
part 'pages/completion_signature_page.dart';
part 'pages/question_page.dart';
part 'widgets/continue_question_card.dart';
part 'widgets/progress_card.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeStorage();
    runApp(const MyApp());
  } catch (_) {
    AppLogger.error(AppLogEvent.storageReadFailed);
    runApp(const MaterialApp(home: StorageStartupPage()));
  }
}
