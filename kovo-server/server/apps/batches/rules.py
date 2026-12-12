"""The stock rules, in one place (idea 1).

Statuses shown in the app and the web, and the checks on every exit, all come
from here. The app and the web keep a copy for their screens; the test cases
in shared/rules/stock_rules.json run against every copy, so they can never
disagree. Kept free of the database: each function takes plain values.

`today` is always the restaurant's date (apps/system/clock.py). A lot expires
at the end of its expiry day: it can still be used on that day.
"""

# Lot statuses
IN_SERVICE = 'in_service'
NEARLY_USED_UP = 'nearly_used_up'
EXPIRED = 'expired'
USED_UP = 'used_up'

# Product statuses
CRITICAL = 'critical'
EXPIRING_SOON = 'expiring_soon'
LOW_STOCK = 'low_stock'
STABLE = 'stable'

# Most urgent first: how product lists and alerts are sorted.
PRODUCT_STATUS_ORDER = {CRITICAL: 0, EXPIRED: 1, EXPIRING_SOON: 2, LOW_STOCK: 3, STABLE: 4}

FEFO_MODE = 'fefo'


def is_expired(expiry_date, today):
    return expiry_date is not None and expiry_date < today


def days_left(expiry_date, today):
    return (expiry_date - today).days if expiry_date is not None else None


def lot_status(lot, today):
    """Used up, expired, nearly used up (a quarter or less of what arrived
    is left), or in service."""
    if lot.quantity <= 0:
        return USED_UP
    if is_expired(lot.expiry_date, today):
        return EXPIRED
    if 4 * lot.quantity <= max(lot.initial_quantity, 1):
        return NEARLY_USED_UP
    return IN_SERVICE


def product_status(lots, threshold, critical_threshold, soon_expires_days, today):
    """In this order: an open lot is expired; the stock is at or under the
    critical level; the next lot to expire does so within the category's
    "soon" window; the stock is at or under the product's threshold."""
    open_lots = [lot for lot in lots if lot.quantity > 0]
    total = sum(lot.quantity for lot in open_lots)
    if any(is_expired(lot.expiry_date, today) for lot in open_lots):
        return EXPIRED
    if total <= critical_threshold:
        return CRITICAL
    dates = [lot.expiry_date for lot in open_lots if lot.expiry_date is not None]
    if dates and 0 <= days_left(min(dates), today) <= soon_expires_days:
        return EXPIRING_SOON
    if total <= threshold:
        return LOW_STOCK
    return STABLE


def next_expiry(lots, today):
    """The next date a usable lot expires (expired lots aren't "next")."""
    dates = [lot.expiry_date for lot in lots
             if lot.quantity > 0 and lot.expiry_date is not None and not is_expired(lot.expiry_date, today)]
    return min(dates, default=None)


def earlier_lot(lot, lots, today):
    """FEFO: another usable lot of the same product that expires before this
    one, the earliest first. A lot with no expiry date goes last."""
    candidates = [
        other for other in lots
        if other.id != lot.id and other.quantity > 0 and other.expiry_date is not None
        and not is_expired(other.expiry_date, today)
        and (lot.expiry_date is None or other.expiry_date < lot.expiry_date)
    ]
    return min(candidates, key=lambda other: (other.expiry_date, other.id), default=None)


def exit_refusal(lot, other_lots, quantity, mode, today):
    """Why a kitchen exit of `quantity` from `lot` is refused, or None if it
    may go ahead. Returns (code, earlier lot or None). Checked in the web's
    order: used up, expired, FEFO, quantity."""
    if lot.quantity <= 0:
        return 'lot_used_up', None
    if is_expired(lot.expiry_date, today):
        return 'lot_expired', None
    if mode == FEFO_MODE:
        earlier = earlier_lot(lot, other_lots, today)
        if earlier is not None:
            return 'fefo_earlier_lot', earlier
    if quantity > lot.quantity:
        return 'quantity_exceeds_lot', None
    return None


def loss_refusal(lot, quantity):
    """A loss (thrown away, spoiled) is allowed even for an expired lot:
    that's how expired stock leaves. Only the quantity is checked."""
    if lot.quantity <= 0:
        return 'lot_used_up', None
    if quantity > lot.quantity:
        return 'quantity_exceeds_lot', None
    return None
