"""Generate per-installation random credentials; never overwrite .env."""
import os
from pathlib import Path
import secrets

target = Path(__file__).resolve().parents[1] / ".env"
if target.exists():
    print(".env already exists; reusing it. No credential has been reset.")
else:
    fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w", encoding="ascii", newline="\n") as f:
        f.write(f"MYSQL_ROOT_PASSWORD={secrets.token_hex(32)}\n"
                f"IEEE_APP_PASSWORD={secrets.token_hex(32)}\nIEEE_PORT=8765\n")
    print("Generated local .env (ignored by Git). Keep it with your database volume.")
