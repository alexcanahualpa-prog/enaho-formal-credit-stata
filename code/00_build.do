/*
  ENAHO 2024–2025 — reconstrucción de BASE.dta
  Ejecutar desde la raíz del proyecto:
      do code/00_build.do
  o especificar las rutas de los insumos y del archivo de salida:
      do code/00_build.do "data/raw" "data/processed/BASE.dta"

  Solo utiliza Stata. Los cuatro módulos deben estar descomprimidos.
  La receta reproduce la base histórica; no modifica sus criterios estadísticos.
*/
version 14.0
clear all
set more off
args raw outfile
if `"`raw'"' == "" local raw "data/raw"
if `"`outfile'"' == "" {
    capture mkdir "data"
    capture mkdir "data/processed"
    local outfile "data/processed/BASE.dta"
}

local hh conglome vivienda hogar
local person `hh' codperso
tempfile hogares y2024 y2025

* 1. Contar los miembros del hogar de 2024 en el módulo 200 completo.
* La definición histórica es p204 == 1 (no el indicador de residencia habitual).
use `person' p204 p208a using "`raw'/966-Modulo02/enaho01-2024-200.dta", clear
isid `person'
generate byte miembro = p204 == 1
generate byte menor = miembro & inrange(p208a, 0, 17)
generate byte mayor60 = miembro & p208a >= 60 & !missing(p208a)
collapse (sum) tam_hogar_2024=miembro menores_2024=menor mayores60_2024=mayor60, by(`hh')
isid `hh'
save "`hogares'"

* 2. Enlazar módulos 200 y 500 dentro de cada año.
* p301a (educación) también está incorporado en el módulo 500.
foreach y in 2024 2025 {
    if `y' == 2024 {
        local disco 966
    }
    else {
        local disco 1031
    }

    use `person' p201p p215 p216 p207 p208a ///
        using "`raw'/`disco'-Modulo02/enaho01-`y'-200.dta", clear
    isid `person'

    if `y' == 2024 {
        merge m:1 `hh' using "`hogares'", assert(match) nogen
    }

    merge 1:1 `person' using "`raw'/`disco'-Modulo05/enaho01a-`y'-500.dta", ///
        keepusing(mes ubigeo dominio estrato p507 p506r4 p530a d530a i530a p558e1_9 p301a) ///
        assert(master match) keep(match) nogen

    assert !missing(p201p)
    isid conglome vivienda p201p
    quietly count
    display as text "Módulos enlazados en `y': " as result r(N)
    if `y' == 2024 {
        assert _N == 85992
    }
    else {
        assert _N == 84853
    }

    * Mes viene como texto de dos dígitos en los módulos.
    destring mes, replace
    rename p506r4 ciiu4

    * Sufijos temporales; conglome, vivienda y p201p son las claves interanuales.
    foreach v in hogar codperso mes ubigeo dominio estrato p215 p216 p207 p208a ///
        p507 ciiu4 p530a d530a i530a p558e1_9 p301a {
        rename `v' `v'`y'
    }
    if `y' == 2024 {
        save "`y2024'"
    }
    else {
        save "`y2025'"
    }
}

* 3. Construir el enlace longitudinal sin asumir que hogar y codperso no cambian.
use "`y2024'", clear
merge 1:1 conglome vivienda p201p using "`y2025'", keep(match) nogen
assert _N == 21430
display as text "Coincidencias de vivienda y código de panel: " as result _N

* Debe ser una persona ya existente en 2024, del mismo sexo y con edad compatible.
keep if p2152025 == real(codperso2024) & !missing(p2152025)
assert _N == 21300
keep if p2162025 == 0
assert _N == 21292
keep if p2072024 == p2072025 & !missing(p2072024,p2072025)
assert _N == 21288
keep if inrange(p208a2025 - p208a2024, 0, 2)
assert _N == 20830

* Universo del ensayo: adultos, ocupación principal 1/2, actividad no agropecuaria.
keep if inrange(p208a2024,18,98) & inrange(p208a2025,18,98)
assert _N == 18733
keep if inlist(p5072024,1,2) & inlist(p5072025,1,2)
assert _N == 5198
keep if ciiu42024 >= 500 & ciiu42025 >= 500 & !missing(ciiu42024,ciiu42025)
assert _N == 2475

