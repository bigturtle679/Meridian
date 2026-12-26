[CmdletBinding()]
param([switch]$Setup)

$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$python = Join-Path $project '.venv-local\Scripts\python.exe'
$logs = Join-Path $project 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null

if ($Setup) {
    Push-Location $project
    try {
        if (!(Test-Path $python)) {
            # Use x64 wheels on both Intel/AMD and Windows on ARM.
            uv venv --managed-python --python 3.12-windows-x86_64-none .venv-local
            if ($LASTEXITCODE) { throw 'Could not create the Python environment.' }
        }
        uv pip install --python $python -r requirements.txt -r api/requirements.txt
        if ($LASTEXITCODE) { throw 'Python dependency installation failed.' }
        npm.cmd ci --prefix frontend
        if ($LASTEXITCODE) { throw 'Frontend dependency installation failed.' }
        if (!(Test-Path .env)) { Copy-Item .env.example .env }
        Write-Host 'Setup complete. Check .env before starting Meridian.'
    } finally {
        Pop-Location
    }
    return
}

if (!(Test-Path $python) -or !(Test-Path "$project\frontend\node_modules\next\dist\bin\next") -or !(Test-Path "$project\.env")) {
    throw 'Run Start-Meridian.ps1 -Setup and configure .env first.'
}
function Test-MeridianPort([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $client.Connect('127.0.0.1', $Port)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

if (!(Test-MeridianPort 5432)) {
    throw 'Start the local PostgreSQL service on port 5432 first.'
}
if (!(Test-MeridianPort 8000)) {
    Start-Process -WindowStyle Hidden -FilePath $python -WorkingDirectory $project `
        -ArgumentList '-X utf8 -m uvicorn api.main:app --host 127.0.0.1 --port 8000' `
        -RedirectStandardOutput "$logs\local-api.log" -RedirectStandardError "$logs\local-api-error.log"
}
if (!(Test-MeridianPort 3000)) {
    Start-Process -WindowStyle Hidden -FilePath (Get-Command node.exe).Source -WorkingDirectory "$project\frontend" `
        -ArgumentList 'node_modules/next/dist/bin/next dev -H 127.0.0.1 -p 3000' `
        -RedirectStandardOutput "$logs\local-ui.log" -RedirectStandardError "$logs\local-ui-error.log"
}
& $python -X utf8 "$project\scripts\verify_startup.py"
if ($LASTEXITCODE -ne 0) { throw "Check the logs in $logs" }
$health = Invoke-RestMethod 'http://127.0.0.1:8000/api/health/ping'
if ($health.db -ne 'connected') { throw 'API cannot connect to PostgreSQL.' }
Write-Host 'Dashboard http://localhost:3000   API http://localhost:8000/docs'
