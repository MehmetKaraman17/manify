import 'package:flutter/material.dart';

void main() {
  runApp(const MuzikUygulamasi());
}

class MuzikUygulamasi extends StatelessWidget {
  const MuzikUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Manify',
      home: Scaffold(
        body: Center(child: Text('Manify')),
      ),
    );
  }
}