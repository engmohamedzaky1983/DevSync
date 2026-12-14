import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/search_cubit.dart';
import 'cubits/similar_projects_cubit.dart';
import 'firebase_options.dart';
import 'screens/intro_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("dotenv load error: $e");
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize Notification Service
    await NotificationService().initialize();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      await NotificationService().saveDeviceToken(currentUser.uid);
    }
  } catch (e) {
    debugPrint("Firebase/Notification initialization error: $e");
  }

  runApp(const DevSyncApp());
}

class DevSyncApp extends StatelessWidget {
  const DevSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()),
        BlocProvider(create: (_) => SearchCubit()),
        BlocProvider(create: (_) => SimilarProjectsCubit()),
      ],
      child: MaterialApp(
        title: 'DevSync',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: const Color(0xFFF1F5F9),
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0066FF)),
        ),
        home: const IntroScreen(),
      ),
    );
  }
}
