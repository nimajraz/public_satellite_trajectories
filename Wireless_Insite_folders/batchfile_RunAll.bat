@echo off
for /D %%s in (.\*) do (
    if exist "%%s\Channel generation SatCom" (
        dir /b "%%s\Channel generation SatCom" | findstr . >nul
        if errorlevel 1 (
            cd "%%s"
            call batch_file.bat
            cd ..
        ) else (
            echo Skipping %%s because Channel generation SatCom folder is not empty.
        )
    ) else (
        echo Skipping %%s because Channel generation SatCom folder does not exist.
    )
)