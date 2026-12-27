"""Run before XcodeGen. Keep credential values out of diagnostics."""
import json
import os
from pathlib import Path
import sys

FIELDS = {
    "capiAppKey": "RK_CAPI_APP_KEY",
    "capiHmacKey": "RK_CAPI_HMAC_KEY",
    "capiAesKey": "RK_CAPI_AES_KEY",
    "authorSecret": "RK_AUTHOR_SECRET",
}
ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "ios-spike/NativeConfig.generated.swift"


def generate():
    OUTPUT.unlink(missing_ok=True)
    source = ROOT / ".local/NativeConfig.json"
    if os.environ.get("CI") or os.environ.get("GITHUB_ACTIONS"):
        config = os.environ
    else:
        config = json.loads(source.read_text(encoding="utf-8")) if source.exists() else {}

    lines = []
    for field, key in FIELDS.items():
        value = config.get(key)
        if not isinstance(value, str) or not value.strip():
            continue
        # Swift scalar escapes also prevent interpolation and multiline injection.
        value.encode("utf-8")
        literal = "".join(f"\\u{{{ord(char):x}}}" for char in value)
        lines.append(f'    static let {field}: String = "{literal}"\n')

    missing = len(FIELDS) - len(lines)
    if missing:
        sys.exit(f"NativeConfig: {missing} missing required setting(s). See docs/NativeConfig.md.")

    with OUTPUT.open("x", encoding="utf-8") as swift:
        swift.write("extension NativeConfig {\n")
        swift.writelines(lines)
        swift.write("}\n")


if __name__ == "__main__":
    try:
        os.umask(0o077)
        generate()
    except Exception:
        sys.exit("NativeConfig generation failed. Check input format and file permissions.")
