import 'package:flutter/material.dart';

import 'app.dart';
import 'data/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bootstrap = await AppBootstrap.init();
  runApp(KharchifyApp(bootstrap: bootstrap));
}
