from .parsing import to_int


def paginate(request, queryset, serialize, default_size=50, max_size=200):
    """One page of a list: `?page=1&page_size=50`. Lists never send
    everything at once any more (review R1)."""
    page = to_int(request.query_params.get('page'), 'page', minimum=1, required=False, default=1)
    size = to_int(request.query_params.get('page_size'), 'page_size', minimum=1, maximum=max_size,
                  required=False, default=default_size)
    total = queryset.count()
    start = (page - 1) * size
    rows = list(queryset[start:start + size])
    return {
        'results': serialize(rows),
        'count': total,
        'page': page,
        'page_size': size,
        'has_next': start + size < total,
    }
