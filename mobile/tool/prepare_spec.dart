// Prepares the committed OpenAPI snapshot for swagger_parser.
//
// swagger_parser rejects an `allOf` whose members define the same property
// ("Conflicting allOf property"). The API spec does this on purpose:
// `ShipmentDetail` extends `Shipment` and redefines `packages` with the richer
// shape that the endpoint really returns (the later member wins at runtime).
// For such schemas only, this script merges the members into a single object
// where later members override earlier properties. Everything else is passed
// through unchanged. The committed snapshot itself is never modified.
//
// Usage: dart run tool/prepare_spec.dart <input.json> <output.json>
import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

/// The spec's operation tags are Chinese; swagger_parser drops non-ASCII
/// characters and would name the clients `Client`, `Client2`, ... Map them to
/// English client names. A new, unmapped tag fails the run so it gets a name.
const _tagNames = {
  '登录与安全': 'Auth',
  '代购订单': 'PurchaseOrders',
  '购物车': 'Cart',
  '账号': 'Account',
  '运单': 'Shipments',
  '公共配置': 'PublicConfig',
  '包裹': 'Packages',
  '单据': 'Documents',
  '地址': 'Addresses',
  '支付': 'Payments',
  '代购商品': 'Products',
  '钱包': 'Wallet',
  '文件': 'Files',
  '商品收藏': 'Favorites',
  '图片上传': 'Uploads',
  '店铺订阅': 'ShopSubscriptions',
  '浏览历史': 'BrowsingHistory',
  '工作台': 'Workspace',
  '认领': 'Claims',
  '运费估算': 'ShippingEstimates',
  '公告': 'Announcements',
  '通知': 'Notifications',
  '助手': 'Assistant',
};

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: prepare_spec.dart <input.json> <output.json>');
    exit(64);
  }
  final spec = jsonDecode(File(args[0]).readAsStringSync()) as Json;
  final schemas = ((spec['components'] as Json)['schemas'] as Json)
      .cast<String, Json>();

  Json resolve(Json schema) {
    final ref = schema[r'$ref'];
    if (ref is! String) return schema;
    final name = ref.split('/').last;
    return resolve(schemas[name]!);
  }

  var count = 0;
  void walk(Object? node, String path) {
    if (node is List) {
      for (var i = 0; i < node.length; i++) {
        walk(node[i], '$path/$i');
      }
    } else if (node is Json) {
      for (final key in node.keys.toList()) {
        walk(node[key], '$path/$key');
      }
      final all = node['allOf'];
      if (all is! List) return;
      final members = [for (final m in all) resolve(m as Json)];
      final seen = <String>{};
      var conflict = false;
      for (final m in members) {
        for (final key in ((m['properties'] as Json?) ?? const {}).keys) {
          if (!seen.add(key)) conflict = true;
        }
      }
      if (!conflict) return;
      final properties = <String, dynamic>{};
      final required = <String>{};
      for (final m in members) {
        properties.addAll((m['properties'] as Json?) ?? const {});
        required.addAll(((m['required'] as List?) ?? const []).cast<String>());
      }
      count++;
      node
        ..remove('allOf')
        ..['type'] = 'object'
        ..['properties'] = properties
        ..['required'] = required.toList();
    }
  }

  final paths = (spec['paths'] as Json).cast<String, Json>();
  for (final item in paths.values) {
    for (final operation in item.values) {
      if (operation is! Json) continue;
      final tags = operation['tags'];
      if (tags is! List) continue;
      operation['tags'] = [
        for (final tag in tags)
          _tagNames[tag] ??
              (throw StateError('prepare_spec: unmapped tag "$tag"')),
      ];
    }
  }

  walk(spec, '');
  stdout.writeln('prepare_spec: flattened $count conflicting allOf schema(s)');
  File(
    args[1],
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(spec)}\n');
}
