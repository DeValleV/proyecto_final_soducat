import 'package:flutter/material.dart';

/// Muestra un [SnackBar] estilizado para errores de autenticación o red.
void showErrorSnackBar(BuildContext context, String message) {
  final ThemeData theme = Theme.of(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: theme.colorScheme.error,
        content: Row(
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              color: theme.colorScheme.onError,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: theme.colorScheme.onError),
              ),
            ),
          ],
        ),
      ),
    );
}
