@echo off
rem 工时娘 APK 一键打包脚本（Windows）
rem 前置：本机已装 Node、JDK 21、Android SDK（C:\Users\Fujikon\AndroidSDK）
rem 用法：双击本文件，或命令行执行 build-apk.bat
rem 产物：release\工时娘-v1.0-release.apk

setlocal
set SDK=C:\Users\Fujikon\AndroidSDK
set WORK=C:\Users\Fujikon\AppData\Local\Temp\hourcat-apk

echo [1/5] 复制最新网页文件到打包工程...
cd /d %WORK%
if exist www rmdir /s /q www
mkdir www
xcopy /e /i /q "D:\MarshallWaters\d2\za\hourcat\*" www\ >nul
if exist www\.git rmdir /s /q www\.git
if exist www\.shots rmdir /s /q www\.shots
if exist www\release rmdir /s /q www\release

echo [2/5] 同步到 Android 工程...
call npx cap sync android >nul 2>&1

echo [3/5] 构建 release APK...
cd /d %WORK%\android
call gradlew assembleRelease -x lintVitalRelease --no-daemon
if errorlevel 1 goto :error

echo [4/5] 签名...
cd /d %WORK%
%SDK%\build-tools\34.0.0\apksigner.bat sign --ks hourcat.keystore --ks-key-alias hourcat --ks-pass pass:hourcat123 --key-pass pass:hourcat123 --out "工时娘-v1.0-release.apk" "android\app\build\outputs\apk\release\app-release-unsigned.apk"
if errorlevel 1 goto :error

echo [5/5] 复制到项目 release 目录...
copy /y "工时娘-v1.0-release.apk" "D:\MarshallWaters\d2\za\hourcat\release\" >nul

echo.
echo 完成！APK 已生成：D:\MarshallWaters\d2\za\hourcat\release\工时娘-v1.0-release.apk
goto :eof

:error
echo.
echo 打包失败，请检查上方错误信息。
exit /b 1
