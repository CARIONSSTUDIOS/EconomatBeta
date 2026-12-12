from django.conf import settings
from django.utils import timezone

from .models import TermsAcceptance


def terms_state(user):
    return {
        'version': settings.KOVO_TERMS_VERSION,
        'accepted': user.terms_version == settings.KOVO_TERMS_VERSION,
    }


def record_terms(user, version, request):
    """Records that `user` accepted the current terms, from this device.
    Any other version is ignored: what counts is what's current now."""
    if version != settings.KOVO_TERMS_VERSION or user.terms_version == version:
        return False
    TermsAcceptance.objects.create(
        user=user, version=version, device=request.headers.get('User-Agent', '')[:120],
    )
    user.terms_version = version
    user.terms_accepted_at = timezone.now()
    user.save(update_fields=['terms_version', 'terms_accepted_at'])
    return True
