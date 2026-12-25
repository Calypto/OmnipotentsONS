@echo off
:: Builds LinkGoliathTex.utx, the Link Goliath's textures, from the .tga files in this folder.
:: LinkVehiclesOmni needs it, so run this first when a texture changed, then the package's build.bat.
:: Set USE_2X to 1 to use the 2048 body skins (the _2x files) instead of the 1024 ones.
setlocal
set USE_2X=0

set NAME=LinkGoliathTex
set SRC=%~dp0
set STAGE=%TEMP%\%NAME%_build
set OUT=..\Textures\%NAME%

if not exist "%SRC%..\..\System\ucc.exe" (
	echo FAILED: put the LinkVehiclesOmni folder in the UT2004 folder first, ucc.exe was not found.
	exit /b 1
)

if exist "%STAGE%\" rmdir /S /Q "%STAGE%"
mkdir "%STAGE%\dxt1" "%STAGE%\dxt5" || exit /b 1

:: ucc names each texture after its file
set X=
if "%USE_2X%"=="1" set X=_2x
for %%C in (Red Blue) do copy "%SRC%LinkGoliathBody%%C%X%.tga" "%STAGE%\dxt1\LinkGoliathBody%%C.tga" >NUL || goto fail
for %%I in (0 1 2 3) do copy "%SRC%LinkGoliathGlow%%I.tga" "%STAGE%\dxt1\" >NUL || goto fail
copy "%SRC%LinkGoliathAccentMask.tga" "%STAGE%\dxt5\" >NUL || goto fail

pushd "%SRC%..\..\System"
if exist %OUT%.utx del %OUT%.utx
if exist %OUT%.utx goto locked
:: opaque textures first, then the mask is added to the same package because it needs DXT5 for its alpha
.\ucc pkg import Texture %OUT% "%STAGE%\dxt1" DXT=1
.\ucc pkg insert Texture %OUT% "%STAGE%\dxt5\*.tga" DXT=5 ALPHATEXTURE=1
if not exist %OUT%.utx goto locked
:: Generate compressed file for redirects
.\ucc compress %OUT%.utx
if not exist "%SRC%..\Built\" mkdir "%SRC%..\Built"
copy %OUT%.utx "%SRC%..\Built\" >NUL
copy %OUT%.utx.uz2 "%SRC%..\Built\" >NUL
popd
rmdir /S /Q "%STAGE%"
exit /b 0

:locked
popd
echo FAILED: %NAME%.utx could not be written. Is the game or the editor running?
:fail
rmdir /S /Q "%STAGE%"
exit /b 1
