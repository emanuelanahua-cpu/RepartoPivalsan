#!/usr/bin/env python3
"""Publica Reparto Pivalsan en GitHub (sin instalar gh).

Uso:
  python3 tool/publicar_github.py login          # inicia sesion (codigo para pegar en github.com/login/device)
  python3 tool/publicar_github.py push           # crea el repo publico "RepartoPivalsan", sube main y la etiqueta v1.0.0
  python3 tool/publicar_github.py push --repo OtroNombre --private
  python3 tool/publicar_github.py status         # muestra usuario, repo y estado de Actions

El token se guarda solo en ~/.config/reparto-pivalsan/token.json (permisos 600).
"""
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

CLIENT_ID = "178c6fc778ccc68e1d6a"  # app publica de GitHub CLI (device flow)
API = "https://api.github.com"
WWW = "https://github.com"
CONFIG_DIR = Path.home() / ".config" / "reparto-pivalsan"
TOKEN_FILE = CONFIG_DIR / "token.json"
ROOT = Path(__file__).resolve().parent.parent


def pedir(url, data=None, token=None, method=None, raw=False):
    headers = {
        "Accept": "application/vnd.github+json",
        "User-Agent": "reparto-pivalsan-script",
        "X-GitHub-Api-Version": "2022-11-28",
    }
    body = None
    if data is not None:
        body = json.dumps(data).encode()
        headers["Content-Type"] = "application/json"
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            text = r.read().decode()
            return r.status, (text if raw else (json.loads(text) if text else None))
    except urllib.error.HTTPError as e:
        text = e.read().decode()
        try:
            payload = json.loads(text)
        except Exception:
            payload = text
        return e.code, payload


def guardar_token(token, login):
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    TOKEN_FILE.write_text(json.dumps({"token": token, "login": login}))
    os.chmod(TOKEN_FILE, 0o600)


def cargar_token():
    if not TOKEN_FILE.exists():
        sys.exit("No hay sesion de GitHub. Ejecuta primero: python3 tool/publicar_github.py login")
    return json.loads(TOKEN_FILE.read_text())


def login():
    status, r = pedir(
        f"{WWW}/login/device/code",
        data={"client_id": CLIENT_ID, "scope": "repo workflow"},
        raw=True,
    )
    if status != 200:
        sys.exit(f"GitHub no respondio el codigo de dispositivo ({status}): {r}")
    r = json.loads(r) if isinstance(r, str) else r
    print("\n  1) Abre en tu celular:  " + r["verification_uri"])
    print("  2) Escribe este codigo:  " + r["user_code"])
    print("\nEsperando que autorices en GitHub...", flush=True)
    interval = int(r.get("interval", 5))
    expires = time.time() + int(r.get("expires_in", 900))
    while time.time() < expires:
        time.sleep(interval)
        status, t = pedir(
            f"{WWW}/login/oauth/access_token",
            data={
                "client_id": CLIENT_ID,
                "device_code": r["device_code"],
                "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
            },
            raw=True,
        )
        try:
            t = json.loads(t) if isinstance(t, str) else t
        except Exception:
            t = {}
        if status == 200 and t.get("access_token"):
            token = t["access_token"]
            st, user = pedir(f"{API}/user", token=token)
            if st != 200:
                sys.exit(f"No se pudo leer el usuario: {user}")
            guardar_token(token, user["login"])
            print(f"\nListo: sesion iniciada como {user['login']} ({user.get('name') or ''}).")
            print(f"Token guardado en {TOKEN_FILE}")
            return
        err = t.get("error")
        if err == "authorization_pending":
            continue
        if err == "slow_down":
            interval += 5
            continue
        sys.exit(f"Error de autorizacion: {err} {t.get('error_description', '')}")
    sys.exit("El codigo expiro. Vuelve a ejecutar login.")


def slugify(nombre):
    return nombre.strip().replace(" ", "-")


