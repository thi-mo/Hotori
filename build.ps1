# Run in "x64 Native Tools PowerShell for VS 2022"
# Needs: Git, CMake, Ninja, CUDA Toolkit, Inno Setup 7 (or 6)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

function Run($exe) {
    & $exe @args
    if ($LASTEXITCODE -ne 0) { throw "$exe failed: $args" }
}

if (-not $env:CUDA_PATH) { throw "CUDA Toolkit not found (CUDA_PATH is empty)" }

if (-not (Test-Path llama.cpp)) { Run git clone https://github.com/ggml-org/llama.cpp.git }
Set-Location llama.cpp
# Pinned commits: #35153 is the base (it conflicts with newer master), then #35154
$base = "dff27de40ad2bdef300b0b575230f7df8764b1da"
$pr35154 = "e09483ccbf39153b8b8825586cb5d0bf7006d7dc"
Run git fetch origin $base $pr35154
Run git checkout --detach $base
Run git -c user.name=build -c user.email=build@local merge --no-edit $pr35154

Run cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release `
    -DGGML_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=89 `
    -DGGML_NATIVE=OFF -DGGML_AVX2=ON -DGGML_FMA=ON -DGGML_F16C=ON `
    -DGGML_OPENMP=OFF -DLLAMA_CURL=OFF -DBUILD_SHARED_LIBS=OFF `
    "-DGGML_CUDA_FA_QUANTS=f16-f16;bf16-bf16;q4_0-q4_0;q8_0-q8_0;q4_1-q4_1"
Run cmake --build build --target llama-server
Set-Location ..

New-Item -ItemType Directory -Force dist | Out-Null
Copy-Item llama.cpp\build\bin\llama-server.exe, launcher.ps1 dist
Copy-Item web dist -Recurse -Force
Copy-Item "$env:CUDA_PATH\bin\cudart64_*.dll", "$env:CUDA_PATH\bin\cublas*64_*.dll" dist
foreach ($d in "msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll") {
    Copy-Item "$env:WINDIR\System32\$d" dist
}

# Prefer Inno Setup 7, fall back to 6
$roots = $env:ProgramFiles, "$env:LOCALAPPDATA\Programs", ${env:ProgramFiles(x86)}
$iscc = foreach ($v in 7, 6) { foreach ($r in $roots) { "$r\Inno Setup $v\ISCC.exe" } }
$iscc = $iscc | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup (ISCC.exe) not found" }
Write-Host "Using $iscc"
Run $iscc setup.iss
Write-Host "Done: Output\HotoriSetup.exe"
