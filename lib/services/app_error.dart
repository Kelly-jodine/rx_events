import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

String userFacingError(Object error) {
  if (error is AuthException) {
    if (error.message.toLowerCase().contains('email not confirmed')) {
      return 'Confirm your email address before signing in.';
    }
    return switch (error.statusCode) {
      '400' => 'Please check your email and password and try again.',
      '401' => 'Your session has expired. Please sign in again.',
      _ => error.message,
    };
  }
  if (error is PostgrestException) {
    return switch (error.code) {
      '42501' => 'You do not have permission to perform this action.',
      '23505' => 'This record already exists.',
      '23503' => 'A related record could not be found.',
      '23514' || '22023' => 'Some information is invalid. Please review it.',
      _ => 'The server could not complete this request. Please try again.',
    };
  }
  if (error is SocketException) {
    return 'No network connection. Check your connection and try again.';
  }
  return 'Something went wrong. Please try again.';
}
