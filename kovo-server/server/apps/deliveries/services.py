"""Receiving a delivery: every line is checked before anything is written,
then the delivery, its products, lots and entry movements are written in one
transaction."""
from django.db import IntegrityError, transaction

from apps.alerts.engine import refresh_alerts
from apps.articles.models import Article
from apps.batches import rules
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.common.errors import KovoError
from apps.common.parsing import random_code, to_code, to_date, to_decimal, to_int, to_text
from apps.locations.models import StorageLocation
from apps.movements.models import Movement, MovementType
from apps.suppliers.models import Supplier
from apps.system.clock import local_today
from apps.system.models import RestaurantSettings
from .models import Delivery

MAX_LINES = 200


def new_reference(day, taken=()):
    while True:
        reference = f'DLV-{day:%y%m%d}-{random_code(4)}'
        if reference not in taken and not Delivery.objects.filter(reference=reference).exists():
            return reference


def new_lot_code(prefix, day, taken=()):
    while True:
        code = f'{prefix}-{day:%y%m%d}-{random_code(4)}'
        if code not in taken and not Batch.objects.filter(code=code).exists():
            return code


def generated_codes(lots):
    """A fresh delivery reference and `lots` lot codes, for the form to
    pre-fill (they're checked again at save)."""
    day = local_today()
    prefix = RestaurantSettings.load().lot_code_prefix
    codes = []
    for _ in range(lots):
        codes.append(new_lot_code(prefix, day, codes))
    return {'reference': new_reference(day), 'lot_codes': codes}


def _read_line(index, line, delivered_at, decimals):
    where = f'lines[{index}]'
    if not isinstance(line, dict):
        raise KovoError('line_invalid', f'{where} must be an object', line=index)
    quantity = to_int(line.get('quantity'), f'{where}.quantity', minimum=1, maximum=100_000)
    unit_price = to_decimal(line.get('unit_price'), f'{where}.unit_price', decimals)
    expiry = to_date(line.get('expiry_date'), f'{where}.expiry_date', required=False)
    new_product = None
    if line.get('article'):
        article = Article.objects.select_related('category').filter(
            pk=to_int(line['article'], f'{where}.article', minimum=1)).first()
        if article is None:
            raise KovoError('product_unknown', 'This product does not exist', line=index)
        category = article.category
    elif isinstance(line.get('new_product'), dict):
        spec = line['new_product']
        name = to_text(spec.get('name'), f'{where}.new_product.name', 100)
        category = Category.objects.filter(
            pk=to_int(spec.get('category'), f'{where}.new_product.category', minimum=1)).first()
        if category is None:
            raise KovoError('category_unknown', 'Category does not exist', line=index)
        location_id = to_int(spec.get('storage_location'), f'{where}.new_product.storage_location', minimum=1,
                             required=False)
        location = StorageLocation.objects.filter(pk=location_id).first() if location_id else None
        if location_id and location is None:
            raise KovoError('location_unknown', 'Location does not exist', line=index)
        threshold = to_int(spec.get('threshold'), f'{where}.new_product.threshold', minimum=0, maximum=1_000_000,
                           required=False, default=category.default_threshold)
        article = Article.objects.select_related('category').filter(name__iexact=name).first()
        if article is not None:
            category = article.category  # same name: it's that product
        else:
            new_product = {'name': name, 'category': category, 'min_threshold': threshold,
                           'storage_location': location}
    else:
        raise KovoError('line_needs_product', 'Each line needs a product or a new product', line=index)
    if expiry is None and category.mode == rules.FEFO_MODE:
        raise KovoError('expiry_required', 'A lot in a FEFO category needs an expiry date', line=index)
    if expiry is not None and expiry < delivered_at:
        raise KovoError('expiry_before_delivery', 'The expiry date is before the delivery date', line=index)
    return {
        'index': index, 'article': article, 'new_product': new_product, 'quantity': quantity,
        'unit_price': unit_price, 'expiry': expiry,
        'lot_code': to_code(line.get('lot_code'), f'{where}.lot_code', required=False),
    }


def create_delivery(user, data):
    """Returns (delivery, changes). `changes` says which generated codes were
    already taken by another device and were replaced (§7 of the plan)."""
    today = local_today()
    settings = RestaurantSettings.load()
    supplier = Supplier.objects.filter(pk=to_int(data.get('supplier'), 'supplier', minimum=1)).first()
    if supplier is None:
        raise KovoError('supplier_unknown', 'Create the supplier before receiving its delivery', field='supplier')
    if not supplier.is_active:
        raise KovoError('supplier_inactive', 'This supplier is turned off', field='supplier')
    delivered_at = to_date(data.get('delivered_at'), 'delivered_at')
    if delivered_at > today:
        raise KovoError('delivery_date_in_future', 'The delivery date is in the future', field='delivered_at')
    lines = data.get('lines')
    if not isinstance(lines, list) or not lines:
        raise KovoError('lines_required', 'A delivery needs at least one line', field='lines')
    if len(lines) > MAX_LINES:
        raise KovoError('too_many_lines', f'At most {MAX_LINES} lines', field='lines', maximum=MAX_LINES)
    reference = to_code(data.get('reference'), 'reference', required=False)
    note = to_text(data.get('note'), 'note', 255, required=False)
    resolved = [_read_line(i, line, delivered_at, settings.currency_decimals) for i, line in enumerate(lines, 1)]

    # The generated codes can collide with another device's at the last
    # moment: then the codes are generated again, up to 3 times.
    for attempt in range(3):
        try:
            with transaction.atomic():
                return _write(user, supplier, delivered_at, reference, note, resolved, settings, today)
        except IntegrityError:
            if attempt == 2:
                raise


def _write(user, supplier, delivered_at, reference, note, resolved, settings, today):
    changes = {'reference': None, 'lot_codes': [], 'created_products': []}
    if not reference or Delivery.objects.filter(reference=reference).exists():
        assigned = new_reference(today)
        if reference:
            changes['reference'] = {'requested': reference, 'assigned': assigned}
        reference = assigned
    delivery = Delivery.objects.create(
        reference=reference, supplier=supplier, delivered_at=delivered_at, note=note,
        validated_by=user, validated_by_name=user.name,
    )
    created = {}
    used_codes = set()
    article_ids = set()
    for line in resolved:
        article = line['article']
        if article is None:
            spec = line['new_product']
            key = spec['name'].lower()
            if key not in created:
                created[key] = Article.objects.create(
                    name=spec['name'], category=spec['category'], min_threshold=spec['min_threshold'],
                    storage_location=spec['storage_location'])
                changes['created_products'].append({'id': created[key].id, 'name': spec['name']})
            article = created[key]
        code = line['lot_code']
        if not code or code in used_codes or Batch.objects.filter(code=code).exists():
            assigned = new_lot_code(settings.lot_code_prefix, today, used_codes)
            if code:
                changes['lot_codes'].append({'line': line['index'], 'requested': code, 'assigned': assigned})
            code = assigned
        used_codes.add(code)
        lot = Batch.objects.create(
            article=article, supplier=supplier, delivery=delivery, code=code,
            quantity=line['quantity'], initial_quantity=line['quantity'], purchase_price=line['unit_price'],
            expiry_date=line['expiry'], received_at=delivered_at,
        )
        Movement.objects.create(
            type=MovementType.ENTRY, article=article, batch=lot, quantity=line['quantity'],
            lot_quantity_before=0, lot_quantity_after=line['quantity'], note=reference,
            user=user, user_name=user.name,
        )
        article_ids.add(article.id)
    refresh_alerts(article_ids)
    return delivery, changes
