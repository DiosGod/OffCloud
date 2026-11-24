@echo off
REM Arranca el server de OffCloud en esta ventana (doble clic).
REM Sirve igual en desarrollo (host\) y en producción (D:\OffCloud\server\).
REM El server NO arranca solo con Windows: hay que lanzar este archivo.
title OffCloud server
cd /d "%~dp0"

if not exist "venv\Scripts\activate.bat" (
    echo No existe el entorno virtual venv\ en %CD%
    echo En produccion se crea con deploy\deploy.ps1
    pause
    exit /b 1
)

echo Activando entorno virtual...
call venv\Scripts\activate.bat

echo.
echo Iniciando OffCloud server en 0.0.0.0:8000 ...
echo (Cierra esta ventana o pulsa Ctrl+C para detenerlo)
echo.

python -m uvicorn app.main:app --host 0.0.0.0 --port 8000

REM Si el server termina o crashea (p. ej. el vigilante lo para porque el
REM disco de datos no está), la ventana se queda abierta para ver el motivo.
pause
