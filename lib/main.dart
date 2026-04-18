import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/local/hive_service.dart';
import 'data/remote/api_service.dart';
import 'domain/repository.dart';
import 'presentation/bloc/note_bloc.dart';
import 'presentation/screens/home_screen.dart';
import 'services/sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hiveService = HiveService();
  await hiveService.init();
  runApp(MyApp(hiveService: hiveService));
}

class MyApp extends StatelessWidget {
  final HiveService hiveService;

  const MyApp({super.key, required this.hiveService});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();
    final repository = NoteRepositoryImpl(hiveService, apiService);
    final syncService = SyncService(repository, hiveService, apiService);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => NoteBloc(repository, syncService),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Offline-First Demo',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: const HomeScreen(),
      ),
    );
  }
}