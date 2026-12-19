* ENAHO 2024 y 2025
* Ejecutar desde la raíz del proyecto después de code/00_build.do.
* do code/01_analysis.do "data/processed/BASE.dta"

version 14.0
set more off
args archivo
if `"`archivo'"' == "" local archivo "data/processed/BASE.dta"

use `"`archivo'"', clear

* Me quedo con la fila de 2025. Ahí ya están las variables de 2024.
keep if anio == 2025
isid id_persona

* 1. Descriptivos

* Reviso cuántas personas quedan con cada filtro.
count
count if sin_imp_ambos == 1
count if muestra_principal == 1
count if muestra_ajustada == 1

keep if muestra_principal == 1
* Todos partían sin préstamo. Tratado vale 1 si lo reporta en 2025 y 0 si sigue sin reportarlo.
tabulate tratado
bysort tratado: summarize ganancia_base ganancia_real

* Uso 100 para sí y 0 para no. Así la media sale en porcentaje.
generate mujer     = 100 * (sexo_2024 == 2)           if !missing(sexo_2024)
generate superior  = 100 * inlist(educ_2024, 3, 4)   if !missing(educ_2024)
generate empleador = 100 * (ocupacion_2024 == 1)      if !missing(ocupacion_2024)
generate comercio  = 100 * (rama_2024 == 3)           if !missing(rama_2024)
generate lima      = 100 * (dominio_2024 == 8)        if !missing(dominio_2024)

* Comparo las medias por grupo y permito que tengan varianzas distintas.
local balance ganancia_base edad_2024 mujer superior tam_hogar_2024 ///
    menores_2024 mayores60_2024 empleador comercio lima

foreach variable of varlist ganancia_real `balance' {
    ttest `variable', by(tratado) unequal
}

* Uso logaritmos solo para los gráficos. Las estimaciones van en soles de 2025.
preserve
    generate double log_2024 = log10(ganancia_base)
    generate double log_2025 = log10(ganancia_real)
    generate double diagonal = log_2024

    histogram log_2025, by(tratado) percent start(0) width(.2) name(histograma, replace)
    graph box ganancia_real, over(tratado) yscale(log) name(cajas, replace)
    twoway (scatter log_2025 log_2024, msize(vsmall)) (line diagonal log_2024, sort), ///
        by(tratado, legend(off)) name(dispersion, replace)
restore

* 2. Regresiones MCO

* Uso la misma gente en los tres modelos. Aquí quedan los casos completos de 2024.
keep if muestra_ajustada == 1
assert inlist(tratado, 0, 1) & !missing(ganancia_base, ganancia_real)
tabulate tratado
* Paso el código del conglomerado de 2025 a número para agrupar los errores.
egen conglomerado = group(conglome)

* Con i. uso categorías. Con ib elijo cuál queda de referencia.
local controles edad_2024 tam_hogar_2024 menores_2024 mayores60_2024 ///
    i.sexo_2024 i.educ_2024 ib2.ocupacion_2024 ib3.rama_2024 ib8.dominio_2024 i.estrato_2024

* Primero la brecha bruta. Luego agrego la ganancia de 2024 y los demás controles.
regress ganancia_real tratado, vce(cluster conglomerado) level(95)
regress ganancia_real tratado ganancia_base, vce(cluster conglomerado) level(95)
regress ganancia_real tratado ganancia_base `controles', ///
    vce(cluster conglomerado) level(95)

* En cada decil comparo el promedio que predice el modelo con el que observo.
preserve
    predict double ajustada, xb
    xtile decil = ajustada, nq(10)
    collapse (mean) ajustada observada=ganancia_real, by(decil)
    generate double diagonal = ajustada
    twoway (scatter observada ajustada) (line diagonal ajustada, sort), ///
        legend(off) name(ajuste, replace)
restore

* 3. Emparejamiento con puntaje de propensión (PSM y PSM-DID)

* Si falta psmatch2, Stata lo descarga de SSC. Para eso necesito internet.
capture which psmatch2
if _rc ssc install psmatch2

* Estimo con datos de 2024 la probabilidad de reportar un préstamo en 2025.
logit tratado ganancia_base `controles'
predict double ps if e(sample), pr
assert !missing(ps)
bysort tratado: summarize ps
twoway (kdensity ps if tratado == 1) (kdensity ps if tratado == 0), ///
    legend(order(1 "Tratados" 2 "Controles")) xtitle("Puntaje de propensión") ///
    ytitle("Densidad") name(ps_antes, replace)

* Uso el mismo emparejamiento para comparar la ganancia de 2025 y el cambio entre años.
generate double cambio_ganancia = ganancia_real - ganancia_base
label variable cambio_ganancia "Cambio de la ganancia mensual entre 2024 y 2025"

* Dejo espacio en las tablas para los resultados de cada método.
matrix PSM = J(4, 4, .)
matrix rownames PSM = NN1 NN2 Radius Kernel
matrix colnames PSM = ATT EE_aprox N_trat N_ctrl

matrix DID = J(7, 7, .)
matrix rownames DID = DID_simple DID_X DID_X_Y0 ///
    PSM_DID_NN1 PSM_DID_NN2 PSM_DID_Radius PSM_DID_Kernel
