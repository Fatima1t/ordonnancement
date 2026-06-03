"""Point d'entrée à la racine du projet : lance le serveur Flask dans Backend."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BACKEND = ROOT / "Backend"
sys.path.insert(0, str(BACKEND))

from app import app  # noqa: E402

if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)
