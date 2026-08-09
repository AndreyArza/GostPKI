#!/usr/bin/env python3
import sys
import os
import subprocess
import base64
from flask import Flask, request, Response, send_from_directory

app = Flask(__name__)

# ========================================================
#  PATHS
# ========================================================

BASE_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CORE_DIR = os.path.join(BASE_DIR, 'core')

CONFIG_NAME_PATH = os.path.join(CORE_DIR, 'config', 'name')

def get_pki_name():
    if not os.path.exists(CONFIG_NAME_PATH):
        return 'GostPKI'
    with open(CONFIG_NAME_PATH, 'r', encoding='utf-8') as f:
        name = f.read().strip()
        return name + 'PKI'

PKI_NAME = get_pki_name()
PKI_DIR = os.path.join(CORE_DIR, PKI_NAME)
UTILS_DIR = os.path.join(CORE_DIR, 'utils')
FRONT_DIR = os.path.join(BASE_DIR, 'service', 'front')

# Run directory for temporary files
RUN_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'run')

# ========================================================
#  HELPERS
# ========================================================

def clean_run_dir():
    if not os.path.exists(RUN_DIR):
        os.makedirs(RUN_DIR)
    else:
        for f in os.listdir(RUN_DIR):
            file_path = os.path.join(RUN_DIR, f)
            try:
                if os.path.isfile(file_path):
                    os.remove(file_path)
                elif os.path.isdir(file_path):
                    os.rmdir(file_path)
            except Exception as e:
                print(f"⚠️ Could not remove {file_path}: {e}")

def run_script(script_name, *args):
    script_path = os.path.join(UTILS_DIR, script_name)
    if not os.path.exists(script_path):
        raise FileNotFoundError(f"Script not found: {script_path}")
    cmd = [script_path] + list(args)
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(f"Script failed: {result.stderr or result.stdout}")
    return result.stdout

def b64_to_pem(b64_str):
    return base64.b64decode(b64_str).decode('utf-8')

# ========================================================
#  FRONT
# ========================================================

@app.route('/')
def index():
    return send_from_directory(FRONT_DIR, 'index.html')

@app.route('/<path:path>')
def static_files(path):
    return send_from_directory(FRONT_DIR, path)

# ========================================================
#  API
# ========================================================

@app.route('/sign', methods=['POST'])
def sign():
    try:
        clean_run_dir()

        csr_b64 = request.data.decode('utf-8')
        csr_pem = b64_to_pem(csr_b64)

        temp_csr = os.path.join(RUN_DIR, 'temp.csr')
        cert_path = os.path.join(RUN_DIR, 'temp.crt')

        with open(temp_csr, 'w', encoding='utf-8') as f:
            f.write(csr_pem)

        run_script('sign_csr.sh', temp_csr, PKI_DIR)

        if not os.path.exists(cert_path):
            raise RuntimeError("Certificate file not created")

        with open(cert_path, 'r', encoding='utf-8') as f:
            cert_pem = f.read()

        return Response(cert_pem, status=200, mimetype='application/x-pem-file')

    except Exception as e:
        return Response(str(e), status=500, mimetype='text/plain')

@app.route('/revoke', methods=['POST'])
def revoke():
    try:
        clean_run_dir()

        cert_b64 = request.data.decode('utf-8')
        cert_pem = b64_to_pem(cert_b64)

        temp_cert = os.path.join(RUN_DIR, 'temp.crt')

        with open(temp_cert, 'w', encoding='utf-8') as f:
            f.write(cert_pem)

        run_script('revoke.sh', temp_cert, PKI_DIR)

        return Response("OK", status=200, mimetype='text/plain')

    except Exception as e:
        return Response(str(e), status=500, mimetype='text/plain')

@app.route('/crl', methods=['GET'])
def crl():
    try:
        crl_path = os.path.join(PKI_DIR, 'crl', 'crl.pem')
        if not os.path.exists(crl_path):
            return Response("CRL not found", status=404, mimetype='text/plain')

        with open(crl_path, 'r', encoding='utf-8') as f:
            crl_pem = f.read()

        return Response(crl_pem, status=200, mimetype='application/x-pem-file')

    except Exception as e:
        return Response(str(e), status=500, mimetype='text/plain')

# ========================================================
#  MAIN
# ========================================================

if __name__ == '__main__':
    host = '127.0.0.1'
    port = 8080

    if len(sys.argv) > 1:
        host = sys.argv[1]
    if len(sys.argv) > 2:
        try:
            port = int(sys.argv[2])
        except ValueError:
            print(f"❌ Port must be a number, got: {sys.argv[2]}")
            sys.exit(1)

    os.makedirs(RUN_DIR, exist_ok=True)

    print(f"🚀 Starting PKI service on {host}:{port}")
    print(f"📁 BASE_DIR: {BASE_DIR}")
    print(f"📁 PKI_DIR: {PKI_DIR}")
    print(f"📁 UTILS_DIR: {UTILS_DIR}")
    print(f"📁 FRONT_DIR: {FRONT_DIR}")
    print(f"📁 RUN_DIR: {RUN_DIR}")

    app.run(host=host, port=port)
