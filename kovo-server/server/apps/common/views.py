from django.conf import settings
from rest_framework.views import APIView


class KovoView(APIView):
    """Base of every API view.

    Besides the view's own permissions, a signed-in person must have accepted
    the current terms of use and privacy notice. Until then every request is
    refused with `terms_not_accepted`, which brings the terms screen back.
    Only the few views a person needs to get there set `terms_exempt`.
    """

    terms_exempt = False

    def check_permissions(self, request):
        super().check_permissions(request)
        user = request.user
        if (not self.terms_exempt and getattr(user, 'is_authenticated', False)
                and user.terms_version != settings.KOVO_TERMS_VERSION):
            self.permission_denied(request, message='Terms not accepted', code='terms_not_accepted')
