/*
  Compara BASE reconstruida con el archivo histórico, si se conserva localmente.
  Ejemplo:
    do code/02_verify.do "data/processed/BASE.dta" "C:/Trabajo/BASE.dta"
  No subir ninguna de las dos bases ni copiar registros al log.
*/
version 14.0
clear all
set more off
args rebuilt original
if `"`rebuilt'"' == "" local rebuilt "data/processed/BASE.dta"
if `"`original'"' == "" {
    display as error "Indique la ruta de la BASE original como segundo argumento."
    exit 198
}
tempfile ref
use "`original'", clear
isid id_persona anio
assert _N == 4950 & c(k) == 44
unab vars : _all
local keys id_persona anio
local check : list vars - keys
foreach v of local check {
    rename `v' ref_`v'
}
save "`ref'"
use "`rebuilt'", clear
isid id_persona anio
assert _N == 4950 & c(k) == 44
merge 1:1 id_persona anio using "`ref'", assert(match) nogen
local count = 0
foreach v of local check {
    capture confirm numeric variable `v'
    if _rc == 0 {
        assert missing(`v') == missing(ref_`v')
        assert abs(`v' - ref_`v') <= 1e-10 * max(1,abs(ref_`v')) if !missing(`v')
    }
    else {
        assert `v' == ref_`v'
    }
    local ++count
}
assert `count' == 42
display as result "Coinciden las 4,950 filas y 44 columnas (incluidas las dos claves)."