def push(repo, private, tag):
    info = cargar_token()
    token, login = info["token"], info["login"]
    nombre = repo or "RepartoPivalsan"

    # Comprobar si el repo existe
    st, existing = pedir(f"{API}/repos/{login}/{nombre}", token=token)
    if st == 404:
        st, created = pedir(
            f"{API}/user/repos",
            data={
                "name": nombre,
                "description": "Reparto Pivalsan: app Flutter de pedidos y reparto (Android + iOS)",
                "private": private,
                "has_issues": True,
                "auto_init": False,
            },
            token=token,
            method="POST",
        )
        if st != 201:
            sys.exit(f"No se pudo crear el repositorio ({st}): {created}")
        print(f"Repositorio creado: {created['html_url']}")
    elif st == 200:
        print(f"Repositorio existente: {existing['html_url']}")
    else:
        sys.exit(f"Error consultando el repositorio ({st}): {existing}")

    # Subir main
    remoto = f"https://github.com/{login}/{nombre}.git"
    subprocess.run(["git", "-C", str(ROOT), "remote", "remove", "origin"], capture_output=True)
    subprocess.run(["git", "-C", str(ROOT), "remote", "add", "origin", remoto], check=True)

    env = dict(os.environ)
    env["GIT_ASKPASS"] = "/bin/echo"
    env["GIT_TERMINAL_PROMPT"] = "0"
    # credential helper temporal por proceso: usuario x-access-token, password = token
    helper = '!f() { echo "username=x-access-token"; echo "password=$GH_TOKEN"; }; f'
    for ref in [f"{tag}:refs/tags/{tag}"]:
        st, tagobj = pedir(f"{API}/repos/{login}/{nombre}/git/ref/tags/{tag}", token=token)
        if st == 404:
            subprocess.run(["git", "-C", str(ROOT), "tag", "-f", tag], check=True)
        else:
            print(f"La etiqueta {tag} ya existe en GitHub; se omite.")
            ref = None
            break
    env["GH_TOKEN"] = token
    base = ["git", "-C", str(ROOT), "-c", f"credential.helper={helper}"]
    r = subprocess.run(base + ["push", "-u", "origin", "main"], env=env)
    if r.returncode != 0:
        sys.exit("Fallo el push de main")
    subprocess.run(base + ["push", "origin", "refs/tags/" + tag], env=env, check=True)

    print("\n=== Subido ===")
    print(f"Codigo:  https://github.com/{login}/{nombre}")
    print(f"Actions: https://github.com/{login}/{nombre}/actions")
    print(f"Releases: https://github.com/{login}/{nombre}/releases")
    print(f"APK directo (cuando termine la compilacion): https://github.com/{login}/{nombre}/releases/latest/download/Reparto-Pivalsan.apk")
    print(f"IPA directo (cuando termine la compilacion): https://github.com/{login}/{nombre}/releases/latest/download/RepartoPivalsan_sin_firmar.ipa")


def status(repo):
    info = cargar_token()
    token, login = info["token"], info["login"]
    nombre = repo or "RepartoPivalsan"
    st, runs = pedir(f"{API}/repos/{login}/{nombre}/actions/runs?per_page=5", token=token)
    if st != 200:
        sys.exit(f"Error ({st}): {runs}")
    print(f"https://github.com/{login}/{nombre}")
    for run in runs.get("workflow_runs", []):
        print(f"  #{run['run_number']} {run['display_title']} -> {run['status']} / {run.get('conclusion')}")
        print(f"     {run['html_url']}")


def main():
    args = sys.argv[1:]
    if not args or args[0] in ("-h", "--help"):
        print(__doc__)
        return
    cmd = args[0]
    if cmd == "login":
        login()
    elif cmd == "push":
        repo = private = None
        private = False
        tag = "v1.0.0"
        i = 1
        while i < len(args):
            if args[i] == "--repo":
                repo = args[i + 1]; i += 2
            elif args[i] == "--private":
                private = True; i += 1
            elif args[i] == "--tag":
                tag = args[i + 1]; i += 2
            else:
                sys.exit(f"Opcion desconocida: {args[i]}")
        push(repo, private, tag)
    elif cmd == "status":
        repo = args[2] if len(args) > 2 and args[1] == "--repo" else None
        status(repo)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
