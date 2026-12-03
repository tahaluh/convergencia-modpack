@echo off
title Convergencia - Instalar e jogar
pushd "%~dp0"
if not exist "%~dp0jogo\convergencia\instalar-e-jogar.ps1" (
  echo Extraia o ZIP inteiro antes de abrir JOGAR.bat.
  echo Mantenha JOGAR.bat e a pasta jogo juntos.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0jogo\convergencia\instalar-e-jogar.ps1"
if errorlevel 1 (
  echo.
  echo A instalacao nao terminou. Confira a mensagem acima.
  echo O registro fica em jogo\convergencia\instalacao.log.
  pause
)
popd
