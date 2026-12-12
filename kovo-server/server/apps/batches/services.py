"""Every change to a lot's quantity goes through here, in one transaction,
with the lot locked: two devices scanning the same lot can't both take its
last portions, and a failure never leaves a lot changed without its history
line (review R9)."""
from django.db import transaction
from django.utils import timezone

from apps.alerts.engine import refresh_alerts
from apps.common.errors import KovoError
from apps.common.models import record_deletion
from apps.movements.models import Movement, MovementType
from apps.system.clock import local_today
from . import rules
from .models import Batch

_REFUSALS = {
    'lot_used_up': 'This lot is used up',
    'lot_expired': 'This lot has expired: it can only leave as a loss',
    'fefo_earlier_lot': 'Another lot expires earlier and must go first',
    'quantity_exceeds_lot': 'More than what the lot holds',
}


def lock_lot(lot_id):
    lot = (Batch.objects.select_for_update().select_related('article__category')
           .filter(pk=lot_id, deleted_at__isnull=True).first())
    if lot is None:
        raise KovoError('lot_not_found', 'Lot does not exist', status=404)
    return lot


def lot_brief(lot):
    return {'id': lot.id, 'code': lot.code, 'expiry_date': lot.expiry_date.isoformat() if lot.expiry_date else None,
            'quantity': lot.quantity}


def refuse(code, earlier=None, lot=None):
    extra = {}
    if earlier is not None:
        extra['earlier_lot'] = lot_brief(earlier)
    if code == 'quantity_exceeds_lot' and lot is not None:
        extra['available'] = lot.quantity
    raise KovoError(code, _REFUSALS[code], status=409, **extra)


def exit_decision(lot, quantity, today):
    """The server's answer to "may this exit happen?", for the scan screen."""
    others = list(Batch.objects.filter(article_id=lot.article_id, deleted_at__isnull=True, quantity__gt=0)
                  .exclude(pk=lot.pk))
    refusal = rules.exit_refusal(lot, others, quantity, lot.article.category.mode, today)
    if refusal is None:
        return {'allowed': True, 'code': 'ok'}
    code, earlier = refusal
    decision = {'allowed': False, 'code': code}
    if earlier is not None:
        decision['earlier_lot'] = lot_brief(earlier)
    return decision


def _movement(lot, kind, quantity, before, user, note='', details=None):
    return Movement.objects.create(
        type=kind, article_id=lot.article_id, batch=lot, quantity=quantity,
        lot_quantity_before=before, lot_quantity_after=lot.quantity,
        note=note, details=details or {}, user=user, user_name=user.name if user else '',
    )


def record_exit(user, lot_id, kind, quantity, note=''):
    """A kitchen exit or a loss. The rules are applied now, on the server:
    an exit queued while offline is judged when it arrives (idea 7)."""
    with transaction.atomic():
        lot = lock_lot(lot_id)
        today = local_today()
        if kind == MovementType.KITCHEN_EXIT:
            others = list(Batch.objects.filter(article_id=lot.article_id, deleted_at__isnull=True,
                                               quantity__gt=0).exclude(pk=lot.pk))
            refusal = rules.exit_refusal(lot, others, quantity, lot.article.category.mode, today)
        else:
            refusal = rules.loss_refusal(lot, quantity)
        if refusal is not None:
            refuse(refusal[0], refusal[1], lot)
        before = lot.quantity
        lot.quantity -= quantity
        lot.save(update_fields=['quantity', 'updated_at'])
        movement = _movement(lot, kind, quantity, before, user, note)
        refresh_alerts([lot.article_id])
    return movement, lot


def correct_lot(user, lot_id, quantity=None, expiry_date=None, change_expiry=False, note=''):
    """Sets the lot's real quantity (after a count) and/or its expiry date.
    The history keeps both values, before and after."""
    with transaction.atomic():
        lot = lock_lot(lot_id)
        before_quantity, before_expiry = lot.quantity, lot.expiry_date
        details = {}
        if change_expiry and expiry_date != lot.expiry_date:
            if expiry_date is None and lot.article.category.mode == rules.FEFO_MODE:
                raise KovoError('expiry_required', 'A lot in a FEFO category needs an expiry date')
            lot.expiry_date = expiry_date
            details = {'expiry_before': before_expiry.isoformat() if before_expiry else None,
                       'expiry_after': expiry_date.isoformat() if expiry_date else None}
        if quantity is not None:
            lot.quantity = quantity
            # "Nearly used up" is measured against the most the lot held.
            lot.initial_quantity = max(lot.initial_quantity, quantity)
        if lot.quantity == before_quantity and not details:
            raise KovoError('nothing_to_change', 'The lot already has these values')
        lot.save()
        movement = _movement(lot, MovementType.CORRECTION, abs(lot.quantity - before_quantity),
                             before_quantity, user, note, details)
        refresh_alerts([lot.article_id])
    return movement, lot


def delete_lot(user, lot_id, note=''):
    """One step: what's left leaves as a "deletion" movement, then the lot is
    marked deleted (its row stays for the history)."""
    with transaction.atomic():
        lot = lock_lot(lot_id)
        before = lot.quantity
        lot.quantity = 0
        lot.deleted_at = timezone.now()
        lot.save(update_fields=['quantity', 'deleted_at', 'updated_at'])
        movement = _movement(lot, MovementType.DELETION, before, before, user, note)
        record_deletion('lot', lot.id)
        refresh_alerts([lot.article_id])
    return movement