matrix colnames DID = Efecto EE p IC95_inf IC95_sup N_trat N_ctrl

sort id_persona
set seed 12345
local fila = 0
local z95 = invnormal(.975)

* Pruebo uno y dos vecinos, radio y kernel.
* Con common pido tratados con puntajes dentro del rango de los controles.
* Los vecinos se pueden volver a usar. Con ties entran los controles empatados.
foreach opciones in "neighbor(1) ties" "neighbor(2) ties" ///
    "radius caliper(0.01)" "kernel kerneltype(epan) bwidth(0.06)" {

    local ++fila
    local fila_did = `fila' + 3
    preserve
        psmatch2 tratado, pscore(ps) outcome(ganancia_real cambio_ganancia) common `opciones'

        * Guardo los resultados antes de contar o hacer las pruebas de balance.
        local att_nivel = r(att_ganancia_real)
        local ee_nivel = r(seatt_ganancia_real)
        local efecto = r(att_cambio_ganancia)
        local ee = r(seatt_cambio_ganancia)
        matrix PSM[`fila', 1] = `att_nivel'
        matrix PSM[`fila', 2] = `ee_nivel'
        matrix DID[`fila_did', 1] = `efecto'
        matrix DID[`fila_did', 2] = `ee'

        * Para PSM-DID saco el valor p y el intervalo con la aproximación normal.
        if `ee' > 0 & `ee' < . {
            matrix DID[`fila_did', 3] = 2 * normal(-abs(`efecto' / `ee'))
            matrix DID[`fila_did', 4] = `efecto' - `z95' * `ee'
            matrix DID[`fila_did', 5] = `efecto' + `z95' * `ee'
        }

        * Cuento personas distintas, aunque un control sirva para varios tratados.
        quietly count if tratado == 1 & _support == 1 & !missing(_ganancia_real, _cambio_ganancia)
        local n_trat = r(N)
        quietly count if tratado == 0 & _support == 1 & _weight > 0 & _weight < .
        local n_ctrl = r(N)

        matrix PSM[`fila', 3] = `n_trat'
        matrix PSM[`fila', 4] = `n_ctrl'
        matrix DID[`fila_did', 6] = `n_trat'
        matrix DID[`fila_did', 7] = `n_ctrl'

        * El balance se mira con datos de 2024. Hago el gráfico para un vecino.
        local grafico ""
        if `fila' == 1 local grafico graph
        pstest `balance', both `grafico'

        * Con un vecino también reviso las categorías por separado.
        if `fila' == 1 {
            quietly tabulate educ_2024, generate(beduc_)
            quietly tabulate rama_2024, generate(brama_)
            quietly tabulate dominio_2024, generate(bdom_)
            quietly tabulate estrato_2024, generate(best_)
            pstest ganancia_base edad_2024 mujer tam_hogar_2024 menores_2024 ///
                mayores60_2024 empleador beduc_* brama_* bdom_* best_*, both
        }
    restore
}

* 4. Diferencias en diferencias sin emparejar

* El DID simple es la diferencia entre los cambios medios de los dos grupos.
tabstat ganancia_base ganancia_real cambio_ganancia, ///
    by(tratado) statistics(n mean sd) columns(statistics)

* El gráfico muestra los cambios observados. Solo tenemos un año previo.
preserve
    collapse (mean) y2024=ganancia_base y2025=ganancia_real, by(tratado)
    reshape long y, i(tratado) j(anio_graf)
    twoway (connected y anio_graf if tratado == 1, sort) ///
           (connected y anio_graf if tratado == 0, sort), ///
        xlabel(2024 2025) xtitle("Año") ytitle("Ganancia mensual (soles de 2025)") ///
        legend(order(1 "Tratados" 2 "Controles")) name(did_grafico, replace)
restore

* Corro el DID simple, con controles de 2024 y con controles más ganancia inicial.
* Al meter la ganancia inicial, el coeficiente de tratado coincide con el MCO completo.
local DID_simple ""
local DID_X `controles'
local DID_X_Y0 ganancia_base `controles'

local fila = 0
foreach modelo in DID_simple DID_X DID_X_Y0 {
    local ++fila
    quietly regress cambio_ganancia tratado ``modelo'', vce(cluster conglomerado)

    local t95 = invttail(e(df_r), .025)
    matrix DID[`fila', 1] = _b[tratado]
    matrix DID[`fila', 2] = _se[tratado]
    matrix DID[`fila', 3] = 2 * ttail(e(df_r), abs(_b[tratado] / _se[tratado]))
    matrix DID[`fila', 4] = _b[tratado] - `t95' * _se[tratado]
    matrix DID[`fila', 5] = _b[tratado] + `t95' * _se[tratado]

    quietly count if e(sample) & tratado == 1
    matrix DID[`fila', 6] = r(N)
    quietly count if e(sample) & tratado == 0
    matrix DID[`fila', 7] = r(N)
}

* PSM compara ganancias de 2025. La tabla DID compara los cambios.
* Las primeras tres filas de DID usan errores agrupados. El resto usa los de psmatch2.
* Los errores de psmatch2 toman el puntaje como fijo y las observaciones como independientes.
matlist PSM, format(%12.3f)
matlist DID, format(%12.4f)

