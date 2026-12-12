"""The migration report: what came in, what goes out, everything changed on
the way, and what to check once the files are restored."""
from collections import Counter, defaultdict
from datetime import datetime, timezone
from decimal import Decimal

# Each list the converter can fill: its title, and what happened to the rows in it.
SECTIONS = [
    ('accounts_skipped', 'Accounts left out', 'The server would refuse them too.'),
    ('accounts_email', 'E-mails the server may refuse',
     'These accounts are in the file, but their e-mail looks wrong: the restore may count them as invalid.'),
    ('rights_dropped', 'Rights that no longer exist',
     '`activate_lot` is gone: a lot is in service from its delivery. Removed from:'),
    ('rights_defaults', "Back to their role's rights",
     'Their only rights no longer exist. An empty list means "the role\'s rights", so they now hold the ones '
     'below. Check them in Settings → Accounts after the restore.'),
    ('photos_dropped', 'Photos left out',
     "The server wouldn't keep them: it takes JPEG or PNG photos of 16 to 1024 pixels a side, up to 400 KB, "
     'sent with the account. These people can add a photo again.'),
    ('renamed', 'Names changed',
     "The new system tells names apart without case, so two names that differ only by case can't both stay."),
    ('location_codes', 'Storage location codes changed', 'A code belongs to one location in the new system.'),
    ('codes_shared', 'Lot codes shared by two lots',
     'A code belongs to one lot in the new system. The lot most likely still on a shelf keeps it: in stock '
     'first, then used up, then deleted. The others get a suffix.'),
    ('codes_unusual', 'Lot codes kept as they are',
     "The new system only makes codes of capitals, digits and \"-\". These are kept anyway, so their printed "
     'labels still scan.'),
    ('no_supplier', 'Deliveries without a supplier',
     'The new system needs one: they\'re attached to "Fournisseur inconnu (ancien système)", which is turned '
     'off so nobody picks it for a new delivery. Their lots keep no supplier, as on the web.'),
    ('no_date', 'Deliveries without a date', 'They get the day they were recorded.'),
    ('references', 'Delivery references changed', 'A reference belongs to one delivery in the new system.'),
    ('delivery_status', 'Deliveries not validated on the web', 'Kept, with a note saying so.'),
    ('lines_lost', 'Delivery lines without their lot',
     'Their lot and its product were both deleted on the web: there is nothing left to attach them to.'),
    ('articles_skipped', 'Products left out', ''),
    ('lots_skipped', 'Lots left out', ''),
    ('movements_skipped', 'Movements left out', ''),
    ('prices', "Prices that couldn't be read", 'They become 0.'),
    ('supplier_email', 'Supplier e-mails left out',
     'They look wrong, and the server would refuse the supplier with them.'),
    ('category_mode', 'Category modes changed', ''),
    ('moved_product', 'Movements that follow their lot to another product',
     'Their lot was moved to another product on the web afterwards. In the new system, a movement is always on '
     "its lot's product."),
    ('gaps', "Lots whose web history doesn't add up",
     "Their stock is the web's. When their history ends elsewhere, one correction line at the move, "
     "\"Écart repris de l'ancien système\", shows the difference. When more went out than came in, the lot's "
     'history starts above 0.'),
    ('shelf_life', 'Products with their own shelf life',
     "The new system suggests an expiry per category only, and these products' own differ from their "
     "category's. Check the categories' suggestions after the restore."),
]
TITLES = {key: title for key, title, _ in SECTIONS}
TABLE_NAMES = {
    'users': 'accounts', 'memberships': 'memberships', 'storage_locations': 'locations',
    'categories': 'categories', 'suppliers': 'suppliers', 'articles': 'articles', 'batches': 'lots',
    'deliveries': 'deliveries', 'movements': 'movements', 'alerts': 'alerts', 'branding': 'settings',
}
LIST_LIMIT = 60


def _amount(value):
    return f'{value:,.0f}'.replace(',', ' ')


def _n(count, word, plural=None):
    return f'{count} {word if count == 1 else plural or word + "s"}'


def _when(value):
    try:
        return datetime.fromisoformat(value).astimezone(timezone.utc).strftime('%Y-%m-%d %H:%M UTC')
    except (TypeError, ValueError):
        return str(value)


