import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Named Firestore Enterprise database provisioned for MONEVA.
const String monevaFirestoreDatabaseId = 'moneva-db';

/// Safely initializes Firebase when native config files are present.
///
/// Falls back cleanly to local-only mode in tests, CI, or unconfigured builds.
abstract final class FirebaseBootstrap {
  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static Future<bool> tryInitialize() async {
    if (_initialized) return true;
    try {
      await Firebase.initializeApp();
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('MONEVA: Firebase not configured in this build ($e). Using local mode.');
      return false;
    }
  }

  static FirebaseFirestore? get firestore {
    if (!_initialized) return null;
    return FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: monevaFirestoreDatabaseId,
    );
  }

  static FirebaseAuth? get auth {
    if (!_initialized) return null;
    return FirebaseAuth.instance;
  }
}
