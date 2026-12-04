
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/api_exception.dart';

class AppErrorMessage {
  AppErrorMessage._();

  static String from(Object error) {
    if (error is ApiException) {
      return _fromApiException(error);
    }

    if (error is SocketException) {
      return 'Please check your internet connection and try again.';
    }

    if (error is TimeoutException) {
      return 'The connection is taking too long. Please try again.';
    }

    if (error is AuthException) {
      return _fromAuthMessage(error.message);
    }

    if (error is PostgrestException) {
      return _fromPostgrest(error);
    }

    if (error is StorageException) {
      return 'Unable to access the requested file. Please try again.';
    }

    if (error is DioException) {
      return _fromDio(error);
    }

    // Never expose arbitrary exception text to app users.
    return 'Something went wrong. Please try again.';
  }

  static String _fromApiException(ApiException error) {
    if (error.statusCode == 401) {
      return 'Your session has expired. Please log in again.';
    }

    if (error.statusCode == 403) {
      return 'You do not have permission to perform this action.';
    }

    if (error.statusCode == 404) {
      return 'The requested information could not be found.';
    }

    if (error.statusCode == 409) {
      return 'This action conflicts with existing information.';
    }

    if (error.statusCode == 422) {
      return 'Please check the information you entered.';
    }

    if (error.statusCode == 429) {
      return 'Too many requests. Please try again shortly.';
    }

    if (error.statusCode != null &&
        error.statusCode! >= 500) {
      return 'Our server is temporarily unavailable. Please try again later.';
    }

    return _safeMessage(error.message);
  }

  static String _fromAuthMessage(String message) {
    final value = message.toLowerCase();

    if (value.contains('expired') ||
        value.contains('jwt') ||
        value.contains('refresh token')) {
      return 'Your session has expired. Please log in again.';
    }

    if (value.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }

    if (value.contains('network') ||
        value.contains('connection')) {
      return 'Please check your internet connection and try again.';
    }

    return 'Authentication failed. Please try again.';
  }

  static String _fromPostgrest(PostgrestException error) {
    final code = error.code;
    final message = error.message.toLowerCase();

    if (code == '42501' ||
        message.contains('permission denied')) {
      return 'You do not have permission to perform this action.';
    }

    if (code == '23505') {
      return 'This information already exists.';
    }

    if (code == '23503') {
      return 'This action cannot be completed because related information is missing.';
    }

    if (code == '23502') {
      return 'Please complete all required information.';
    }

    if (code == 'PGRST116') {
      return 'The requested information could not be found.';
    }

    if (message.contains('network') ||
        message.contains('timeout')) {
      return 'Please check your internet connection and try again.';
    }

    return 'Unable to process your request. Please try again.';
  }

  static String _fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'The connection is taking too long. Please try again.';

      case DioExceptionType.connectionError:
        return 'Please check your internet connection and try again.';

      case DioExceptionType.badCertificate:
        return 'Unable to establish a secure connection.';

      case DioExceptionType.cancel:
        return 'The request was cancelled.';

      case DioExceptionType.badResponse:
        return _fromStatusCode(error.response?.statusCode);

      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return 'Please check your internet connection and try again.';
        }

        return 'Something went wrong. Please try again.';
    }
  }

  static String _fromStatusCode(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Please check your submitted information.';
      case 401:
        return 'Your session has expired. Please log in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested information could not be found.';
      case 409:
        return 'This action conflicts with existing information.';
      case 422:
        return 'Please check the information you entered.';
      case 429:
        return 'Too many requests. Please try again shortly.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Our server is temporarily unavailable. Please try again later.';
        }
        return 'Something went wrong. Please try again.';
    }
  }

  static String _safeMessage(String message) {
    final value = message.toLowerCase();

    // Do not expose database, infrastructure or stack-trace messages.
    if (value.contains('exception') ||
        value.contains('postgres') ||
        value.contains('sql') ||
        value.contains('supabase') ||
        value.contains('dio') ||
        value.contains('socket') ||
        value.contains('stack trace') ||
        value.contains('p0001') ||
        value.contains('invalid column') ||
        value.contains('failed host lookup')) {
      return 'Something went wrong. Please try again.';
    }

    return message.trim().isEmpty
        ? 'Something went wrong. Please try again.'
        : message;
  }
}
