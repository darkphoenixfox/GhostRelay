@echo off
setlocal
cd /d "%~dp0..\.."
if not exist temp\ds-cpp\SConstruct git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git temp\ds-cpp || exit /b 1
if not exist temp\ds-tools\SCons python -m pip install --target temp\ds-tools scons==4.11.1 || exit /b 1
set PYTHONPATH=%CD%\temp\ds-tools
pushd temp\ds-cpp
python -m SCons platform=windows target=template_release build_profile=../../native/dualsense/profile.json -j6 || exit /b 1
popd
if not defined VCToolsInstallDir call "%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cl /nologo /std:c++17 /EHsc native\dualsense\test_reports.cpp /Fotemp\test_reports.obj /Fetemp\test_reports.exe || exit /b 1
temp\test_reports.exe || exit /b 1
cl /nologo /DTYPED_METHOD_BIND /DNDEBUG /MT /O2 /std:c++17 /EHsc /LD /Itemp\ds-cpp\include /Itemp\ds-cpp\gen\include /Itemp\ds-cpp\gdextension native\dualsense\feedback.cpp /Fotemp\feedback.obj temp\ds-cpp\bin\libgodot-cpp.windows.template_release.x86_64.lib hid.lib setupapi.lib /link /OUT:addons\dualsense\relay_feedback.dll /IMPLIB:temp\feedback.lib