* La base histórica conserva imputados, pero exige la ganancia i530a positiva.
keep if i530a2024 > 0 & i530a2025 > 0 & !missing(i530a2024,i530a2025)
keep if inlist(p558e1_92024,0,9) & inlist(p558e1_92025,0,9)
assert _N == 2475

* La numeración histórica es lexicográfica por p201p; no se publica dicho código.
isid p201p, sort
generate long id_persona = _n

* 4. Ingresos y préstamo. Factor IPC de la instantánea de referencia.
* INEI, enero de 2026, cuadro 4: promedio de los 12 índices nacionales.
* Sumas mensuales 2024 = 1365.2992; 2025 = 1385.4155.
* Se mantiene el factor de precisión completa de BASE.dta (difiere del
* cociente de sumas decimales únicamente en el último bit de coma flotante).
foreach y in 2024 2025 {
    generate byte credito`y' = p558e1_9`y' == 9
    generate byte imputada`y' = missing(d530a`y')
    generate double ganancia_mes`y' = d530a`y'/12
    generate double ganancia_mes_imp`y' = i530a`y'/12
    generate double factor_precios_2025_`y' = cond(`y'==2024,1.0147339865137253,1)
    generate double ganancia_real`y' = ganancia_mes`y' * factor_precios_2025_`y'
    generate double ganancia_real_imp`y' = ganancia_mes_imp`y' * factor_precios_2025_`y'
}

generate double ganancia_base = ganancia_real2024
generate double ganancia_base_imp = ganancia_real_imp2024
generate byte sin_imp_ambos = imputada2024 == 0 & imputada2025 == 0
generate byte tratado = credito2025 if credito2024 == 0
generate byte muestra_principal = sin_imp_ambos == 1 & credito2024 == 0

* 5. Covariables iniciales (2024).
generate double edad_2024 = p208a2024
generate double sexo_2024 = p2072024
generate double ocupacion_2024 = p5072024
generate long ciiu_2024 = ciiu42024
clonevar ubigeo_2024 = ubigeo2024
generate double dominio_2024 = dominio2024
generate double estrato_2024 = estrato2024

generate int p301a_2024 = cond(missing(p301a2024),99,p301a2024)
generate byte educ_2024 = .
replace educ_2024 = 1 if inlist(p301a_2024,1,2,3,4,12)
replace educ_2024 = 2 if inlist(p301a_2024,5,6)
replace educ_2024 = 3 if inlist(p301a_2024,7,8)
replace educ_2024 = 4 if inlist(p301a_2024,9,10,11)

generate int division = floor(ciiu_2024/100)
generate byte rama_2024 = 6
replace rama_2024 = 1 if inrange(division,10,33)
replace rama_2024 = 2 if inrange(division,41,43)
replace rama_2024 = 3 if inrange(division,45,47)
replace rama_2024 = 4 if inrange(division,49,53)
replace rama_2024 = 5 if inrange(division,55,56)

generate byte muestra_ajustada = muestra_principal == 1 & ///
    !missing(ganancia_base, edad_2024, sexo_2024, ocupacion_2024, educ_2024, ///
             tam_hogar_2024, menores_2024, mayores60_2024, rama_2024, dominio_2024, estrato_2024)

quietly count if sin_imp_ambos
assert r(N) == 2317
quietly count if muestra_principal
assert r(N) == 1907
quietly count if muestra_ajustada
assert r(N) == 1903
quietly count if muestra_ajustada & tratado == 1
assert r(N) == 180
quietly count if muestra_ajustada & tratado == 0
assert r(N) == 1723

* 6. Dar formato largo a la base: una fila por persona y año.
* Guardar explícitamente las dos rondas evita colisiones de nombres de stubs.
local comunes id_persona conglome vivienda tratado muestra_principal muestra_ajustada ///
    ganancia_base ganancia_base_imp sin_imp_ambos edad_2024 sexo_2024 ocupacion_2024 ciiu_2024 ///
    ubigeo_2024 dominio_2024 estrato_2024 p301a_2024 educ_2024 tam_hogar_2024 ///
    menores_2024 mayores60_2024 rama_2024
local rondas mes credito ganancia_real ganancia_real_imp ganancia_mes ganancia_mes_imp ///
    imputada p530a d530a i530a p558e1_9 p208a p207 p507 ciiu4 ubigeo dominio estrato hogar codperso
