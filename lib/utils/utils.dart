import 'package:flutter/material.dart';

// Helper function for showing snackbars
void showSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
    ),
  );
}

// Basic padding for forms
// Adjusted for better use within a centered Card
const EdgeInsets kFormPadding = EdgeInsets.all(24.0);
const SizedBox kVerticalSpace = SizedBox(height: 16.0);
const SizedBox kSmallVerticalSpace = SizedBox(height: 8.0);

// --- New Styling Constants for Login ---
const Color kSoftBackgroundColor = Color(
  0xFFF7F7F7,
); // Very light gray/off-white
const Color kCardColor = Colors.white;
const double kMaxFormWidth = 400.0;
