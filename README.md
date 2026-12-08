# BIOS611 Final Project

## Build and read the report

Run from this directory in PowerShell:

```powershell
git clone https://github.com/We00001/BIOS611FinalProject.git
cd BIOS611FinalProject

docker build -t bios611-diabetes-final .
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/project" bios611-diabetes-final make all
```
Run from this directory in Bash:
```bash
git clone https://github.com/We00001/BIOS611FinalProject.git
cd BIOS611FinalProject

docker build -t bios611-diabetes-final .
docker run --rm --mount "type=bind,source=$(pwd),target=/project" bios611-diabetes-final make all
```
The report will be generated as report.html in the project directory.