@echo off
rem 工时娘 APK 一键打包脚本（Windows）
rem 前置：本机已装 Node、JDK 21、Android SDK（C:\Users\Fujikon\AndroidSDK）
rem       打包工程位于 C:\Users\Fujikon\hourcat-apk（勿放 Temp，会被清理）
rem       Gradle 8.11.1 已解压到 D:\gradle-cache（用 D 盘避免 C 盘磁盘满）
rem 用法：双击本文件，或命令行执行 build-apk.bat
rem 产物：release\工时娘-v1.2-release.apk

setlocal
set SDK=C:\Users\Fujikon\AndroidSDK
set WORK=C:\Users\Fujikon\hourcat-apk
set GRADLE=D:\gradle-cache\wrapper\dists\gradle-8.11.1-all\6gcpoccneql1b0krsle0llw37\gradle-8.11.1\bin\gradle.bat
set GRADLE_USER_HOME=D:\gradle-cache

echo [1/4] 复制最新网页文件到打包工程...
cd /d %WORK%
if exist www rmdir /s /q www
mkdir www
xcopy /e /i /q "D:\MarshallWaters\d2\za\hourcat\*" www\ >nul
if exist www\.git rmdir /s /q www\.git
if exist www\.shots rmdir /s /q www\.shots
if exist www\release rmdir /s /q www\release
if exist www\node_modules rmdir /s /q www\node_modules
call npx cap sync android >nul 2>&1

echo [2/4] 构建 release APK...
cd /d %WORK%\android
call "%GRADLE%" assembleRelease -x lintVitalRelease --no-daemon
if errorlevel 1 goto :error

echo [3/4] 签名...
cd /d %WORK%
%SDK%\build-tools\34.0.0\apksigner.bat sign --ks hourcat.keystore --ks-key-alias hourcat --ks-pass pass:hourcat123 --key-pass pass:hourcat123 --out "工时娘-v1.2-release.apk" "android\app\build\outputs\apk\release\app-release-unsigned.apk"
if errorlevel 1 goto :error

echo [4/4] 复制到项目 release 目录...
copy /y "工时娘-v1.2-release.apk" "D:\MarshallWaters\d2\za\hourcat\release\" >nul

echo.
echo 完成！APK 已生成：D:\MarshallWaters\d2\za\hourcat\release\工时娘-v1.2-release.apk
goto :eof

:error
echo.
echo 打包失败，请检查上方错误信息。
exit /b 1
