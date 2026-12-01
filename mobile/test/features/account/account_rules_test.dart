import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/account/data/account_rules.dart';

void main() {
  test('isValidEmail matches the website pattern', () {
    expect(isValidEmail('alex@example.com'), isTrue);
    expect(isValidEmail('a@b.c'), isTrue);
    expect(isValidEmail('alex@example'), isFalse);
    expect(isValidEmail('alex example@x.com'), isFalse);
    expect(isValidEmail('@example.com'), isFalse);
    expect(isValidEmail(''), isFalse);
  });

  test('accountInitial: name first, else email, upper-cased', () {
    expect(accountInitial('alex chen', 'x@y.z'), 'A');
    expect(accountInitial('  ', 'bob@y.z'), 'B');
    expect(accountInitial('', ''), '');
    expect(accountInitial('\u{1F600} Smile', ''), '\u{1F600}');
  });

  test('accountUserId prefers the member code', () {
    expect(accountUserId('HB1', 'u1'), 'HB1');
    expect(accountUserId('', 'u1'), 'u1');
  });

  test('hasPassword: only an explicit false means no password', () {
    expect(hasPassword(true), isTrue);
    expect(hasPassword(null), isTrue);
    expect(hasPassword(false), isFalse);
  });
}
