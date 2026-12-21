import 'package:flutter/material.dart';

/// Local snackbar helper so AI/messaging screens don't depend on
/// pet_actions (and its transitive screen imports).
void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
