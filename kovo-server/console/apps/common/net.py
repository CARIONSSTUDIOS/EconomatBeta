from django.conf import settings


def client_ip(request):
    """The device's address: behind Caddy, the last X-Forwarded-For entry
    (Caddy replaces what the client sent), otherwise the socket's address."""
    proxies = settings.NUM_PROXIES
    forwarded = request.META.get('HTTP_X_FORWARDED_FOR')
    if proxies and forwarded:
        addresses = [part.strip() for part in forwarded.split(',') if part.strip()]
        if addresses:
            return addresses[-min(proxies, len(addresses))]
    return request.META.get('REMOTE_ADDR', '')
