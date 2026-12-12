import zoneinfo
from datetime import timedelta

from django import forms
from django.conf import settings
from django.utils import timezone

from .services import validate_name, validate_slug


def _time_zone(value):
    if value not in zoneinfo.available_timezones():
        raise forms.ValidationError('Not a time zone name, e.g. Africa/Dakar.')


class AgreementFields(forms.Form):
    agreement_version = forms.CharField(max_length=20, label='Agreement version')
    signed_by = forms.CharField(max_length=120, label='Signed by')
    signed_on = forms.DateField(label='Signed on', widget=forms.DateInput(attrs={'type': 'date'}))
    signed_copy = forms.FileField(label='Signed copy (PDF, at most 10 MB)')

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields['agreement_version'].initial = settings.KOVO_AGREEMENT_VERSION

    def clean_signed_on(self):
        value = self.cleaned_data['signed_on']
        if value > timezone.localdate():
            raise forms.ValidationError('Cannot be in the future.')
        return value


class RegisterForm(AgreementFields):
    name = forms.CharField(max_length=120, validators=[validate_name])
    slug = forms.CharField(max_length=20, label='Address', validators=[validate_slug],
                           help_text=f'Becomes https://<address>.{settings.KOVO_DOMAIN}. Cannot change later.')
    time_zone = forms.CharField(max_length=64, initial='Africa/Dakar', validators=[_time_zone])
    owner_name = forms.CharField(max_length=100, label="Owner's name")
    owner_email = forms.EmailField(max_length=150, label="Owner's e-mail")

    field_order = ['name', 'slug', 'time_zone', 'owner_name', 'owner_email',
                   'agreement_version', 'signed_by', 'signed_on', 'signed_copy']


class KeyForm(forms.Form):
    label = forms.CharField(max_length=60, required=False, help_text='e.g. "Kitchen tablets"')
    valid_days = forms.IntegerField(min_value=1, max_value=365, required=False, initial=30,
                                    label='Valid for (days)', help_text='Empty: never expires.')
    max_uses = forms.IntegerField(min_value=1, max_value=500, required=False, label='Devices at most',
                                  help_text='Empty: no limit.')

    def expires_at(self):
        days = self.cleaned_data.get('valid_days')
        return timezone.now() + timedelta(days=days) if days else None
