import 'package:material_ui/material_ui.dart';

class Uygulama extends StatelessWidget {
  const Uygulama({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'MEDİHAL-E',
      debugShowCheckedModeBanner: false,
      locale: Locale('tr', 'TR'),
      supportedLocales: [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: Center(child: Text('MEDİHAL-E'))),
    );
  }
}
