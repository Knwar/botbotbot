import 'dart:io';

import 'package:botbotbot/core/auth/pairing_link.dart';
import 'package:botbotbot/core/version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PairingLink', () {
    test('reads the QR link', () {
      final l = PairingLink.fromQr(
        'botbotbot://pair?u=https%3A%2F%2Fbots.example.com%2F&c=ABCD-EFGH',
      );
      expect(l?.baseUrl, 'https://bots.example.com');
      expect(l?.code, 'ABCDEFGH');
    });

    test('rejects a QR that is not a pairing link', () {
      expect(PairingLink.fromQr('https://example.com'), isNull);
      expect(PairingLink.fromQr('botbotbot://pair?u=https://x.io'), isNull);
      expect(PairingLink.fromQr('botbotbot://pair?c=ABC'), isNull);
      expect(PairingLink.fromQr('botbotbot://pair?u=ftp://x&c=ABC'), isNull);
    });

    test('reads a pasted URL and code', () {
      final l = PairingLink.fromFields(' bots.example.com:8080/ ', 'ab cd-ef');
      expect(l?.baseUrl, 'https://bots.example.com:8080');
      expect(l?.code, 'abcdef');
      expect(
        PairingLink.fromFields('http://10.0.0.2:3000', 'X')?.baseUrl,
        'http://10.0.0.2:3000',
      );
    });

    test('accepts the whole link pasted into the address field', () {
      final l = PairingLink.fromFields(
        'botbotbot://pair?u=https://x.io&c=CODE',
        '',
      );
      expect(l?.baseUrl, 'https://x.io');
      expect(l?.code, 'CODE');
    });

    test('needs both parts', () {
      expect(PairingLink.fromFields('', 'CODE'), isNull);
      expect(PairingLink.fromFields('https://x.io', ' '), isNull);
    });
  });

  group('version gate', () {
    test('compares x.y.z', () {
      expect(compareVersions('0.0.1', '0.0.1'), 0);
      expect(compareVersions('0.1.0', '0.0.9'), greaterThan(0));
      expect(compareVersions('1.2', '1.2.1'), lessThan(0));
      expect(compareVersions('1.0.0+3', '1.0.0'), 0);
    });

    test('update needed when minAppVersion is above the app', () {
      expect(isServerCompatible(apiVersion: 1, minAppVersion: '0.0.1'), isTrue);
      expect(
        isServerCompatible(apiVersion: 1, minAppVersion: '0.1.0'),
        isFalse,
      );
    });

    test('update needed when apiVersion is not 1', () {
      expect(
        isServerCompatible(apiVersion: 2, minAppVersion: '0.0.1'),
        isFalse,
      );
    });

    test('appVersion matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final v = RegExp(
        r'^version: (\d+\.\d+\.\d+)',
        multiLine: true,
      ).firstMatch(pubspec)!.group(1);
      expect(appVersion, v);
    });
  });
}
