param(
    [ValidateSet("fast", "long", "vision")][string]$Mode = "fast",
    [int]$Port = 8080
)
$ErrorActionPreference = "Stop"
$data = "$env:LOCALAPPDATA\GlimmerApp\models"
$repo = "https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B-GGUF/resolve/main"
$model = "Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf"
$draft = "dflash-Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf"
$mmproj = "mmproj-Muse-Glimmer-1.5-30B-INT4.gguf"

function Get-Model($name) {
    $dest = Join-Path $data $name
    if (Test-Path $dest) { return }
    Write-Host "$name をダウンロード中（中断しても再開できます）..."
    curl.exe -L --fail --retry 5 -C - -o "$dest.part" "$repo/$name"
    if ($LASTEXITCODE -ne 0) { throw "ダウンロードに失敗しました: $name" }
    Move-Item "$dest.part" $dest
}

try {
    New-Item -ItemType Directory -Force $data | Out-Null

    # API key: created on first run; edit this file to set your own
    $keyFile = "$env:LOCALAPPDATA\GlimmerApp\api-key.txt"
    if (-not (Test-Path $keyFile)) {
        $bytes = New-Object byte[] 32
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
        [IO.File]::WriteAllText($keyFile, -join ($bytes | ForEach-Object { $_.ToString("x2") }))
    }
    $key = "$(Get-Content $keyFile | Where-Object { $_ -and $_ -notmatch '^#' } | Select-Object -First 1)"
    if ($key -notmatch '^[A-Za-z0-9_-]{16,}$') {
        throw "APIキーは英数字、-、_ で16文字以上にしてください: $keyFile"
    }
    $free = [int](nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits -i 0)
    if ($free -lt 22000) {
        Write-Warning "VRAMの空きが $free MiB です。ゲームやブラウザを閉じてください。"
    }
    Get-Model $model
    Get-Model $draft
    if ($Mode -eq "vision") { Get-Model $mmproj }

    $ctx = @{ fast = 32768; long = 131072; vision = 32768 }[$Mode]
    $a = @(
        "-m", "`"$data\$model`"",
        "--model-draft", "`"$data\$draft`"",
        "--spec-type", "draft-dflash", "--spec-draft-n-max", "15",
        "-ngl", "999", "-ngld", "999", "-fa", "on",
        "-ctk", "q4_1", "-ctv", "q4_1",
        "--cache-type-k-swa", "f16", "--cache-type-v-swa", "f16",
        "-c", $ctx, "--parallel", "1", "--jinja",
        "--temp", "1.0", "--top-p", "0.95", "--top-k", "64",
        "--path", "`"$PSScriptRoot\web`"",
        "--api-key-file", "`"$keyFile`"",
        "--cors-origins", "localhost",
        "--host", "127.0.0.1", "--port", $Port
    )
    # Keep the vision encoder in system RAM to save VRAM
    if ($Mode -eq "vision") {
        $a += "--mmproj", "`"$data\$mmproj`"", "--no-mmproj-offload", "--image-max-tokens", "4096"
    }

    $server = Start-Process "$PSScriptRoot\llama-server.exe" -ArgumentList $a -PassThru -NoNewWindow
    $url = "http://127.0.0.1:$Port"
    while (-not $server.HasExited) {
        try { Invoke-RestMethod "$url/health" -TimeoutSec 2 | Out-Null; break }
        catch { Start-Sleep 1 }
    }
    if ($server.HasExited) { throw "サーバーが停止しました。上のログを確認してください。" }
    Start-Process msedge "--app=$url/#key=$key"
    Write-Host "起動しました: $url （このウィンドウを閉じると終了します）"
    Write-Host "APIキーの保存先: $keyFile"
    $server.WaitForExit()
}
catch {
    Write-Host $_ -ForegroundColor Red
    Read-Host "Enterキーで閉じます"
}