tempfile ronda24 ronda25
foreach y in 2024 2025 {
    preserve
        local seleccion
        foreach v of local rondas {
            local seleccion `seleccion' `v'`y'
        }
        keep `comunes' `seleccion' factor_precios_2025_`y'
        foreach v of local rondas {
            rename `v'`y' `v'
        }
        rename factor_precios_2025_`y' factor_precios_2025
        generate int anio = `y'
        if `y' == 2024 {
            save "`ronda24'"
        }
        else {
            save "`ronda25'"
        }
    restore
}
use "`ronda24'", clear
append using "`ronda25'"
isid id_persona anio, sort
assert _N == 4950
bysort id_persona (anio): assert _N == 2 & anio[1] == 2024 & anio[2] == 2025

* El mismo orden que la BASE.dta histórica.
order id_persona anio mes credito tratado muestra_principal muestra_ajustada ///
    ganancia_real ganancia_base ganancia_real_imp ganancia_base_imp ganancia_mes ganancia_mes_imp ///
    sin_imp_ambos imputada p530a d530a i530a p558e1_9 p208a p207 p507 ciiu4 ///
    ubigeo dominio estrato conglome vivienda hogar codperso factor_precios_2025 ///
    edad_2024 sexo_2024 ocupacion_2024 ciiu_2024 ubigeo_2024 dominio_2024 estrato_2024 ///
    p301a_2024 educ_2024 tam_hogar_2024 menores_2024 mayores60_2024 rama_2024
assert c(k) == 44

