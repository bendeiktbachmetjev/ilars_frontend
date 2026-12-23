import 'package:flutter/material.dart';

extension ShowMessage on ScaffoldMessengerState {
  /// Shows [text] at the bottom of the screen, in place of the message that is
  /// there. In a queue five taps on Submit would keep it up for half a minute.
  void showMessage(String text, {Color? color}) {
    clearSnackBars();
    showSnackBar(SnackBar(content: Text(text), backgroundColor: color));
  }
}
