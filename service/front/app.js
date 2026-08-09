/**
 * app.js — frontend logic for PKI Web Interface
 * All endpoints use relative paths (same host/port)
 */

// ================ DOM refs ================

// Sign section
const signTextarea = document.getElementById('signTextarea');
const signFileBtn = document.getElementById('signFileBtn');
const signBtn = document.getElementById('signBtn');
const signStatus = document.getElementById('signStatus');

// Revoke section
const revokeTextarea = document.getElementById('revokeTextarea');
const revokeFileBtn = document.getElementById('revokeFileBtn');
const revokeBtn = document.getElementById('revokeBtn');
const revokeStatus = document.getElementById('revokeStatus');

// CRL section
const crlBtn = document.getElementById('crlBtn');
const crlStatus = document.getElementById('crlStatus');

// ================ Utilities ================

function setStatus(el, message, type = 'info') {
  el.textContent = message;
  el.className = 'status';
  if (type) el.classList.add(type);
}

function readFileAsText(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = (e) => resolve(e.target.result);
    reader.onerror = (e) => reject(e.target.error);
    reader.readAsText(file);
  });
}

function downloadFile(content, filename, contentType = 'application/x-pem-file') {
  const blob = new Blob([content], { type: contentType });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

async function sendRequest(url, body, statusEl, successMessage, downloadFilename) {
  setStatus(statusEl, '⏳ Sending...', 'info');
  try {
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'Content-Type': 'text/plain',
      },
      body: body,
    });

    const text = await response.text();

    if (!response.ok) {
      setStatus(statusEl, `❌ Error (${response.status}): ${text}`, 'error');
      return;
    }

    if (downloadFilename) {
      downloadFile(text, downloadFilename);
      setStatus(statusEl, `✅ ${successMessage} (downloaded)`, 'success');
    } else {
      setStatus(statusEl, `✅ ${successMessage}: ${text}`, 'success');
    }
  } catch (err) {
    setStatus(statusEl, `❌ Network error: ${err.message}`, 'error');
  }
}

// ================ File input handlers ================

// — Sign: Open File
signFileBtn.addEventListener('click', async () => {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = '.csr,.pem,.txt';
  input.onchange = async (e) => {
    const file = e.target.files[0];
    if (!file) return;
    try {
      const text = await readFileAsText(file);
      signTextarea.value = text;
      setStatus(signStatus, `📄 Loaded: ${file.name}`, 'info');
    } catch (err) {
      setStatus(signStatus, `❌ Failed to read file: ${err.message}`, 'error');
    }
  };
  input.click();
});

// — Revoke: Open File
revokeFileBtn.addEventListener('click', async () => {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = '.crt,.pem,.txt';
  input.onchange = async (e) => {
    const file = e.target.files[0];
    if (!file) return;
    try {
      const text = await readFileAsText(file);
      revokeTextarea.value = text;
      setStatus(revokeStatus, `📄 Loaded: ${file.name}`, 'info');
    } catch (err) {
      setStatus(revokeStatus, `❌ Failed to read file: ${err.message}`, 'error');
    }
  };
  input.click();
});

// ================ Action handlers ================

// — Sign CSR
signBtn.addEventListener('click', async () => {
  const csr = signTextarea.value.trim();
  if (!csr) {
    setStatus(signStatus, '❌ Please paste a CSR or load a file', 'error');
    return;
  }

  // Base64 encode the PEM content
  const base64 = btoa(csr);
  await sendRequest(
    '/sign',
    base64,
    signStatus,
    'Certificate signed',
    'signed.crt'
  );
});

// — Revoke Certificate
revokeBtn.addEventListener('click', async () => {
  const cert = revokeTextarea.value.trim();
  if (!cert) {
    setStatus(revokeStatus, '❌ Please paste a certificate or load a file', 'error');
    return;
  }

  const base64 = btoa(cert);
  await sendRequest(
    '/revoke',
    base64,
    revokeStatus,
    'Certificate revoked'
    // no download — returns plain "OK"
  );
});

// — Get CRL
crlBtn.addEventListener('click', async () => {
  setStatus(crlStatus, '⏳ Fetching CRL...', 'info');
  try {
    const response = await fetch('/crl', {
      method: 'GET',
    });

    const text = await response.text();

    if (!response.ok) {
      setStatus(crlStatus, `❌ Error (${response.status}): ${text}`, 'error');
      return;
    }

    downloadFile(text, 'crl.pem');
    setStatus(crlStatus, '✅ CRL downloaded', 'success');
  } catch (err) {
    setStatus(crlStatus, `❌ Network error: ${err.message}`, 'error');
  }
});