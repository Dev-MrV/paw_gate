# ──────────────────────────────────────────────────────────────────────────────
# run_server.ps1  –  Paws Gate AI Backend Launcher
# Run from project root: .\run_server.ps1
# ──────────────────────────────────────────────────────────────────────────────

# Suppress noisy TensorFlow oneDNN info logs
$env:TF_ENABLE_ONEDNN_OPTS = "0"
$env:TF_CPP_MIN_LOG_LEVEL  = "2"       # 0=DEBUG 1=INFO 2=WARNING 3=ERROR

$venvPython = Join-Path $PSScriptRoot ".venv\Scripts\python.exe"
$appScript  = Join-Path $PSScriptRoot "dog_model\app.py"

if (-not (Test-Path $venvPython)) {
    Write-Error "Virtual environment not found at: $venvPython"
    Write-Host  "Run: python -m venv .venv && .\.venv\Scripts\pip install -r dog_model/requirements.txt"
    exit 1
}

if (-not (Test-Path $appScript)) {
    Write-Error "FastAPI server script not found at: $appScript"
    exit 1
}

Write-Host ""
Write-Host "  🐾  Paws Gate AI Backend" -ForegroundColor Cyan
Write-Host "  Python : $venvPython" -ForegroundColor DarkGray
Write-Host "  Script : $appScript"  -ForegroundColor DarkGray
Write-Host "  URL    : http://127.0.0.1:8000" -ForegroundColor Green
Write-Host "  Docs   : http://127.0.0.1:8000/docs" -ForegroundColor Green
Write-Host ""

& $venvPython -m uvicorn dog_model.app:app --host 0.0.0.0 --port 8000 --app-dir $PSScriptRoot
