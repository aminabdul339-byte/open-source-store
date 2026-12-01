import 'package:flutter_test/flutter_test.dart';
import 'package:jiyun_app_client/features/me/data/me_entries.dart';
import 'package:jiyun_app_client/features/me/data/me_summary.dart';
import 'package:jiyun_app_client/features/me/widgets/me_header.dart';

void main() {
  const counts = MeCounts(
    warehouseParcels: 6,
    unpaidShipments: 1,
    awaitingPaymentOrders: 2,
  );

  group('badge mapping (the website\'s sidebar and tabs)', () {
    test('purchase orders: only Pending Payment has a badge', () {
      expect(PurchaseEntry.pendingPayment.hasBadge, isTrue);
      expect(PurchaseEntry.pendingPayment.count(counts), 2);
      for (final entry in [
        PurchaseEntry.awaitingReceipt,
        PurchaseEntry.stored,
        PurchaseEntry.returns,
      ]) {
        expect(entry.hasBadge, isFalse, reason: entry.name);
        expect(entry.count(counts), isNull, reason: entry.name);
      }
    });

    test(
      'forwarding: Warehouse is claims, Pending payment unpaid shipments',
      () {
        expect(ForwardingEntry.warehouse.count(counts), 6);
        expect(ForwardingEntry.pendingPayment.count(counts), 1);
        for (final entry in [
          ForwardingEntry.processing,
          ForwardingEntry.pendingShipment,
          ForwardingEntry.onTheWay,
          ForwardingEntry.received,
        ]) {
          expect(entry.count(counts), isNull, reason: entry.name);
        }
      },
    );

    test('an unanswered request is null, never 0', () {
      const none = MeCounts();
      expect(ForwardingEntry.warehouse.count(none), isNull);
      expect(PurchaseEntry.pendingPayment.count(none), isNull);
    });

    test('entries carry their website target', () {
      expect(ForwardingEntry.warehouse.route, '/member-center/warehouse');
      expect(
        ForwardingEntry.onTheWay.route,
        '/member-center/shipments?status=4',
      );
      expect(PurchaseEntry.returns.status, 'after');
      expect(ServiceEntry.helpCenter.route, '/help-center');
      expect(ServiceEntry.fillAndBuy.route, '/fill-and-buy');
    });
  });

  test('formatBadgeCount: hidden for 0, 99+ above 99', () {
    expect(formatBadgeCount(0), '');
    expect(formatBadgeCount(-1), '');
    expect(formatBadgeCount(7), '7');
    expect(formatBadgeCount(99), '99');
    expect(formatBadgeCount(100), '99+');
  });

  group('parseTopUpAmount (the website\'s parseProcurementAmount)', () {
    test('valid amounts are minor units', () {
      expect(parseTopUpAmount('50'), 5000);
      expect(parseTopUpAmount('0.5'), 50);
      expect(parseTopUpAmount('12.34'), 1234);
      expect(parseTopUpAmount(' 7.05 '), 705);
      expect(parseTopUpAmount('0.01'), 1);
    });

    test('empty, zero, too many decimals and junk are rejected', () {
      for (final text in [
        '',
        '0',
        '0.00',
        '.',
        '.5',
        '7.',
        '1.234',
        '1..2',
        '-3',
        'abc',
        '1e3',
        '99999999999999999999',
      ]) {
        expect(parseTopUpAmount(text), isNull, reason: '"$text"');
      }
    });
  });

  test('avatar initials: first and last name word, else the email', () {
    expect(meInitials('Alex Chen', 'a@x.com'), 'AC');
    expect(meInitials('alex', 'a@x.com'), 'A');
    expect(meInitials('  ', 'zed@x.com'), 'Z');
    expect(meInitials('Mary Ann Lee', 'm@x.com'), 'ML');
  });
}
