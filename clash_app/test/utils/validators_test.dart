import 'package:clash_app/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('returns null for valid email', () {
      expect(Validators.email('test@example.com'), null);
      expect(Validators.email('user.name+tag@domain.co.uk'), null);
    });

    test('returns error for empty email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('returns error for invalid email format', () {
      expect(Validators.email('notanemail'), isNotNull);
      expect(Validators.email('missing@'), isNotNull);
      expect(Validators.email('@nodomain.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('returns null for valid password', () {
      expect(Validators.password('password123'), null);
      expect(Validators.password('123456'), null);
    });

    test('returns error for empty password', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password(null), isNotNull);
    });

    test('returns error for password under 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('abc'), isNotNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('returns null when passwords match', () {
      expect(Validators.confirmPassword('password123', 'password123'), null);
    });

    test('returns error when passwords do not match', () {
      expect(Validators.confirmPassword('password123', 'different'), isNotNull);
    });

    test('returns error when confirm is empty', () {
      expect(Validators.confirmPassword('', 'password123'), isNotNull);
      expect(Validators.confirmPassword(null, 'password123'), isNotNull);
    });
  });

  group('Validators.username', () {
    test('returns null for valid usernames', () {
      expect(Validators.username('clashking'), null);
      expect(Validators.username('abc'), null);
      expect(Validators.username('clash_king_99'), null);
      expect(Validators.username('ABC123'), null);
    });

    test('returns error for empty username', () {
      expect(Validators.username(''), isNotNull);
      expect(Validators.username(null), isNotNull);
    });

    test('returns error for username with spaces', () {
      expect(Validators.username('clash king'), isNotNull);
      expect(Validators.username('john doe'), isNotNull);
    });

    test('returns error for username under 3 characters', () {
      expect(Validators.username('ab'), isNotNull);
      expect(Validators.username('a'), isNotNull);
    });

    test('returns error for username over 20 characters', () {
      expect(Validators.username('a' * 21), isNotNull);
    });

    test('returns error for username with special characters', () {
      expect(Validators.username('clash-king'), isNotNull);
      expect(Validators.username('clash@king'), isNotNull);
      expect(Validators.username('clash.king'), isNotNull);
    });
  });

  group('Validators.url', () {
    test('returns null for valid URLs', () {
      expect(Validators.url('https://link.clashofclans.com/en?action=CopyArmy'), null);
      expect(Validators.url('http://example.com'), null);
    });

    test('returns error for empty URL', () {
      expect(Validators.url(''), isNotNull);
      expect(Validators.url(null), isNotNull);
    });

    test('returns error for URL without http scheme', () {
      expect(Validators.url('www.example.com'), isNotNull);
      expect(Validators.url('notaurl'), isNotNull);
    });
  });
}