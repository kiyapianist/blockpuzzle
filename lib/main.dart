import 'package:flutter/material.dart';
import 'menu_screen.dart';
import 'sound_manager.dart'; 

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Initialize sound manager
    SoundManager().init();
    
    return MaterialApp(
      title: 'Block Puzzle',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Poppins',
      ),
      home: MenuScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}