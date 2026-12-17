param(
    [Parameter(Mandatory = $true)]
    [string]$RepoUrl
)

Set-Location $PSScriptRoot

Write-Host "Инициализируем репозиторий..." -ForegroundColor Cyan
git init

git add -A

git -c user.name="MeshGrades Build" -c user.email="build@local" `
    commit -m "Initial commit: MeshGrades iOS app"

git branch -M main

git remote remove origin 2>$null
git remote add origin $RepoUrl

Write-Host "Отправляем код на GitHub..." -ForegroundColor Cyan
git push -u origin main

Write-Host ""
Write-Host "Готово! Теперь откройте вкладку Actions вашего репозитория" -ForegroundColor Green
Write-Host "и запустите workflow 'Build unsigned IPA (без сертификатов)'." -ForegroundColor Green
