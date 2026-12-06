import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core_platform_interface/test.dart';

void setupMockFirebase() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
}
