"""Avatars: only JPEG and PNG, size-limited, and cleaned before they're kept.

Cleaning keeps only what's needed to draw the picture. It drops the metadata a
phone writes into a photo (GPS position, device, date: EXIF/XMP, comments,
text chunks) and anything appended after the image's end, where a file can
hide something that isn't an image. The apps already crop and re-encode the
photo; this makes the server safe whatever it receives.
"""
import base64
import binascii
import hashlib
import zlib

from apps.common.errors import KovoError

MAX_BYTES = 400 * 1024
MAX_SIDE = 1024
MIN_SIDE = 16

PNG_SIGNATURE = b'\x89PNG\r\n\x1a\n'
_PNG_KEEP = {b'IHDR', b'PLTE', b'tRNS', b'gAMA', b'cHRM', b'sRGB', b'IDAT', b'IEND'}
# Start-of-frame markers, where a JPEG gives its size.
_JPEG_SOF = {0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF}
# APP0 (JFIF) and APP14 (Adobe colour transform) are needed to draw some files.
_JPEG_KEEP_APP = {0xE0, 0xEE}


def _invalid():
    return KovoError('photo_invalid', 'This file is not a valid JPEG or PNG image')


def from_data_url(value):
    """`data:image/jpeg;base64,...` -> (bytes, content type, width, height)."""
    if not isinstance(value, str) or not value.startswith('data:image/'):
        raise KovoError('photo_invalid', 'Send the photo as a data:image/...;base64 URL')
    header, _, payload = value.partition(',')
    if ';base64' not in header:
        raise KovoError('photo_invalid', 'Send the photo as a data:image/...;base64 URL')
    if len(payload) > MAX_BYTES * 4 // 3 + 8:
        raise KovoError('photo_too_large', 'The photo is too large', max_kb=MAX_BYTES // 1024)
    try:
        raw = base64.b64decode(payload, validate=True)
    except (binascii.Error, ValueError):
        raise _invalid()
    return clean_image(raw)


def to_data_url(content_type, data):
    return f'data:{content_type};base64,' + base64.b64encode(bytes(data)).decode('ascii')


def clean_image(raw):
    if len(raw) > MAX_BYTES:
        raise KovoError('photo_too_large', 'The photo is too large', max_kb=MAX_BYTES // 1024)
    if raw.startswith(b'\xff\xd8\xff'):
        data, width, height = _clean_jpeg(raw)
        content_type = 'image/jpeg'
    elif raw.startswith(PNG_SIGNATURE):
        data, width, height = _clean_png(raw)
        content_type = 'image/png'
    else:
        raise KovoError('photo_format', 'Only JPEG and PNG photos are accepted')
    if not (MIN_SIDE <= width <= MAX_SIDE and MIN_SIDE <= height <= MAX_SIDE):
        raise KovoError('photo_dimensions', f'The photo must be between {MIN_SIDE} and {MAX_SIDE} pixels a side',
                        max_side=MAX_SIDE)
    return data, content_type, width, height


def etag_of(data):
    return hashlib.sha256(bytes(data)).hexdigest()[:16]


def _clean_jpeg(raw):
    out = bytearray(raw[:2])
    width = height = None
    i, n = 2, len(raw)
    while i < n:
        if raw[i] != 0xFF:
            raise _invalid()
        while i < n and raw[i] == 0xFF:
            i += 1
        if i >= n:
            break
        marker = raw[i]
        i += 1
        if marker == 0xDA:
            # Start of scan: the compressed picture runs to the end-of-image
            # marker. Anything after it is cut off.
            end = raw.find(b'\xff\xd9', i)
            if end < 0 or width is None:
                raise _invalid()
            out += b'\xff\xda' + raw[i:end + 2]
            return bytes(out), width, height
        if marker == 0x01 or 0xD0 <= marker <= 0xD7:
            out += bytes((0xFF, marker))
            continue
        if marker == 0xD9 or i + 2 > n:
            break
        length = int.from_bytes(raw[i:i + 2], 'big')
        if length < 2 or i + length > n:
            raise _invalid()
        segment = raw[i:i + length]
        i += length
        if marker in _JPEG_SOF and length >= 7:
            height = int.from_bytes(segment[3:5], 'big')
            width = int.from_bytes(segment[5:7], 'big')
        if (0xE0 <= marker <= 0xEF and marker not in _JPEG_KEEP_APP) or marker == 0xFE:
            continue  # metadata or comment: dropped
        out += bytes((0xFF, marker)) + segment
    raise _invalid()


def _clean_png(raw):
    out = bytearray(PNG_SIGNATURE)
    width = height = None
    i = len(PNG_SIGNATURE)
    while i + 12 <= len(raw):
        length = int.from_bytes(raw[i:i + 4], 'big')
        kind = raw[i + 4:i + 8]
        end = i + 12 + length
        if end > len(raw):
            raise _invalid()
        if zlib.crc32(raw[i + 4:i + 8 + length]) != int.from_bytes(raw[i + 8 + length:end], 'big'):
            raise _invalid()
        if kind == b'IHDR' and length >= 8:
            width = int.from_bytes(raw[i + 8:i + 12], 'big')
            height = int.from_bytes(raw[i + 12:i + 16], 'big')
        if kind in _PNG_KEEP:
            out += raw[i:end]
        i = end
        if kind == b'IEND':
            if width is None:
                raise _invalid()
            return bytes(out), width, height
    raise _invalid()
