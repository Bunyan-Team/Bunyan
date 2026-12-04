import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'data/repositories/service_requests_repository.dart';
import 'ui/features/auth/view_models/auth_session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  if (!kIsWeb) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  String? sessionStoragePath;
  String? requestsStoragePath;
  if (!kIsWeb) {
    final baseDir = '${Directory.systemTemp.path}/bunyan_mvp_state';
    sessionStoragePath = '$baseDir/session.json';
    requestsStoragePath = '$baseDir/requests.json';
  }

  runApp(
    BunyanApp(
      sessionController: AuthSessionController(
        storageFilePath: sessionStoragePath,
      ),
      requestsRepository: ServiceRequestsRepository(
        storageFilePath: requestsStoragePath,
      ),
    ),
  );
}
