@echo off
setlocal
cd /d "%~dp0"
set "DEST=%LOCALAPPDATA%\VODKA\plugins"
if not exist "%DEST%" (echo Dossier introuvable : "%DEST%" & echo Installe d'abord VISE et VICEHUSTLING VF 2.0. & goto fin)
if not exist drug-inv.asi (echo drug-inv.asi manque dans ce dossier : decompresse tout le zip. & goto fin)
if exist "%DEST%\drug-inv.asi" copy /Y "%DEST%\drug-inv.asi" "%DEST%\drug-inv.asi.ancien" >nul
copy /Y drug-inv.asi "%DEST%\drug-inv.asi" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie : ferme le jeu puis relance ce fichier. & goto fin)
echo.
set "SCR=%LOCALAPPDATA%\VODKA\scripts"
if exist "%SCR%\drug_dropoff.luau" copy /Y "%SCR%\drug_dropoff.luau" "%SCR%\drug_dropoff.luau.ancien" >nul
copy /Y drug_dropoff.luau "%SCR%\drug_dropoff.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie du script d'argent. & goto fin)
if not exist "%SCR%\drug_plug.luau.avant_descente" copy /Y "%SCR%\drug_plug.luau" "%SCR%\drug_plug.luau.avant_descente" >nul
copy /Y drug_plug.luau "%SCR%\drug_plug.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie de drug_plug. & goto fin)
copy /Y drug_descente.luau "%SCR%\drug_descente.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie de drug_descente. & goto fin)
if not exist "%SCR%\drug_dealer.luau.avant_descente" copy /Y "%SCR%\drug_dealer.luau" "%SCR%\drug_dealer.luau.avant_descente" >nul
copy /Y drug_dealer.luau "%SCR%\drug_dealer.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie de drug_dealer. & goto fin)
if not exist "%SCR%\drug_menu.luau.avant_descente" copy /Y "%SCR%\drug_menu.luau" "%SCR%\drug_menu.luau.avant_descente" >nul
copy /Y drug_menu.luau "%SCR%\drug_menu.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie de drug_menu. & goto fin)
if not exist "%SCR%\lib\drug_turf.luau.avant_defense" copy /Y "%SCR%\lib\drug_turf.luau" "%SCR%\lib\drug_turf.luau.avant_defense" >nul
copy /Y lib\drug_turf.luau "%SCR%\lib\drug_turf.luau" >nul
if errorlevel 1 (echo. & echo ECHEC de la copie de drug_turf. & goto fin)
echo OK : De Dealer a Parrain 1.4 installe (gerants, dossier de police, mandat, descentes, gangs). Tu peux lancer le jeu.
:fin
echo.
pause
