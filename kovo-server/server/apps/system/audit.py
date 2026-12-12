from .models import AuditEntry


def audit(actor, action, target=None, target_label='', **details):
    """Appends one line to the audit log.

    `actor` is the account that acted, or a short text for the server itself
    (a command, a scheduled job, a support operator). `details` never holds a
    password, token or file content.
    """
    if isinstance(actor, str):
        actor_id, actor_name = None, actor[:100]
    else:
        actor_id, actor_name = getattr(actor, 'pk', None), (getattr(actor, 'name', '') or '')[:100]
    if target is not None and not target_label:
        target_label = str(getattr(target, 'name', '') or getattr(target, 'code', '') or '')
    return AuditEntry.objects.create(
        actor_id=actor_id,
        actor_name=actor_name,
        action=action,
        target_type=target._meta.model_name if target is not None else '',
        target_id=str(target.pk) if target is not None else '',
        target_label=target_label[:150],
        details=details,
    )