* 7. Etiquetas y guardado.
label define en_credito 0 "Sin préstamo reportado" 1 "Con préstamo formal reportado", replace
label values credito en_credito
label define en_sin_imp_ambos 0 "Imputación en alguna ronda" 1 "Monto sin imputar en ambas rondas", replace
label values sin_imp_ambos en_sin_imp_ambos
label define en_imputada 0 "Monto disponible antes de imputar" 1 "Monto recuperado por imputación", replace
label values imputada en_imputada
label define en_p207 1 "Hombre" 2 "Mujer", replace
label values p207 en_p207
label define en_p507 1 "Empleador o patrono" 2 "Trabajador independiente", replace
label values p507 en_p507
label define en_tratado 0 "Sin préstamo reportado en 2024 y 2025" 1 "Préstamo reportado en 2025, sin reporte en 2024", replace
label values tratado en_tratado
label define en_muestra_principal 0 "No" 1 "Sí", replace
label values muestra_principal en_muestra_principal
label define en_muestra_ajustada 0 "No" 1 "Sí", replace
label values muestra_ajustada en_muestra_ajustada
label define en_sexo_2024 1 "Hombre" 2 "Mujer", replace
label values sexo_2024 en_sexo_2024
label define en_ocupacion_2024 1 "Empleador o patrono" 2 "Trabajador independiente", replace
label values ocupacion_2024 en_ocupacion_2024
label define en_p301a_2024 1 "Sin nivel" 2 "Inicial" 3 "Primaria incompleta" 4 "Primaria completa" 5 "Secundaria incompleta" 6 "Secundaria completa" 7 "Superior no universitaria incompleta" 8 "Superior no universitaria completa" 9 "Superior universitaria incompleta" 10 "Superior universitaria completa" 11 "Maestría o doctorado" 12 "Básica especial" 99 "Sin información", replace
label values p301a_2024 en_p301a_2024
label define en_educ_2024 1 "Hasta primaria o básica especial" 2 "Secundaria" 3 "Superior no universitaria" 4 "Superior universitaria o posgrado", replace
label values educ_2024 en_educ_2024
label define en_rama_2024 1 "Manufactura" 2 "Construcción" 3 "Comercio" 4 "Transporte y almacenamiento" 5 "Alojamiento y comidas" 6 "Otras actividades no agropecuarias", replace
label values rama_2024 en_rama_2024
label define en_dominio_2024 1 "costa norte" 2 "costa centro" 3 "costa sur" 4 "sierra norte" 5 "sierra centro" 6 "sierra sur" 7 "selva" 8 "lima metropolitana", replace
label values dominio_2024 en_dominio_2024
label define en_estrato_2024 1 " de 500 000 a mas habitantes" 2 " de 100 000 a 499 999 habitantes" 3 " de 50 000 a 99 999 habitantes" 4 " de 20 000 a 49 999 habitantes" 5 "de 2 000 a 19 999 habitantes" 6 " de 500 a 1 999 habitantes" 7 "area de empadronamiento rural (aer) compuesto" 8 "area de empadronamiento rural (aer) simple", replace
label values estrato_2024 en_estrato_2024
label variable id_persona "Identificador longitudinal asignado a la persona enlazada"
label variable anio "Año de la encuesta"
label variable mes "Mes de ejecución de la encuesta"
label variable credito "Reporta tener préstamo en una entidad financiera (p558e1_9 = 9)"
label variable tratado "Préstamo reportado en 2025 entre personas sin reporte en 2024"
label variable muestra_principal "Sin préstamo reportado en 2024 y ganancia sin imputar en ambos años"
label variable muestra_ajustada "Muestra principal con todas las covariables de 2024 disponibles"
label variable ganancia_real "Ganancia mensual equivalente en soles de 2025, sin imputar"
label variable ganancia_base "Ganancia mensual equivalente de 2024 en soles de 2025, sin imputar"
label variable ganancia_real_imp "Ganancia mensual equivalente en soles de 2025, incluye imputaciones"
label variable ganancia_base_imp "Ganancia mensual equivalente de 2024 en soles de 2025, con imputación"
label variable ganancia_mes "Ganancia mensual equivalente sin imputar (d530a/12, precios del año)"
label variable ganancia_mes_imp "Ganancia mensual equivalente con imputación (i530a/12, precios del año)"
label variable sin_imp_ambos "Tiene ganancia sin imputar en ambas rondas"
label variable imputada "El monto de esta ronda se recuperó mediante imputación del INEI"
label variable p530a "Ganancia neta de la actividad principal del mes anterior, valor de campo"
label variable d530a "Ganancia anualizada y ajustada por precios del año, sin imputar"
label variable i530a "Ganancia anualizada y ajustada por precios del año, incluye imputaciones"
label variable p558e1_9 "Código original de tenencia de préstamo"
label variable p208a "Edad en años cumplidos"
label variable p207 "Sexo de la persona"
label variable p507 "Categoría de ocupación principal"
label variable ciiu4 "Actividad de la ocupación principal, CIIU Rev. 4 (p506r4)"
label variable ubigeo "Ubicación geográfica del hogar"
label variable dominio "Dominio geográfico ENAHO"
label variable estrato "Estrato geográfico ENAHO"
label variable conglome "Conglomerado de la vivienda, clave para unir módulos dentro del año"
label variable vivienda "Código de vivienda, clave para unir módulos dentro del año"
label variable hogar "Código de hogar, clave para unir módulos dentro del año"
label variable codperso "Código de persona, clave para unir módulos dentro del año"
label variable factor_precios_2025 "IPC nacional promedio de 2025 / IPC nacional promedio del año"
label variable edad_2024 "Edad cumplida en 2024"
label variable sexo_2024 "Sexo registrado en 2024"
label variable ocupacion_2024 "Categoría de ocupación principal en 2024"
label variable ciiu_2024 "Actividad principal en 2024, CIIU Rev. 4"
label variable ubigeo_2024 "Ubicación geográfica del hogar en 2024"
label variable dominio_2024 "Dominio geográfico ENAHO en 2024"
label variable estrato_2024 "Estrato geográfico ENAHO en 2024"
label variable p301a_2024 "Código del nivel educativo 2024 (p301a, incorporado en módulo 500)"
label variable educ_2024 "Nivel educativo alcanzado en 2024, agrupación INEI"
label variable tam_hogar_2024 "Número de miembros del hogar en 2024 (p204 = 1)"
label variable menores_2024 "Número de miembros del hogar de 0 a 17 años en 2024"
label variable mayores60_2024 "Número de miembros del hogar de 60 años o más en 2024"
label variable rama_2024 "Rama agrupada de actividad principal en 2024, CIIU Rev. 4"
label data "ENAHO 2024-2025 | Crédito formal y ganancias no agropecuarias"
compress
save "`outfile'", replace
display as result "BASE.dta reconstruida: 4,950 filas, 44 variables."
