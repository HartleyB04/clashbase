import 'dart:io';
import 'package:clash_app/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clash_app/models/village_type.dart';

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
      expect(
          Validators.confirmPassword('password123', 'different'), isNotNull);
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
      expect(Validators.url('https://example.com'), null);
      expect(Validators.url('http://example.com/path'), null);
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

  group('Validators.cocLink', () {
    const validLink =
        'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3AAAAAVwAAAAHph30Z';

    test('returns null for valid CoC link', () {
      expect(Validators.cocLink(validLink), null);
    });

    test('returns error for empty link', () {
      expect(Validators.cocLink(''), isNotNull);
      expect(Validators.cocLink(null), isNotNull);
    });

    test('returns error for non-CoC link', () {
      expect(Validators.cocLink('https://google.com'), isNotNull);
    });

    test('returns error for CoC link missing layout ID', () {
      expect(
        Validators.cocLink(
            'https://link.clashofclans.com/en/?action=OpenLayout'),
        isNotNull,
      );
    });
  });

  group('Validators.parseTownHallLevel', () {
    test('parses TH level from valid link', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3A'),
        15,
      );
    });

    test('parses TH17 correctly', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH17%3AWB%3A'),
        17,
      );
    });

    test('returns null for link without TH level', () {
      expect(
        Validators.parseTownHallLevel('https://link.clashofclans.com/en/'),
        null,
      );
    });

    test('returns null for TH level above 18', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH19%3AWB%3A'),
        null,
      );
    });

    test('returns null for TH level of 0', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH0%3AWB%3A'),
        null,
      );
    });
  });

  group('Validators.title', () {
    test('returns null for valid title', () {
      expect(Validators.title('Anti 3-star War Base'), null);
      expect(Validators.title('abc'), null);
    });

    test('returns error for empty title', () {
      expect(Validators.title(''), isNotNull);
      expect(Validators.title(null), isNotNull);
    });

    test('returns error for title under 3 characters', () {
      expect(Validators.title('ab'), isNotNull);
    });

    test('returns error for title over 60 characters', () {
      expect(Validators.title('a' * 61), isNotNull);
    });
  });

  group('Validators.imageFile', () {
    test('returns error for null file', () {
      expect(Validators.imageFile(null), isNotNull);
    });

    test('returns error for file with invalid extension', () {
      // Create a temp file with an invalid extension to test the validator.
      final tempDir = Directory.systemTemp;
      final file = File('${tempDir.path}/test.gif');
      file.createSync();
      expect(Validators.imageFile(file), isNotNull);
      file.deleteSync();
    });

    test('returns null for valid jpg file under size limit', () {
      final tempDir = Directory.systemTemp;
      final file = File('${tempDir.path}/test.jpg');
      // Write minimal content — just testing extension + size logic.
      file.writeAsBytesSync(List.filled(100, 0));
      expect(Validators.imageFile(file), null);
      file.deleteSync();
    });
  });

  group('Validators.parseVillageType', () {
    test('detects builder base from BB in link', () {
      expect(
        Validators.parseVillageType(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH5%3ABB2%3A'),
        VillageType.builder,
      );
    });

    test('detects home village from HV in link', () {
      expect(
        Validators.parseVillageType(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH18%3AHV%3A'),
        VillageType.home,
      );
    });

    test('detects home village from WB in link', () {
      expect(
        Validators.parseVillageType(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH18%3AWB%3A'),
        VillageType.home,
      );
    });

    test('defaults to home village for unrecognised link', () {
      expect(
        Validators.parseVillageType('https://link.clashofclans.com/en/'),
        VillageType.home,
      );
    });
  });

  group('Validators.parseTownHallLevel — builder base', () {
    test('parses TH5 builder base correctly', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH5%3ABB2%3A'),
        5,
      );
    });

    test('returns null for builder base above TH10', () {
      expect(
        Validators.parseTownHallLevel(
            'https://link.clashofclans.com/en/?action=OpenLayout&id=TH11%3ABB2%3A'),
        null,
      );
    });
  });
}