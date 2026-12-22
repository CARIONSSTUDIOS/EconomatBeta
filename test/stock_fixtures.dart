// Stock answers of the fake server, shaped like apps/articles/stock.py and
// apps/batches/views.py.
import 'fake_kovo.dart';

Map<String, Object?> lotJson(int id, String code, {
  int article = 1, int quantity = 3, int initial = 10, String status = 'in_service',
  String? expiry = '2026-12-20', String? price = '1500.00',
}) => {
  'id': id,
  'code': code,
  'qr': 'kovo://lecarre/lot/$code',
  'article': article,
  'supplier': 1,
  'delivery': 3,
  'quantity': quantity,
  'initial_quantity': initial,
  'expiry_date': expiry,
  'days_left': expiry == null ? null : 9,
  'received_at': '2026-12-01',
  'status': status,
  'deleted': false,
  'updated_at': '2026-12-01T09:00:00+00:00',
  'purchase_price': ?price,
};

const location = {
  'id': 4, 'name': 'Frigo 1', 'code': 'ZN-FRIGO1', 'qr': 'kovo://lecarre/zone/ZN-FRIGO1',
  'updated_at': '2026-12-01T09:00:00+00:00',
};

/// [useFakeKovo] with the routes of the stock page.
FakeKovo useStockKovo() {
  final server = useFakeKovo();
  for (final article in articles) {
    server.routes['GET /api/articles/${article['id']}/'] = (_) => (200, {
      ...article,
      'open_lots': 2,
      'lots': [
        lotJson(7, 'LC-261101-7F3K', quantity: 3, expiry: '2026-12-10', status: 'expired'),
        lotJson(8, 'LC-261201-A1B2', quantity: 4),
      ],
    });
  }
  server.routes['GET /api/locations/'] = (_) => (200, [location]);
  server.routes['POST /api/batches/7/correct/'] = (_) => (200, {'lot': lotJson(7, 'LC-261101-7F3K'), 'movement': movement});
  return server;
}