class Report:
    def __init__(self, slug, name, restaurant_id, exported_at):
        self.slug, self.name, self.restaurant_id, self.exported_at = slug, name, restaurant_id, exported_at
        self.counts_in, self.counts_out = {}, {}
        self.items = defaultdict(list)
        self.accounts = Counter()
        self.unlinked_people = defaultdict(Counter)
        self.deleted_people = defaultdict(Counter)
        self.deleted_lots = []
        self.settings = {}
        self.alerts = self.sale_prices = self.initial_fixed = self.reserve = self.recovered = 0
        self.codes_given = self.activations = self.corrections = self.corrections_unsure = self.buckets = 0
        self.stock, self.purchases = [], []

    # ---- filled by the converter ----

    def count_in(self, table, n):
        self.counts_in[TABLE_NAMES[table]] = n

    def count_out(self, table, n):
        self.counts_out[table] = n

    def add(self, key, item):
        assert key in TITLES, key
        self.items[key].append(item)

    def account(self, outcome, name):
        self.accounts[outcome] += 1

    def unlinked(self, name, table):
        self.unlinked_people[name][table] += 1

    def deleted_account(self, name, table):
        self.deleted_people[name][table] += 1

    def deleted_history(self, product, entries, rest):
        self.deleted_lots.append((product, entries, rest))

    def stock_and_purchases(self, lots, recovered, web_batches, articles):
        """What the restaurant should see after the restore, against what the
        web had: the stock of each product, and the purchases of each month."""
        stock = Counter()
        for lot in lots:
            if lot['deleted_at'] is None and lot['quantity'] > 0:
                stock[lot['article']] += lot['quantity']
        web_lots = Counter()
        for row in web_batches:
            if row.get('article') in articles:
                web_lots[row['article']] += row.get('quantity') or 0
        self.stock = [(article['name'], stock[article_id], web_lots[article_id])
                      for article_id, article in sorted(articles.items(), key=lambda item: item[1]['name'].lower())]
        # As Inventory counts them: every lot received, except those of 0 portions.
        months_web, months_new = Counter(), Counter()
        for row in web_batches:
            quantity = row.get('initial_quantity') or row.get('quantity') or 0
            if row.get('article') in articles and isinstance(row.get('received_at'), str) and quantity:
                months_web[row['received_at'][:7]] += quantity * Decimal(str(row.get('purchase_price') or 0))
        rebuilt = Counter()
        for lot in lots:
            if lot['initial_quantity']:
                months_new[lot['received_at'][:7]] += lot['initial_quantity'] * Decimal(lot['purchase_price'])
            if lot['id'] in recovered:
                rebuilt[lot['received_at'][:7]] += 1
        self.purchases = [(month, months_web[month], months_new[month], rebuilt[month])
                          for month in sorted(set(months_web) | set(months_new))]

    def finish(self, accounts_file, data_file):
        self.files = {'accounts': accounts_file['header'], 'data': data_file['header']}
        self.settings_out = data_file['data']['settings']

    # ---- for people ----

    def attention(self):
        """How many lists ask for a look."""
        return sum(1 for key in TITLES if self.items.get(key)) + (1 if self.unlinked_people else 0)

    def summary_lines(self):
        data = self.counts_out
        return [
            f'{self.name} ({self.slug}), exported {_when(self.exported_at)}',
            f'  accounts: {data.get("accounts", 0)}',
            f'  data: {data.get("articles", 0)} products, {data.get("lots", 0)} lots '
            f'({self.recovered} rebuilt from their delivery), {data.get("movements", 0)} movements',
        ]

    def markdown(self, paths):
        out = []
        add = out.append
        add(f'# Migration report: {self.name}')
        add('')
        add(f'From the web backup of **{self.name}** (`{self.slug}`), exported {_when(self.exported_at)}.')
        add('')
        add('| File | Restore | Fingerprint (start) |')
        add('|---|---|---|')
        add(f'| `{paths["accounts"].name}` | 1st: accounts | `{self.files["accounts"]["sha256"][:16]}` |')
        add(f'| `{paths["data"].name}` | 2nd: data | `{self.files["data"]["sha256"][:16]}` |')
        add('')
        if self.restaurant_id.startswith('web:'):
            add(f'- **Made without the restaurant\'s console id.** The restore will ask to type "{self.name}" '
                'to confirm. To avoid it, convert again with `--restaurant-id r_…` (on the restaurant\'s console '
                'page).')
        else:
            add(f'- **For the restaurant `{self.restaurant_id}`.** Restored there, it needs no confirmation and its '
                'name and label format apply.')
        add('- **These files hold personal data** (names, e-mails, photos, who did what). Keep them off shared '
            'folders, and delete them once the restaurant is checked.')
        add('')

        add('## What goes in each file')
        add('| Web | Rows | New system | Rows |')
        add('|---|---|---|---|')
        pairs = [('accounts', 'accounts'), ('locations', 'locations'), ('categories', 'categories'),
                 ('suppliers', 'suppliers'), ('articles', 'articles'), ('deliveries', 'deliveries'),
                 ('lots', 'lots'), ('movements', 'movements')]
        for web, new in pairs:
            add(f'| {web} | {self.counts_in.get(web, 0)} | {new} | {self.counts_out.get(new, 0)} |')
        add(f'| alerts | {self.counts_in.get("alerts", 0)} | (worked out again by the server) | |')
        add(f'| memberships | {self.counts_in.get("memberships", 0)} | (not needed: each restaurant has its own '
            'accounts) | |')
        add('')
        lines = []
        if self.recovered or self.buckets:
            lines.append(f'**Lots:** {self.counts_in.get("lots", 0)} still on the web, plus **{self.recovered} the '
                         'web had deleted**, rebuilt from the delivery that lists them (marked as deleted: they count '
                         'in purchases, not in stock)'
                         + (f', plus {self.buckets} `LOTS-SUPPRIMES-…` (below)' if self.buckets else '') + '.')
        gap_lines = sum(1 for item in self.items['gaps'] if 'adds up' in item)
        if self.activations or gap_lines:
            parts = []
            if self.activations:
                parts.append(f'{_n(self.activations, "\"activation\" line")} left out (a lot is in service from its '
                             'delivery)')
            if gap_lines:
                parts.append(f'{_n(gap_lines, "correction line")} added (below)')
            lines.append('**Movements:** ' + '; '.join(parts) + '.')
        if self.codes_given:
            lines.append(f'**{_n(self.codes_given, "lot")} had no code.** They get `LC-<their number>`, the code '
                         'the web showed and printed on their label.')
        if self.reserve:
            lines.append(f'**{_n(self.reserve, "lot")} "in reserve"** on the web: in service now.')
        if self.initial_fixed:
            lines.append(f'**{_n(self.initial_fixed, "lot")} had no first quantity:** it\'s their quantity, as '
                         'the web showed it.')
        if self.corrections:
            lines.append(f'**Corrections:** the web never wrote whether one added or removed. Each one is read '
                         f'from its lot\'s history: {self.corrections - self.corrections_unsure} of '
                         f'{self.corrections} add up exactly.')
        if self.sale_prices:
            lines.append(f'**{_n(self.sale_prices, "product")} had a sale price:** the new system doesn\'t use '
                         'one.')
        for line in lines:
            add(f'- {line}')
        if lines:
            add('')

        add('## Settings')
        label = self.settings_out['label_format']
        add(f'- **Name:** {self.settings_out["name"]}'
            + (' (the name set in the web\'s settings)' if self.settings.get('branding_name') else ''))
        add(f'- **Label sheet:** {label["columns"]} × {label["rows"]} per page, margin {label["margin_mm"]:g} mm, '
            f'gap {label["gutter_mm"]:g} mm (`{label["preset_id"]}`)')
        add('- **Currency:** F CFA (XOF), no decimals, after the amount, as the web showed it')
        add('')

        if self.deleted_lots:
            add('## History of deleted lots')
            add('When the web deleted a lot, its movements lost their link to it: the web showed them without a lot. '
                'Each deleted lot\'s entry goes back on it, matched with its delivery line. The other movements '
                'stay together on one lot per product, `LOTS-SUPPRIMES-<number>`, marked as deleted, which the app '
                'shows as "lot unknown". Nothing is guessed: the new system knows what the web knew.')
            add('')
            add('| Product | Entries back on their lot | Movements on "lot unknown" |')
            add('|---|---|---|')
            for product, entries, rest in self.deleted_lots:
                add(f'| {product} | {entries} | {rest} |')
            add('')

        if self.unlinked_people or self.deleted_people:
            add('## People no longer in this restaurant')
            add('Their lines keep their name, without a link to an account.')
            add('')
            for people, why in ((self.unlinked_people, 'removed from this restaurant on the web'),
                                (self.deleted_people, 'account deleted on the web')):
                for name, tables in sorted(people.items()):
                    parts = [f'{n} {table}' for table, n in sorted(tables.items())]
                    add(f'- {name} ({why}): {", ".join(parts)}')
            add('')

        for key, title, explanation in SECTIONS:
            items = self.items.get(key)
            if not items:
                continue
            add(f'## {title} ({len(items)})')
            if explanation:
                add(explanation)
                add('')
            for item in items[:LIST_LIMIT]:
                add(f'- {item}')
            if len(items) > LIST_LIMIT:
                add(f'- … and {len(items) - LIST_LIMIT} more')
            add('')

        add('## After the restore, check')
        add(f'1. **The accounts preview:** {self.counts_out.get("accounts", 0)} accounts in the file: '
            f'{self.accounts["to_restore"]} who could sign in (each chooses a new password, then an admin '
            f'confirms), {self.accounts["disabled"]} disabled, {self.accounts["rejected"]} rejected. An e-mail '
            'already there (the owner\'s) is "kept" as it is; the others are "created".')
        counts = self.files['data']['counts']
        shown = ', '.join(f'{table} {counts[table]}' for table in
                          ('locations', 'categories', 'suppliers', 'articles', 'deliveries', 'lots', 'movements'))
        add(f'2. **The data preview** must show exactly: {shown}. `skipped` must be empty, and `missing_people` 0.')
        add('3. **The stock of each product:**')
        add('')
        add('   | Product | Portions in stock |')
        add('   |---|---|')
        for name, portions, web in self.stock:
            note = '' if portions == web else f' (the web\'s lots held {web})'
            add(f'   | {name} | {portions}{note} |')
        add('')
        add('4. **Purchases by month** (Inventory). The new system also counts the lots the web had deleted:')
        add('')
        add('   | Month | Web | New system | Lots rebuilt |')
        add('   |---|---|---|---|')
        for month, web, new, rebuilt in self.purchases:
            add(f'   | {month} | {_amount(web)} | {_amount(new)} | {rebuilt} |')
        add('')
        add('5. **A few movements and their authors** in History.')
        add('')
        return '\n'.join(out)
