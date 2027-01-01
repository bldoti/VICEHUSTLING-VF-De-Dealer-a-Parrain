@echo off
set "SCR=%LOCALAPPDATA%\VODKA\scripts"
if not exist "%SCR%\drug_plug.luau.avant_descente" (echo Sauvegarde introuvable, rien n a ete change. & goto fin)
copy /Y "%SCR%\drug_plug.luau.avant_descente" "%SCR%\drug_plug.luau" >nul
if errorlevel 1 (echo ECHEC : ferme le jeu puis relance ce fichier. & goto fin)
if exist "%SCR%\drug_descente.luau" move /Y "%SCR%\drug_descente.luau" "%SCR%\drug_descente.luau.desactive" >nul
if exist "%SCR%\drug_dealer.luau.avant_descente" copy /Y "%SCR%\drug_dealer.luau.avant_descente" "%SCR%\drug_dealer.luau" >nul
if exist "%SCR%\drug_menu.luau.avant_descente" copy /Y "%SCR%\drug_menu.luau.avant_descente" "%SCR%\drug_menu.luau" >nul
if exist "%SCR%\lib\drug_turf.luau.avant_defense" copy /Y "%SCR%\lib\drug_turf.luau.avant_defense" "%SCR%\lib\drug_turf.luau" >nul
echo OK : les descentes ajoutees sont retirees, le mod est comme avant.
:fin
pause
