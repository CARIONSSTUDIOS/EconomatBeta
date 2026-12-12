"""Log format: one JSON object per line in production, with the request id.

Nothing that was sent to the server is ever logged: no bodies, no query
strings. Extra fields whose name looks secret are replaced, as a second net.
"""
import contextvars
import json
import logging

request_id_var = contextvars.ContextVar('request_id', default='-')

SENSITIVE_WORDS = ('password', 'passphrase', 'token', 'secret', 'authorization', 'cookie', 'photo', 'image')
_STANDARD_FIELDS = set(vars(logging.LogRecord('', 0, '', 0, '', (), None))) | {'message', 'asctime', 'request_id'}


class RequestIdFilter(logging.Filter):
    def filter(self, record):
        record.request_id = request_id_var.get()
        return True


class JsonFormatter(logging.Formatter):
    def format(self, record):
        entry = {
            'ts': self.formatTime(record, '%Y-%m-%dT%H:%M:%S%z'),
            'level': record.levelname,
            'logger': record.name,
            'msg': record.getMessage(),
            'request_id': getattr(record, 'request_id', '-'),
        }
        for key, value in vars(record).items():
            if key in _STANDARD_FIELDS or key.startswith('_'):
                continue
            entry[key] = '[removed]' if any(word in key.lower() for word in SENSITIVE_WORDS) else value
        if record.exc_info:
            entry['exc'] = self.formatException(record.exc_info)
        return json.dumps(entry, default=str, ensure_ascii=False)
