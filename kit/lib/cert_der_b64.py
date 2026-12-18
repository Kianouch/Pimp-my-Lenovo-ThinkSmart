#!/usr/bin/env python3
"""Print the base64 DER of the first signing certificate of an APK (v1, v2 or v3 scheme).
Used to whitelist a WebView provider in config_webview_packages.xml."""
import sys, base64, hashlib, logging
logging.disable(logging.CRITICAL)
try:
    from loguru import logger; logger.remove()
except Exception:
    pass
from androguard.core.apk import APK
a = APK(sys.argv[1])
ders = []
for getter in ("get_certificates_der_v3", "get_certificates_der_v2"):
    try: ders += list(getattr(a, getter)())
    except Exception: pass
if not ders:
    ders = [c.dump() for c in a.get_certificates_v1()]
der = ders[0]
sys.stderr.write("cert sha256: %s\n" % hashlib.sha256(der).hexdigest())
print(base64.b64encode(der).decode())
