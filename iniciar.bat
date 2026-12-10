@echo off
setlocal EnableExtensions
title Agenda Saude - iniciar
cd /d "%~dp0"

echo ==============================================
echo   Agenda Saude - iniciando backend e frontend
echo ==============================================
echo.

rem ---------- Java ----------
where java >nul 2>nul
if errorlevel 1 (
    for /d %%J in ("%ProgramFiles%\Eclipse Adoptium\jdk-21*") do set "JAVA_HOME=%%J"
)
if not defined JAVA_HOME (
    where java >nul 2>nul
    if errorlevel 1 (
        echo [ERRO] Java 21 nao encontrado. Instale o JDK 21 e rode de novo.
        goto :falha
    )
)

rem ---------- Node ----------
where npm >nul 2>nul
if errorlevel 1 (
    if exist "%ProgramFiles%\nodejs\npm.cmd" (
        set "PATH=%ProgramFiles%\nodejs;%PATH%"
    ) else (
        echo [ERRO] Node.js nao encontrado. Instale o Node 20 ou superior e rode de novo.
        goto :falha
    )
)

rem ---------- Senha do banco ----------
rem Para nao digitar toda vez, grave uma vez:  setx DB_PASSWORD "sua-senha"
if not defined DB_PASSWORD (
    echo A senha do PostgreSQL nao esta gravada em DB_PASSWORD.
    set /p "DB_PASSWORD=Digite a senha do usuario postgres: "
)
if not defined DB_PASSWORD (
    echo [ERRO] Senha nao informada.
    goto :falha
)
if not defined DB_USER set "DB_USER=postgres"
if not defined DB_PORT set "DB_PORT=5432"
if not defined DB_URL set "DB_URL=jdbc:postgresql://localhost:%DB_PORT%/agenda"

rem ---------- Banco "agenda" (cria se nao existir) ----------
set "PSQL="
for /d %%P in ("%ProgramFiles%\PostgreSQL\*") do if exist "%%P\bin\psql.exe" set "PSQL=%%P\bin\psql.exe"
if not defined PSQL (
    echo [AVISO] psql nao encontrado; nao foi possivel conferir o banco "agenda".
    goto :dependencias
)
set "PGPASSWORD=%DB_PASSWORD%"
"%PSQL%" -U %DB_USER% -h localhost -p %DB_PORT% -w -tAc "select 1" postgres >nul 2>nul
if errorlevel 1 (
    echo [ERRO] Nao consegui conectar no PostgreSQL em localhost:%DB_PORT% com o usuario %DB_USER%.
    echo        Confira se o servico esta rodando e se a senha esta correta.
    set "PGPASSWORD="
    goto :falha
)
"%PSQL%" -U %DB_USER% -h localhost -p %DB_PORT% -w -tAc "select 1 from pg_database where datname='agenda'" postgres | findstr 1 >nul
if errorlevel 1 (
    echo Criando o banco "agenda"...
    "%PSQL%" -U %DB_USER% -h localhost -p %DB_PORT% -w -c "CREATE DATABASE agenda" postgres
)
set "PGPASSWORD="

:dependencias
rem ---------- Dependencias do frontend ----------
if not exist "frontend\node_modules" (
    echo Instalando dependencias do frontend, aguarde...
    pushd frontend
    call npm install --no-fund --no-audit
    if errorlevel 1 (
        popd
        echo [ERRO] Falha no npm install.
        goto :falha
    )
    popd
)

rem ---------- Portas ocupadas ----------
netstat -ano | findstr /r /c:":8080 .*LISTENING" >nul
if not errorlevel 1 echo [AVISO] A porta 8080 ja esta em uso. Feche o backend antigo, senao o novo nao sobe.
netstat -ano | findstr /r /c:":5173 .*LISTENING" >nul
if not errorlevel 1 echo [AVISO] A porta 5173 ja esta em uso. O frontend pode abrir em outra porta.

rem ---------- Sobe os dois, cada um em sua janela ----------
echo.
echo Abrindo o backend (porta 8080) e o frontend (porta 5173)...
start "Agenda - backend" /d "%~dp0backend" cmd /k ""%~dp0backend\mvnw.cmd" -q spring-boot:run"
start "Agenda - frontend" /d "%~dp0frontend" cmd /k npm run dev

rem ---------- Espera o backend responder e abre o navegador ----------
echo Aguardando o backend ficar pronto (a primeira vez demora mais)...
powershell -NoProfile -Command "for ($i = 0; $i -lt 90; $i++) { try { $c = New-Object Net.Sockets.TcpClient; $c.Connect('localhost', 8080); $c.Close(); exit 0 } catch { Start-Sleep -Seconds 2 } }; exit 1" >nul 2>nul
if not errorlevel 1 goto :pronto
echo [AVISO] O backend ainda nao respondeu. Veja a janela "Agenda - backend".
goto :abrir

:pronto
echo Backend no ar.
:abrir
start "" "http://localhost:5173"
echo.
echo Site:   http://localhost:5173
echo Portal: http://localhost:5173/portal
echo.
echo Para encerrar, feche as janelas "Agenda - backend" e "Agenda - frontend".
echo.
pause
exit /b 0

:falha
echo.
pause
exit /b 1
