def movement_json(movement):
    return {
        'id': movement.id,
        'type': movement.type,
        'article': movement.article_id,
        'lot': movement.batch_id,
        'quantity': movement.quantity,
        'lot_quantity_before': movement.lot_quantity_before,
        'lot_quantity_after': movement.lot_quantity_after,
        'note': movement.note,
        'details': movement.details,
        'user': {'id': movement.user_id, 'name': movement.user_name},
        'created_at': movement.created_at.isoformat(),
    }


def history_row(movement):
    """A movement with the names a history screen shows."""
    return {
        **movement_json(movement),
        'article_name': movement.article.name,
        'lot_code': movement.batch.code,
    }
