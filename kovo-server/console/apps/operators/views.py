"""Signing in to the console: e-mail and password, then the authenticator
app's code (or a recovery code). 2-factor is required for every operator
(plan §5.6, review S11).

5 wrong answers in 15 minutes lock an operator out for the rest of those 15
minutes, whichever step they were at.
"""
import time
from urllib.parse import quote

from django import forms
from django.contrib.auth import login, logout
from django.shortcuts import redirect, render
from django.utils.http import url_has_allowed_host_and_scheme
from django.views.decorators.http import require_http_methods, require_POST

from apps.common import ratelimit
from apps.common.net import client_ip
from apps.registry.events import record
from .models import Operator

PENDING_KEY = 'kovo_pending_operator'
PENDING_SECONDS = 300
FAILURE_LIMITS = [(5, 900)]
ADDRESS_LIMITS = [(30, 900)]
LOCKED = 'Too many attempts. Try again in 15 minutes.'


class PasswordForm(forms.Form):
    email = forms.EmailField(max_length=150)
    password = forms.CharField(max_length=200, widget=forms.PasswordInput)


class CodeForm(forms.Form):
    code = forms.CharField(max_length=20)


def _next_page(request):
    target = request.GET.get('next') or request.POST.get('next') or '/'
    if not target.startswith('/') or not url_has_allowed_host_and_scheme(target, {request.get_host()}):
        return '/'
    return target


@require_http_methods(['GET', 'POST'])
def sign_in(request):
    if request.user.is_authenticated:
        return redirect('/')
    form = PasswordForm(request.POST or None)
    error = 'Signed out after 30 minutes without activity.' if request.GET.get('idle') else ''
    if request.method == 'POST' and form.is_valid():
        email = form.cleaned_data['email'].lower()
        if (ratelimit.blocked('signin', email, FAILURE_LIMITS)
                or not ratelimit.hit('signin-address', client_ip(request), ADDRESS_LIMITS)):
            error = LOCKED
        else:
            operator = Operator.objects.filter(email__iexact=email, is_active=True).first()
            if operator is None:
                Operator().set_password(form.cleaned_data['password'])  # takes as long as a real check
            elif operator.check_password(form.cleaned_data['password']):
                request.session.cycle_key()
                request.session[PENDING_KEY] = {'id': operator.pk, 'at': time.time()}
                return redirect('/login/code/?next=' + quote(_next_page(request)))
            ratelimit.hit('signin', email, FAILURE_LIMITS)
            error = 'Wrong e-mail or password.'
    return render(request, 'console/login.html', {'form': form, 'error': error, 'next': _next_page(request)})


@require_http_methods(['GET', 'POST'])
def sign_in_code(request):
    pending = request.session.get(PENDING_KEY)
    operator = None
    if pending and time.time() - pending.get('at', 0) <= PENDING_SECONDS:
        operator = Operator.objects.filter(pk=pending.get('id'), is_active=True).first()
    if operator is None:
        request.session.pop(PENDING_KEY, None)
        return redirect('/login/')

    form = CodeForm(request.POST or None)
    error = ''
    if request.method == 'POST' and form.is_valid():
        code = form.cleaned_data['code']
        if ratelimit.blocked('signin', operator.email, FAILURE_LIMITS):
            error = LOCKED
        else:
            recovery = False
            accepted = operator.use_code(code)
            if not accepted and len(''.join(ch for ch in code if ch.isalnum())) == 10:
                accepted = recovery = operator.use_recovery_code(code)
            if accepted:
                del request.session[PENDING_KEY]
                login(request, operator, backend='django.contrib.auth.backends.ModelBackend')
                request.session['last_seen'] = time.time()
                details = {'recovery_codes_left': len(operator.recovery_codes)} if recovery else {}
                record(operator.name, 'operator.signed_in', recovery_code_used=recovery, **details)
                return redirect(_next_page(request))
            ratelimit.hit('signin', operator.email, FAILURE_LIMITS)
            error = 'Wrong code.'
    return render(request, 'console/login_code.html', {'form': form, 'error': error, 'next': _next_page(request)})


@require_POST
def sign_out(request):
    logout(request)
    return redirect('/login/')
