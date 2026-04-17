for /D %%s in (.\*) do (
cd %%s
batch_file.bat
cd ..
)


