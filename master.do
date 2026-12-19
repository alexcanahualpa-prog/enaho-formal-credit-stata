* Ejecutar desde la raíz del repositorio:
* do master.do
* o: do master.do "C:/Trabajo/enaho-credit-earnings"
version 14.0
clear all
set more off
args root
if `"`root'"' != "" cd "`root'"
capture mkdir "data"
capture mkdir "data/processed"
capture mkdir "outputs"
capture log close
log using "outputs/reproduction.log", text replace
do "code/00_build.do" "data/raw" "data/processed/BASE.dta"
do "code/01_analysis.do" "data/processed/BASE.dta"
log close
